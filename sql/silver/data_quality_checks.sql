CREATE TABLE IF NOT EXISTS silver.data_quality_results (
    run_at       TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    check_name   TEXT,
    table_name   TEXT,
    total_rows   BIGINT,
    failed_rows  BIGINT,
    status       TEXT
);

INSERT INTO silver.data_quality_results
    (run_at, check_name, table_name, total_rows, failed_rows, status)
SELECT CURRENT_TIMESTAMP, check_name, table_name, total_rows, failed_rows,
       CASE WHEN failed_rows = 0 THEN 'PASS' ELSE 'FAIL' END
FROM (
    SELECT 'patient_missing_birth_date' AS check_name, 'silver.patients' AS table_name,
           COUNT(*) AS total_rows, COUNT(*) FILTER (WHERE birth_date IS NULL) AS failed_rows
    FROM silver.patients
    UNION ALL
    SELECT 'patient_missing_gender', 'silver.patients',
           COUNT(*), COUNT(*) FILTER (WHERE gender IS NULL)
    FROM silver.patients
    UNION ALL
    SELECT 'patient_death_before_birth', 'silver.patients',
           COUNT(*), COUNT(*) FILTER (WHERE death_date::DATE < birth_date)
    FROM silver.patients
    UNION ALL
    SELECT 'encounter_missing_patient', 'silver.encounters',
           COUNT(*), COUNT(*) FILTER (WHERE patient_id IS NULL)
    FROM silver.encounters
    UNION ALL
    SELECT 'encounter_orphan_patient', 'silver.encounters',
           COUNT(*), COUNT(*) FILTER (WHERE p.patient_id IS NULL)
    FROM silver.encounters e
    LEFT JOIN silver.patients p ON p.patient_id = e.patient_id
    UNION ALL
    SELECT 'encounter_end_before_start', 'silver.encounters',
           COUNT(*), COUNT(*) FILTER (WHERE end_time < start_time)
    FROM silver.encounters
    UNION ALL
    SELECT 'observation_orphan_patient', 'silver.observations',
           COUNT(*), COUNT(*) FILTER (WHERE p.patient_id IS NULL)
    FROM silver.observations o
    LEFT JOIN silver.patients p ON p.patient_id = o.patient_id
    UNION ALL
    SELECT 'observation_missing_code', 'silver.observations',
           COUNT(*), COUNT(*) FILTER (WHERE code IS NULL)
    FROM silver.observations
    UNION ALL
    SELECT 'bronze_silver_patient_count', 'silver.patients',
           (SELECT COUNT(*) FROM bronze.fhir_resources WHERE resource_type = 'Patient'),
           ABS((SELECT COUNT(*) FROM bronze.fhir_resources WHERE resource_type = 'Patient')
               - (SELECT COUNT(*) FROM silver.patients))
    UNION ALL
    SELECT 'bronze_silver_encounter_count', 'silver.encounters',
           (SELECT COUNT(*) FROM bronze.fhir_resources WHERE resource_type = 'Encounter'),
           ABS((SELECT COUNT(*) FROM bronze.fhir_resources WHERE resource_type = 'Encounter')
               - (SELECT COUNT(*) FROM silver.encounters))
    UNION ALL
    SELECT 'bronze_silver_observation_count', 'silver.observations',
           (SELECT COUNT(*) FROM bronze.fhir_resources WHERE resource_type = 'Observation'),
           ABS((SELECT COUNT(*) FROM bronze.fhir_resources WHERE resource_type = 'Observation')
               - (SELECT COUNT(*) FROM silver.observations))
) checks;

INSERT INTO silver.data_quality_results
    (run_at, check_name, table_name, total_rows, failed_rows, status)
SELECT CURRENT_TIMESTAMP, 'observation_code_not_in_loinc', 'silver.observations',
       COUNT(*),
       COUNT(*) FILTER (WHERE l.loinc_num IS NULL),
       CASE WHEN COUNT(*) FILTER (WHERE l.loinc_num IS NULL) = 0 THEN 'PASS' ELSE 'FAIL' END
FROM silver.observations o
LEFT JOIN silver.loinc_codes l ON l.loinc_num = o.code;
