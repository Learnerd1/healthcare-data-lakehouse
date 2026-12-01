CREATE TABLE IF NOT EXISTS silver.patients (
    patient_id     VARCHAR(255) PRIMARY KEY,
    bronze_id      BIGINT NOT NULL,
    given_name     TEXT,
    family_name    TEXT,
    gender         VARCHAR(20),
    birth_date     DATE,
    death_date     TIMESTAMPTZ,
    marital_status VARCHAR(20),
    city           TEXT,
    state          TEXT
);

CREATE TABLE IF NOT EXISTS silver.encounters (
    encounter_id     VARCHAR(255) PRIMARY KEY,
    bronze_id        BIGINT NOT NULL,
    patient_id       VARCHAR(255),
    encounter_class  VARCHAR(50),
    encounter_type   TEXT,
    reason           TEXT,
    start_time       TIMESTAMPTZ,
    end_time         TIMESTAMPTZ,
    provider_org_id  VARCHAR(255)
);

CREATE TABLE IF NOT EXISTS silver.observations (
    observation_id   VARCHAR(255) PRIMARY KEY,
    bronze_id        BIGINT NOT NULL,
    patient_id       VARCHAR(255),
    encounter_id     VARCHAR(255),
    category         VARCHAR(50),
    code             VARCHAR(50),
    description      TEXT,
    value_number     NUMERIC,
    value_unit       VARCHAR(50),
    value_text       TEXT,
    effective_time   TIMESTAMPTZ
);

TRUNCATE silver.patients, silver.encounters, silver.observations;

INSERT INTO silver.patients
SELECT
    resource_id,
    bronze_id,
    resource_json #>> '{name,0,given,0}',
    resource_json #>> '{name,0,family}',
    resource_json ->> 'gender',
    (resource_json ->> 'birthDate')::DATE,
    (resource_json ->> 'deceasedDateTime')::TIMESTAMPTZ,
    resource_json #>> '{maritalStatus,coding,0,code}',
    resource_json #>> '{address,0,city}',
    resource_json #>> '{address,0,state}'
FROM bronze.fhir_resources
WHERE resource_type = 'Patient'
ON CONFLICT (patient_id) DO NOTHING;

INSERT INTO silver.encounters
SELECT
    resource_id,
    bronze_id,
    regexp_replace(resource_json #>> '{subject,reference}', '^(urn:uuid:|Patient/)', ''),
    resource_json #>> '{class,code}',
    resource_json #>> '{type,0,coding,0,display}',
    resource_json #>> '{reasonCode,0,coding,0,display}',
    (resource_json #>> '{period,start}')::TIMESTAMPTZ,
    (resource_json #>> '{period,end}')::TIMESTAMPTZ,
    regexp_replace(resource_json #>> '{serviceProvider,reference}', '^(urn:uuid:|Organization/)', '')
FROM bronze.fhir_resources
WHERE resource_type = 'Encounter'
ON CONFLICT (encounter_id) DO NOTHING;

INSERT INTO silver.observations
SELECT
    resource_id,
    bronze_id,
    regexp_replace(resource_json #>> '{subject,reference}', '^(urn:uuid:|Patient/)', ''),
    regexp_replace(resource_json #>> '{encounter,reference}', '^(urn:uuid:|Encounter/)', ''),
    resource_json #>> '{category,0,coding,0,code}',
    resource_json #>> '{code,coding,0,code}',
    resource_json #>> '{code,coding,0,display}',
    (resource_json #>> '{valueQuantity,value}')::NUMERIC,
    resource_json #>> '{valueQuantity,unit}',
    COALESCE(resource_json ->> 'valueString',
             resource_json #>> '{valueCodeableConcept,coding,0,display}'),
    (resource_json ->> 'effectiveDateTime')::TIMESTAMPTZ
FROM bronze.fhir_resources
WHERE resource_type = 'Observation'
ON CONFLICT (observation_id) DO NOTHING;

DROP TABLE IF EXISTS silver.patient_metrics;

CREATE TABLE silver.patient_metrics AS
WITH ref AS (
    SELECT MAX(start_time)::DATE AS data_end_date FROM silver.encounters
),
enc AS (
    SELECT patient_id,
           COUNT(*) AS total_encounters,
           MIN(start_time) AS first_encounter,
           MAX(start_time) AS last_encounter
    FROM silver.encounters
    GROUP BY patient_id
),
bmi AS (
    SELECT DISTINCT ON (patient_id) patient_id, value_number AS latest_bmi
    FROM silver.observations
    WHERE code = '39156-5' AND value_number IS NOT NULL
    ORDER BY patient_id, effective_time DESC
)
SELECT
    p.patient_id,
    DATE_PART('year', AGE(COALESCE(p.death_date::DATE, ref.data_end_date), p.birth_date))::INT AS age,
    (p.death_date IS NOT NULL) AS is_deceased,
    COALESCE(e.total_encounters, 0) AS total_encounters,
    e.first_encounter,
    e.last_encounter,
    b.latest_bmi
FROM silver.patients p
CROSS JOIN ref
LEFT JOIN enc e ON e.patient_id = p.patient_id
LEFT JOIN bmi b ON b.patient_id = p.patient_id;

ALTER TABLE silver.patient_metrics ADD PRIMARY KEY (patient_id);
