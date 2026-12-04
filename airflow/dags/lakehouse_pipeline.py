from datetime import datetime, timedelta
from pathlib import Path

from airflow import DAG
from airflow.exceptions import AirflowException
from airflow.operators.python import PythonOperator
from airflow.providers.postgres.hooks.postgres import PostgresHook

PROJECT = Path("/opt/project")


def load_bronze():
    from health_lakehouse.ingestion.fhir_loader import load_fhir_folder

    result = load_fhir_folder(
        PROJECT / "data" / "raw" / "synthea_1k",
        source_system="synthea_r4_1k",
    )
    print(result)
    if result["status"] != "COMPLETED":
        raise RuntimeError(result["error"])


def load_loinc():
    from health_lakehouse.ingestion.reference_loader import load_reference_csv

    files = list((PROJECT / "data" / "raw" / "loinc").rglob("Loinc.csv"))
    preferred = [f for f in files if "LoincTable" in f.parts]
    path = (preferred or files)[0]
    result = load_reference_csv(path, dataset_name="loinc", id_column="LOINC_NUM")
    print(result)
    if result["status"] == "FAILED":
        raise RuntimeError(result["error"])


def run_sql_file(relative_path):
    sql = (PROJECT / relative_path).read_text()
    PostgresHook(postgres_conn_id="healthcare_warehouse").run(sql)


def check_quality_gate():
    hook = PostgresHook(postgres_conn_id="healthcare_warehouse")
    failed, total = hook.get_first(
        "SELECT COUNT(*) FILTER (WHERE status = 'FAIL'), COUNT(*) "
        "FROM silver.data_quality_results "
        "WHERE run_at = (SELECT MAX(run_at) FROM silver.data_quality_results)"
    )
    print(f"quality checks: {total}, failed: {failed}")
    if failed > 0:
        raise AirflowException(f"{failed} data quality checks failed. Gold was not built.")


def sql_task(task_id, path):
    return PythonOperator(
        task_id=task_id,
        python_callable=run_sql_file,
        op_args=[path],
    )


with DAG(
    dag_id="lakehouse_pipeline",
    start_date=datetime(2026, 1, 1),
    schedule="@daily",
    max_active_runs=1,
    default_args={"retries": 1, "retry_delay": timedelta(minutes=2)},
    catchup=False,
) as dag:
    bronze = PythonOperator(task_id="load_bronze", python_callable=load_bronze)
    loinc_bronze = PythonOperator(task_id="load_loinc_bronze", python_callable=load_loinc)

    silver = sql_task("build_silver", "sql/silver/create_silver.sql")
    clinical = sql_task("build_silver_clinical", "sql/silver/create_silver_clinical.sql")
    clean = sql_task("clean_descriptions", "sql/silver/clean_descriptions.sql")
    terminology = sql_task("build_terminology_observed", "sql/silver/create_terminology_observed.sql")
    billing = sql_task("build_billing", "sql/silver/create_billing.sql")
    loinc_silver = sql_task("build_loinc_silver", "sql/silver/create_loinc_silver.sql")
    quality = sql_task("data_quality_checks", "sql/silver/data_quality_checks.sql")
    gold = sql_task("build_gold", "sql/gold/create_gold.sql")
    gold_billing = sql_task("build_gold_billing", "sql/gold/create_gold_billing.sql")

    bronze >> silver >> clinical >> clean >> terminology
    imaging = sql_task("build_imaging", "sql/silver/create_imaging.sql")
    gold_imaging = sql_task("build_gold_imaging", "sql/gold/create_gold_imaging.sql")

    silver >> billing
    silver >> imaging
    loinc_bronze >> loinc_silver
    [terminology, loinc_silver, billing, imaging] >> quality
    gate = PythonOperator(task_id="quality_gate", python_callable=check_quality_gate)
    quality >> gate >> [gold, gold_billing, gold_imaging]
