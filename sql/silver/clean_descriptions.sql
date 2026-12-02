ALTER TABLE silver.conditions ADD COLUMN IF NOT EXISTS description_clean TEXT;
ALTER TABLE silver.procedures ADD COLUMN IF NOT EXISTS description_clean TEXT;

UPDATE silver.conditions
SET description_clean = TRIM(regexp_replace(description, '\s*\([a-z /]+\)\s*$', ''));

UPDATE silver.procedures
SET description_clean = TRIM(regexp_replace(description, '\s*\([a-z /]+\)\s*$', ''));

DROP TABLE IF EXISTS gold.top_conditions;
CREATE TABLE gold.top_conditions AS
SELECT description_clean AS description,
       COUNT(*) AS condition_count,
       COUNT(DISTINCT patient_id) AS patient_count
FROM silver.conditions
WHERE description_clean IS NOT NULL
GROUP BY description_clean
ORDER BY patient_count DESC
LIMIT 25;

DROP TABLE IF EXISTS gold.top_medications;
CREATE TABLE gold.top_medications AS
SELECT description,
       COUNT(*) AS prescription_count,
       COUNT(DISTINCT patient_id) AS patient_count
FROM silver.medication_requests
WHERE description IS NOT NULL
GROUP BY description
ORDER BY patient_count DESC
LIMIT 25;
