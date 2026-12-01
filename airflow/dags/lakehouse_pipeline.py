from datetime import datetime
from pathlib import Path

from airflow import DAG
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


def run_sql_file(relative_path):
    sql = (PROJECT / relative_path).read_text()
    PostgresHook(postgres_conn_id="healthcare_warehouse").run(sql)


def load_loinc():
    from health_lakehouse.ingestion.reference_loader import load_reference_csv

    files = list((PROJECT / "data" / "raw" / "loinc").rglob("Loinc.csv"))
    preferred = [f for f in files if "LoincTable" in f.parts]
    path = (preferred or files)[0]
    result = load_reference_csv(path, dataset_name="loinc", id_column="LOINC_NUM")
    print(result)
    if result["status"] == "FAILED":
        raise RuntimeError(result["error"])


with DAG(
    dag_id="lakehouse_pipeline",
    start_date=datetime(2026, 1, 1),
    schedule=None,
    catchup=False,
) as dag:
    bronze = PythonOperator(task_id="load_bronze", python_callable=load_bronze)
    silver = PythonOperator(
        task_id="build_silver",
        python_callable=run_sql_file,
        op_args=["sql/silver/create_silver.sql"],
    )
    quality = PythonOperator(
        task_id="data_quality_checks",
        python_callable=run_sql_file,
        op_args=["sql/silver/data_quality_checks.sql"],
    )
    gold = PythonOperator(
        task_id="build_gold",
        python_callable=run_sql_file,
        op_args=["sql/gold/create_gold.sql"],
    )

    loinc_bronze = PythonOperator(task_id="load_loinc_bronze", python_callable=load_loinc)
    loinc_silver = PythonOperator(
        task_id="build_loinc_silver",
        python_callable=run_sql_file,
        op_args=["sql/silver/create_loinc_silver.sql"],
    )

    bronze >> silver
    loinc_bronze >> loinc_silver
    [silver, loinc_silver] >> quality >> gold
