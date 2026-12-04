# Data Dictionary

Generated from the warehouse. Lists every table, column and data type in the Bronze, Silver and Gold schemas.

## bronze.fhir_resources

| Column | Type |
|---|---|
| bronze_id | bigint |
| batch_id | uuid |
| source_system | character varying |
| resource_type | character varying |
| resource_id | character varying |
| source_file | text |
| resource_json | jsonb |
| content_hash | character varying |
| ingested_at | timestamp with time zone |

## bronze.ingestion_batches

| Column | Type |
|---|---|
| batch_id | uuid |
| source_name | character varying |
| source_type | character varying |
| source_file | text |
| ingestion_status | character varying |
| records_received | integer |
| records_loaded | integer |
| records_rejected | integer |
| started_at | timestamp with time zone |
| completed_at | timestamp with time zone |
| error_message | text |

## bronze.reference_records

| Column | Type |
|---|---|
| reference_id | bigint |
| batch_id | uuid |
| dataset_name | character varying |
| source_record_id | character varying |
| record_json | jsonb |
| ingested_at | timestamp with time zone |

## gold.cost_by_encounter_class

| Column | Type |
|---|---|
| encounter_class | character varying |
| claim_count | bigint |
| patient_count | bigint |
| total_service_charges | numeric |
| avg_charges_per_claim | numeric |

## gold.cost_by_payer

| Column | Type |
|---|---|
| payer | text |
| claim_count | bigint |
| patient_count | bigint |
| total_service_charges | numeric |
| avg_charges_per_claim | numeric |

## gold.cost_by_year

| Column | Type |
|---|---|
| year | integer |
| claim_type | text |
| claim_count | bigint |
| total_service_charges | numeric |

## gold.encounters_monthly

| Column | Type |
|---|---|
| month | date |
| encounter_class | character varying |
| encounter_count | bigint |
| unique_patients | bigint |

## gold.imaging_by_body_site

| Column | Type |
|---|---|
| body_site_code | text |
| body_site | text |
| modality | text |
| study_count | bigint |
| patient_count | bigint |

## gold.imaging_by_demographics

| Column | Type |
|---|---|
| gender | character varying |
| age_group_at_study | text |
| modality | text |
| study_count | bigint |
| patient_count | bigint |

## gold.imaging_by_modality

| Column | Type |
|---|---|
| modality | text |
| study_count | bigint |
| patient_count | bigint |

## gold.patient_demographics

| Column | Type |
|---|---|
| gender | character varying |
| age_group | text |
| patient_count | bigint |

## gold.patient_summary

| Column | Type |
|---|---|
| patient_id | character varying |
| gender | character varying |
| city | text |
| state | text |
| age | integer |
| is_deceased | boolean |
| total_encounters | bigint |
| first_encounter | timestamp with time zone |
| last_encounter | timestamp with time zone |
| latest_bmi | numeric |

## gold.payment_split_by_payer

| Column | Type |
|---|---|
| payer | text |
| benefit_count | bigint |
| allowed_charges | numeric |
| paid_by_payer | numeric |
| patient_coinsurance | numeric |
| patient_share_pct | numeric |

## gold.top_conditions

| Column | Type |
|---|---|
| description | text |
| condition_count | bigint |
| patient_count | bigint |

## gold.top_medications

| Column | Type |
|---|---|
| description | text |
| prescription_count | bigint |
| patient_count | bigint |

## silver.benefit_lines

| Column | Type |
|---|---|
| benefit_id | character varying |
| item_sequence | integer |
| category_code | text |
| category_display | text |
| amount | numeric |

## silver.benefits

| Column | Type |
|---|---|
| benefit_id | character varying |
| bronze_id | bigint |
| patient_id | text |
| claim_id | text |
| provider_name | text |
| created_at | timestamp with time zone |

## silver.claim_items

| Column | Type |
|---|---|
| claim_id | character varying |
| item_sequence | integer |
| encounter_id | text |
| service_code | text |
| service_description | text |
| net_amount | numeric |

## silver.claims

| Column | Type |
|---|---|
| claim_id | character varying |
| bronze_id | bigint |
| patient_id | text |
| encounter_id | text |
| provider_name | text |
| claim_type | text |
| status | text |
| created_at | timestamp with time zone |
| header_total_amount | numeric |
| currency | text |
| payer | text |
| items_total | numeric |

## silver.conditions

| Column | Type |
|---|---|
| condition_id | character varying |
| bronze_id | bigint |
| patient_id | text |
| encounter_id | text |
| snomed_code | text |
| description | text |
| clinical_status | text |
| onset_time | timestamp with time zone |
| abatement_time | timestamp with time zone |
| description_clean | text |

## silver.data_quality_results

| Column | Type |
|---|---|
| run_at | timestamp with time zone |
| check_name | text |
| table_name | text |
| total_rows | bigint |
| failed_rows | bigint |
| status | text |

## silver.encounters

| Column | Type |
|---|---|
| encounter_id | character varying |
| bronze_id | bigint |
| patient_id | character varying |
| encounter_class | character varying |
| encounter_type | text |
| reason | text |
| start_time | timestamp with time zone |
| end_time | timestamp with time zone |
| provider_org_id | character varying |

## silver.imaging_series

| Column | Type |
|---|---|
| imaging_study_id | character varying |
| series_number | integer |
| modality_code | text |
| modality | text |
| body_site_code | text |
| body_site | text |
| number_of_instances | integer |
| started_at | timestamp with time zone |
| body_site_clean | text |

## silver.imaging_studies

| Column | Type |
|---|---|
| imaging_study_id | character varying |
| bronze_id | bigint |
| patient_id | text |
| encounter_id | text |
| status | text |
| started_at | timestamp with time zone |
| number_of_series | integer |
| number_of_instances | integer |

## silver.loinc_codes

| Column | Type |
|---|---|
| loinc_num | character varying |
| bronze_id | bigint |
| component | text |
| property | text |
| time_aspect | text |
| system | text |
| scale_type | text |
| method_type | text |
| loinc_class | text |
| status | text |
| long_common_name | text |
| short_name | text |
| example_ucum_units | text |

## silver.medication_requests

| Column | Type |
|---|---|
| medication_request_id | character varying |
| bronze_id | bigint |
| patient_id | text |
| encounter_id | text |
| rxnorm_code | text |
| description | text |
| status | text |
| authored_on | timestamp with time zone |

## silver.observations

| Column | Type |
|---|---|
| observation_id | character varying |
| bronze_id | bigint |
| patient_id | character varying |
| encounter_id | character varying |
| category | character varying |
| code | character varying |
| description | text |
| value_number | numeric |
| value_unit | character varying |
| value_text | text |
| effective_time | timestamp with time zone |

## silver.patient_metrics

| Column | Type |
|---|---|
| patient_id | character varying |
| age | integer |
| is_deceased | boolean |
| total_encounters | bigint |
| first_encounter | timestamp with time zone |
| last_encounter | timestamp with time zone |
| latest_bmi | numeric |

## silver.patients

| Column | Type |
|---|---|
| patient_id | character varying |
| bronze_id | bigint |
| given_name | text |
| family_name | text |
| gender | character varying |
| birth_date | date |
| death_date | timestamp with time zone |
| marital_status | character varying |
| city | text |
| state | text |

## silver.procedures

| Column | Type |
|---|---|
| procedure_id | character varying |
| bronze_id | bigint |
| patient_id | text |
| encounter_id | text |
| snomed_code | text |
| description | text |
| status | text |
| performed_start | timestamp with time zone |
| performed_end | timestamp with time zone |
| description_clean | text |

## silver.snomed_codes_observed

| Column | Type |
|---|---|
| snomed_code | text |
| description | text |
| name_variants | bigint |
| used_in | text |
| usage_count | bigint |
