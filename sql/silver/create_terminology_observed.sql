DROP TABLE IF EXISTS silver.snomed_codes_observed;
CREATE TABLE silver.snomed_codes_observed AS
SELECT snomed_code,
       MIN(description) AS description,
       COUNT(DISTINCT description) AS name_variants,
       'condition' AS used_in,
       COUNT(*) AS usage_count
FROM silver.conditions
WHERE snomed_code IS NOT NULL
GROUP BY snomed_code
UNION ALL
SELECT snomed_code,
       MIN(description),
       COUNT(DISTINCT description),
       'procedure',
       COUNT(*)
FROM silver.procedures
WHERE snomed_code IS NOT NULL
GROUP BY snomed_code;
