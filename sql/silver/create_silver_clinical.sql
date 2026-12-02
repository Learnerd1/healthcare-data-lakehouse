DROP TABLE IF EXISTS silver.conditions;
CREATE TABLE silver.conditions AS
SELECT DISTINCT ON (resource_id)
    resource_id AS condition_id,
    bronze_id,
    regexp_replace(resource_json #>> '{subject,reference}', '^(urn:uuid:|Patient/)', '') AS patient_id,
    regexp_replace(resource_json #>> '{encounter,reference}', '^(urn:uuid:|Encounter/)', '') AS encounter_id,
    resource_json #>> '{code,coding,0,code}' AS snomed_code,
    resource_json #>> '{code,coding,0,display}' AS description,
    resource_json #>> '{clinicalStatus,coding,0,code}' AS clinical_status,
    (resource_json ->> 'onsetDateTime')::TIMESTAMPTZ AS onset_time,
    (resource_json ->> 'abatementDateTime')::TIMESTAMPTZ AS abatement_time
FROM bronze.fhir_resources
WHERE resource_type = 'Condition'
ORDER BY resource_id, bronze_id;
ALTER TABLE silver.conditions ADD PRIMARY KEY (condition_id);

DROP TABLE IF EXISTS silver.procedures;
CREATE TABLE silver.procedures AS
SELECT DISTINCT ON (resource_id)
    resource_id AS procedure_id,
    bronze_id,
    regexp_replace(resource_json #>> '{subject,reference}', '^(urn:uuid:|Patient/)', '') AS patient_id,
    regexp_replace(resource_json #>> '{encounter,reference}', '^(urn:uuid:|Encounter/)', '') AS encounter_id,
    resource_json #>> '{code,coding,0,code}' AS snomed_code,
    resource_json #>> '{code,coding,0,display}' AS description,
    resource_json ->> 'status' AS status,
    (resource_json #>> '{performedPeriod,start}')::TIMESTAMPTZ AS performed_start,
    (resource_json #>> '{performedPeriod,end}')::TIMESTAMPTZ AS performed_end
FROM bronze.fhir_resources
WHERE resource_type = 'Procedure'
ORDER BY resource_id, bronze_id;
ALTER TABLE silver.procedures ADD PRIMARY KEY (procedure_id);

DROP TABLE IF EXISTS silver.medication_requests;
CREATE TABLE silver.medication_requests AS
SELECT DISTINCT ON (resource_id)
    resource_id AS medication_request_id,
    bronze_id,
    regexp_replace(resource_json #>> '{subject,reference}', '^(urn:uuid:|Patient/)', '') AS patient_id,
    regexp_replace(resource_json #>> '{encounter,reference}', '^(urn:uuid:|Encounter/)', '') AS encounter_id,
    resource_json #>> '{medicationCodeableConcept,coding,0,code}' AS rxnorm_code,
    resource_json #>> '{medicationCodeableConcept,coding,0,display}' AS description,
    resource_json ->> 'status' AS status,
    (resource_json ->> 'authoredOn')::TIMESTAMPTZ AS authored_on
FROM bronze.fhir_resources
WHERE resource_type = 'MedicationRequest'
ORDER BY resource_id, bronze_id;
ALTER TABLE silver.medication_requests ADD PRIMARY KEY (medication_request_id);

