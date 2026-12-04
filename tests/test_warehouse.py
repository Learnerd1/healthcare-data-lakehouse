import pytest
from sqlalchemy import text

from health_lakehouse.database.connection import get_engine


@pytest.fixture(scope="module")
def conn():
    try:
        connection = get_engine().connect()
    except Exception as error:
        pytest.skip(f"warehouse not available: {error}")
    yield connection
    connection.close()


def scalar(conn, sql):
    return conn.execute(text(sql)).scalar()


def test_database_name(conn):
    assert scalar(conn, "SELECT current_database()") == "healthcare_lakehouse"


def test_medallion_schemas_exist(conn):
    rows = conn.execute(text(
        "SELECT schema_name FROM information_schema.schemata "
        "WHERE schema_name IN ('bronze','silver','gold')"
    )).fetchall()
    assert {r[0] for r in rows} == {"bronze", "silver", "gold"}


def test_bronze_not_empty(conn):
    assert scalar(conn, "SELECT COUNT(*) FROM bronze.fhir_resources") > 0


def test_silver_patients_match_bronze(conn):
    bronze = scalar(conn, "SELECT COUNT(*) FROM bronze.fhir_resources WHERE resource_type = 'Patient'")
    silver = scalar(conn, "SELECT COUNT(*) FROM silver.patients")
    assert bronze == silver


def test_silver_encounters_match_bronze(conn):
    bronze = scalar(conn, "SELECT COUNT(*) FROM bronze.fhir_resources WHERE resource_type = 'Encounter'")
    silver = scalar(conn, "SELECT COUNT(*) FROM silver.encounters")
    assert bronze == silver


def test_no_orphan_encounters(conn):
    orphans = scalar(conn, """
        SELECT COUNT(*) FROM silver.encounters e
        LEFT JOIN silver.patients p ON p.patient_id = e.patient_id
        WHERE p.patient_id IS NULL
    """)
    assert orphans == 0


def test_all_observation_codes_in_loinc(conn):
    missing = scalar(conn, """
        SELECT COUNT(*) FROM silver.observations o
        LEFT JOIN silver.loinc_codes l ON l.loinc_num = o.code
        WHERE l.loinc_num IS NULL
    """)
    assert missing == 0


def test_gold_patients_match_silver(conn):
    silver = scalar(conn, "SELECT COUNT(*) FROM silver.patients")
    gold = scalar(conn, "SELECT COUNT(*) FROM gold.patient_summary")
    assert silver == gold


def test_ages_are_realistic(conn):
    bad = scalar(conn, "SELECT COUNT(*) FROM gold.patient_summary WHERE age < 0 OR age > 120")
    assert bad == 0


def test_latest_quality_run_has_no_failures(conn):
    failures = scalar(conn, """
        SELECT COUNT(*) FROM silver.data_quality_results
        WHERE run_at = (SELECT MAX(run_at) FROM silver.data_quality_results)
          AND status = 'FAIL'
    """)
    assert failures == 0
