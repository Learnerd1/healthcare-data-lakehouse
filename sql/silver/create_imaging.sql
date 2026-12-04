DROP TABLE IF EXISTS silver.imaging_series;
DROP TABLE IF EXISTS silver.imaging_studies;

CREATE TABLE silver.imaging_studies AS
SELECT DISTINCT ON (resource_id)
    resource_id AS imaging_study_id,
    bronze_id,
    regexp_replace(resource_json #>> '{subject,reference}', '^(urn:uuid:|Patient/)', '') AS patient_id,
    regexp_replace(resource_json #>> '{encounter,reference}', '^(urn:uuid:|Encounter/)', '') AS encounter_id,
    resource_json ->> 'status' AS status,
    (resource_json ->> 'started')::TIMESTAMPTZ AS started_at,
    (resource_json ->> 'numberOfSeries')::INT AS number_of_series,
    (resource_json ->> 'numberOfInstances')::INT AS number_of_instances
FROM bronze.fhir_resources
WHERE resource_type = 'ImagingStudy'
ORDER BY resource_id, bronze_id;
ALTER TABLE silver.imaging_studies ADD PRIMARY KEY (imaging_study_id);

CREATE TABLE silver.imaging_series AS
SELECT
    s.imaging_study_id,
    (se.series ->> 'number')::INT AS series_number,
    se.series #>> '{modality,code}' AS modality_code,
    se.series #>> '{modality,display}' AS modality,
    se.series #>> '{bodySite,code}' AS body_site_code,
    se.series #>> '{bodySite,display}' AS body_site,
    (se.series ->> 'numberOfInstances')::INT AS number_of_instances,
    (se.series ->> 'started')::TIMESTAMPTZ AS started_at
FROM silver.imaging_studies s
JOIN bronze.fhir_resources b ON b.bronze_id = s.bronze_id
CROSS JOIN LATERAL jsonb_array_elements(b.resource_json -> 'series') AS se(series);

ALTER TABLE silver.imaging_series ADD COLUMN body_site_clean TEXT;
UPDATE silver.imaging_series
SET body_site_clean = INITCAP(TRIM(regexp_replace(body_site, '\s*\(body structure\)\s*$', '', 'i')));
