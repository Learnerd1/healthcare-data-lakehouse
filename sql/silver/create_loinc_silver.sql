CREATE TABLE IF NOT EXISTS silver.loinc_codes (
    loinc_num          VARCHAR(20) PRIMARY KEY,
    bronze_id          BIGINT NOT NULL,
    component          TEXT,
    property           TEXT,
    time_aspect        TEXT,
    system             TEXT,
    scale_type         TEXT,
    method_type        TEXT,
    loinc_class        TEXT,
    status             TEXT,
    long_common_name   TEXT,
    short_name         TEXT,
    example_ucum_units TEXT
);

TRUNCATE silver.loinc_codes;

INSERT INTO silver.loinc_codes
SELECT
    record_json ->> 'LOINC_NUM',
    reference_id,
    NULLIF(record_json ->> 'COMPONENT', ''),
    NULLIF(record_json ->> 'PROPERTY', ''),
    NULLIF(record_json ->> 'TIME_ASPCT', ''),
    NULLIF(record_json ->> 'SYSTEM', ''),
    NULLIF(record_json ->> 'SCALE_TYP', ''),
    NULLIF(record_json ->> 'METHOD_TYP', ''),
    NULLIF(record_json ->> 'CLASS', ''),
    NULLIF(record_json ->> 'STATUS', ''),
    NULLIF(record_json ->> 'LONG_COMMON_NAME', ''),
    NULLIF(record_json ->> 'SHORTNAME', ''),
    NULLIF(record_json ->> 'EXAMPLE_UCUM_UNITS', '')
FROM bronze.reference_records
WHERE dataset_name = 'loinc'
ON CONFLICT (loinc_num) DO NOTHING;
