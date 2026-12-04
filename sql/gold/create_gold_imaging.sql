DROP TABLE IF EXISTS gold.imaging_by_modality;
CREATE TABLE gold.imaging_by_modality AS
SELECT COALESCE(se.modality, 'Unknown') AS modality,
       COUNT(DISTINCT s.imaging_study_id) AS study_count,
       COUNT(DISTINCT s.patient_id) AS patient_count
FROM silver.imaging_series se
JOIN silver.imaging_studies s ON s.imaging_study_id = se.imaging_study_id
GROUP BY 1;

DROP TABLE IF EXISTS gold.imaging_by_body_site;
CREATE TABLE gold.imaging_by_body_site AS
SELECT se.body_site_code,
       COALESCE(MODE() WITHIN GROUP (ORDER BY se.body_site_clean), 'Unknown') AS body_site,
       COALESCE(se.modality, 'Unknown') AS modality,
       COUNT(DISTINCT s.imaging_study_id) AS study_count,
       COUNT(DISTINCT s.patient_id) AS patient_count
FROM silver.imaging_series se
JOIN silver.imaging_studies s ON s.imaging_study_id = se.imaging_study_id
GROUP BY se.body_site_code, se.modality;

DROP TABLE IF EXISTS gold.imaging_by_demographics;
CREATE TABLE gold.imaging_by_demographics AS
SELECT p.gender,
       CASE
           WHEN DATE_PART('year', AGE(s.started_at::DATE, p.birth_date)) < 18 THEN '0-17'
           WHEN DATE_PART('year', AGE(s.started_at::DATE, p.birth_date)) < 40 THEN '18-39'
           WHEN DATE_PART('year', AGE(s.started_at::DATE, p.birth_date)) < 65 THEN '40-64'
           ELSE '65+'
       END AS age_group_at_study,
       COALESCE(se.modality, 'Unknown') AS modality,
       COUNT(DISTINCT s.imaging_study_id) AS study_count,
       COUNT(DISTINCT s.patient_id) AS patient_count
FROM silver.imaging_studies s
JOIN silver.imaging_series se ON se.imaging_study_id = s.imaging_study_id
JOIN silver.patients p ON p.patient_id = s.patient_id
GROUP BY 1, 2, 3;
