DROP TABLE IF EXISTS silver.claim_items;
DROP TABLE IF EXISTS silver.claims;
CREATE TABLE silver.claims AS
SELECT DISTINCT ON (resource_id)
    resource_id AS claim_id,
    bronze_id,
    regexp_replace(resource_json #>> '{patient,reference}', '^(urn:uuid:|Patient/)', '') AS patient_id,
    (SELECT regexp_replace(it #>> '{encounter,0,reference}', '^(urn:uuid:|Encounter/)', '')
       FROM jsonb_array_elements(resource_json -> 'item') AS it
      WHERE it #>> '{encounter,0,reference}' IS NOT NULL
      LIMIT 1) AS encounter_id,
    resource_json #>> '{provider,display}' AS provider_name,
    resource_json #>> '{type,coding,0,code}' AS claim_type,
    resource_json ->> 'status' AS status,
    (resource_json ->> 'created')::TIMESTAMPTZ AS created_at,
    (resource_json #>> '{total,value}')::NUMERIC AS total_amount,
    resource_json #>> '{total,currency}' AS currency,
    resource_json #>> '{insurance,0,coverage,display}' AS payer
FROM bronze.fhir_resources
WHERE resource_type = 'Claim'
ORDER BY resource_id, bronze_id;
ALTER TABLE silver.claims ADD PRIMARY KEY (claim_id);

CREATE TABLE silver.claim_items AS
SELECT
    sc.claim_id,
    (it.item ->> 'sequence')::INT AS item_sequence,
    regexp_replace(it.item #>> '{encounter,0,reference}', '^(urn:uuid:|Encounter/)', '') AS encounter_id,
    it.item #>> '{productOrService,coding,0,code}' AS service_code,
    it.item #>> '{productOrService,coding,0,display}' AS service_description,
    (it.item #>> '{net,value}')::NUMERIC AS net_amount
FROM silver.claims sc
JOIN bronze.fhir_resources b ON b.bronze_id = sc.bronze_id
CROSS JOIN LATERAL jsonb_array_elements(b.resource_json -> 'item') AS it(item);

DROP TABLE IF EXISTS silver.benefit_lines;
DROP TABLE IF EXISTS silver.benefits;
CREATE TABLE silver.benefits AS
SELECT DISTINCT ON (resource_id)
    resource_id AS benefit_id,
    bronze_id,
    regexp_replace(resource_json #>> '{patient,reference}', '^(urn:uuid:|Patient/)', '') AS patient_id,
    regexp_replace(resource_json #>> '{claim,reference}', '^(urn:uuid:|Claim/)', '') AS claim_id,
    resource_json #>> '{provider,display}' AS provider_name,
    (resource_json ->> 'created')::TIMESTAMPTZ AS created_at
FROM bronze.fhir_resources
WHERE resource_type = 'ExplanationOfBenefit'
ORDER BY resource_id, bronze_id;
ALTER TABLE silver.benefits ADD PRIMARY KEY (benefit_id);

CREATE TABLE silver.benefit_lines AS
SELECT
    sb.benefit_id,
    (it.item ->> 'sequence')::INT AS item_sequence,
    regexp_replace(a.adj #>> '{category,coding,0,code}', '^.*/', '') AS category_code,
    a.adj #>> '{category,coding,0,display}' AS category_display,
    (a.adj #>> '{amount,value}')::NUMERIC AS amount
FROM silver.benefits sb
JOIN bronze.fhir_resources b ON b.bronze_id = sb.bronze_id
CROSS JOIN LATERAL jsonb_array_elements(b.resource_json -> 'item') AS it(item)
CROSS JOIN LATERAL jsonb_array_elements(it.item -> 'adjudication') AS a(adj);

ALTER TABLE silver.claims RENAME COLUMN total_amount TO header_total_amount;
ALTER TABLE silver.claims ADD COLUMN items_total NUMERIC;
UPDATE silver.claims c
SET items_total = COALESCE(i.s, 0)
FROM (SELECT claim_id, SUM(net_amount) AS s FROM silver.claim_items GROUP BY claim_id) i
WHERE i.claim_id = c.claim_id;
UPDATE silver.claims SET items_total = 0 WHERE items_total IS NULL;
