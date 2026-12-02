DROP TABLE IF EXISTS gold.cost_by_encounter_class;
CREATE TABLE gold.cost_by_encounter_class AS
SELECT e.encounter_class,
       COUNT(*) AS claim_count,
       COUNT(DISTINCT c.patient_id) AS patient_count,
       ROUND(SUM(c.items_total), 2) AS total_service_charges,
       ROUND(AVG(c.items_total), 2) AS avg_charges_per_claim
FROM silver.claims c
JOIN silver.encounters e ON e.encounter_id = c.encounter_id
GROUP BY e.encounter_class;

DROP TABLE IF EXISTS gold.cost_by_year;
CREATE TABLE gold.cost_by_year AS
SELECT EXTRACT(YEAR FROM created_at)::INT AS year,
       claim_type,
       COUNT(*) AS claim_count,
       ROUND(SUM(items_total), 2) AS total_service_charges
FROM silver.claims
WHERE created_at IS NOT NULL
GROUP BY 1, 2;

DROP TABLE IF EXISTS gold.cost_by_payer;
CREATE TABLE gold.cost_by_payer AS
SELECT COALESCE(payer, 'Unknown') AS payer,
       COUNT(*) AS claim_count,
       COUNT(DISTINCT patient_id) AS patient_count,
       ROUND(SUM(items_total), 2) AS total_service_charges,
       ROUND(AVG(items_total), 2) AS avg_charges_per_claim
FROM silver.claims
GROUP BY 1;

DROP TABLE IF EXISTS gold.payment_split_by_payer;
CREATE TABLE gold.payment_split_by_payer AS
SELECT COALESCE(c.payer, 'Unknown') AS payer,
       COUNT(DISTINCT b.benefit_id) AS benefit_count,
       ROUND(SUM(bl.amount) FILTER (WHERE bl.category_code = 'line_alowd_chrg_amt'), 2) AS allowed_charges,
       ROUND(SUM(bl.amount) FILTER (WHERE bl.category_code = 'line_prvdr_pmt_amt'), 2) AS paid_by_payer,
       ROUND(SUM(bl.amount) FILTER (WHERE bl.category_code = 'line_coinsrnc_amt'), 2) AS patient_coinsurance,
       ROUND(100.0 * SUM(bl.amount) FILTER (WHERE bl.category_code = 'line_coinsrnc_amt')
             / NULLIF(SUM(bl.amount) FILTER (WHERE bl.category_code = 'line_alowd_chrg_amt'), 0), 1) AS patient_share_pct
FROM silver.benefit_lines bl
JOIN silver.benefits b ON b.benefit_id = bl.benefit_id
JOIN silver.claims c ON c.claim_id = b.claim_id
GROUP BY 1;
