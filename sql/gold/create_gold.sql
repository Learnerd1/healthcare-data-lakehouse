DROP TABLE IF EXISTS gold.patient_summary;
DROP TABLE IF EXISTS gold.patient_demographics;
DROP TABLE IF EXISTS gold.encounters_monthly;

CREATE TABLE gold.patient_summary AS
SELECT
    p.patient_id,
    p.gender,
    p.city,
    p.state,
    m.age,
    m.is_deceased,
    m.total_encounters,
    m.first_encounter,
    m.last_encounter,
    m.latest_bmi
FROM silver.patients p
JOIN silver.patient_metrics m ON m.patient_id = p.patient_id;

CREATE TABLE gold.patient_demographics AS
SELECT
    gender,
    CASE
        WHEN age < 18 THEN '0-17'
        WHEN age < 40 THEN '18-39'
        WHEN age < 65 THEN '40-64'
        ELSE '65+'
    END AS age_group,
    COUNT(*) AS patient_count
FROM gold.patient_summary
GROUP BY 1, 2;

CREATE TABLE gold.encounters_monthly AS
SELECT
    DATE_TRUNC('month', start_time)::DATE AS month,
    encounter_class,
    COUNT(*) AS encounter_count,
    COUNT(DISTINCT patient_id) AS unique_patients
FROM silver.encounters
WHERE start_time IS NOT NULL
GROUP BY 1, 2;
