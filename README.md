# Healthcare Data Lakehouse

[![checks](https://github.com/Learnerd1/healthcare-data-lakehouse/actions/workflows/checks.yml/badge.svg)](https://github.com/Learnerd1/healthcare-data-lakehouse/actions/workflows/checks.yml)


A healthcare data engineering project built with Python, Apache Airflow, PostgreSQL, and Docker. This project demonstrates the design and implementation of an integrated hospital clinical data lakehouse that ingests, preserves, processes, standardises, validates, and integrates healthcare data from multiple sources to support analytics, reporting, and evidence-based decision-making.

## Overview

Healthcare data is generated across different systems, formats, and healthcare domains. Bringing these datasets together requires reliable data pipelines, consistent terminology, data quality controls, and interoperability standards.

This project explores these challenges through the development of an end-to-end healthcare data engineering platform.

The project adopts a **Medallion Architecture (Bronze, Silver, and Gold)** to organise data ingestion, processing, and transformation into distinct layers:

- **Bronze Layer:** Ingests and preserves raw healthcare data from different sources while retaining their original structures and values for traceability and future processing.
- **Silver Layer:** Applies data cleaning, standardisation, deduplication, validation, and data quality checks to produce structured and consistent healthcare datasets.
- **Gold Layer:** Integrates processed datasets into analytics-ready tables and models to support healthcare reporting, operational analytics, and clinical data analysis.

The initial implementation focuses on three major clinical data domains:

- **Patient Data:** Patient demographic and identification information.
- **Encounter Data:** Patient visits and associated healthcare encounters.
- **Observation Data:** Clinical observations, including laboratory results and other measurable clinical information.

The architecture is designed to accommodate additional healthcare domains, including diagnoses, procedures, medications, radiology, and billing data as the project evolves.

## Data Sources

The project combines synthetic clinical data with publicly available healthcare reference data to demonstrate healthcare data integration in a practical and reproducible environment.

| Data Source | Purpose |
|---|---|
| [Synthea](https://github.com/synthetichealth/synthea) | Generates synthetic patient records and clinical data, including FHIR R4 resources. |
| [Nigeria Health Facility Registry (NHFR)](https://hfr.fmohconnect.gov.ng/) | Provides Nigerian healthcare facility reference data. |
| [LOINC](https://loinc.org/) | Supports the identification and standardisation of laboratory tests and clinical observations. |
| [SNOMED CT](https://www.snomed.org/) | Supports clinical terminology standardisation and consistent representation of clinical concepts. |

Synthea serves as the primary source of synthetic clinical data, allowing the project to demonstrate healthcare data ingestion and interoperability without relying on identifiable patient records.

NHFR provides a Nigerian healthcare context through facility reference information. These datasets will be ingested and processed independently, with appropriate validation before any relationships are established.

The project does not assume that synthetic patients represent Nigeria's actual patient population or that they received care at facilities listed in NHFR.

## Architecture

The project follows a **Medallion Lakehouse Architecture**:

**Data Sources → Data Ingestion → Bronze → Silver → Gold → Analytics and Reporting**

Each layer serves a specific purpose in transforming raw healthcare data into structured, standardised, integrated, and analytics-ready information.

**FHIR R4 (Fast Healthcare Interoperability Resources)** is incorporated as the primary healthcare data interoperability format. Original FHIR resources are preserved in the Bronze layer before selected resources are parsed into relational structures for subsequent processing.

Clinical terminology integration is supported through **SNOMED CT** and **LOINC**, helping maintain consistent representations of clinical concepts and observations.

**Apache Airflow** orchestrates data ingestion, transformation, and validation workflows, while **PostgreSQL** provides the relational storage environment.

**Docker and Docker Compose** provide containerisation and service management to support a reproducible development environment.

## Architecture Diagram

```mermaid
%%{init: {'theme':'neutral'}}%%
flowchart LR
    subgraph SRC["Sources"]
        S1["Synthea FHIR R4 bundles (JSON)"]
        S2["LOINC table (CSV)"]
        S3["NHFR API (planned)"]
    end

    subgraph ING["Python loaders"]
        L1["fhir_loader"]
        L2["reference_loader"]
        REJ["data/rejected (bad records)"]
    end

    subgraph WH["PostgreSQL warehouse (Docker)"]
        B["Bronze<br/>raw FHIR JSON, reference records, ingestion log"]
        S["Silver<br/>patients, encounters, observations, conditions, procedures, medications, claims, benefits, imaging, LOINC codes"]
        Q["Data quality checks (27) and quality gate"]
        G["Gold<br/>12 reporting tables"]
    end

    AF["Apache Airflow<br/>lakehouse_pipeline (daily)"]
    BI["Power BI"]

    S1 --> L1 --> B
    S2 --> L2 --> B
    S3 -.-> B
    L1 --> REJ
    L2 --> REJ
    B --> S --> Q --> G --> BI
    AF -.->|"runs and orders every step"| L1
    AF -.-> S
    AF -.-> Q
    AF -.-> G
```

Each layer keeps its source: every Silver row carries the `bronze_id` of the raw resource it came from. The dotted NHFR line is planned and not built yet.
## Tech Stack

| Technology | Application |
|---|---|
| Python | Data ingestion, processing, transformation, and validation |
| Apache Airflow | Workflow orchestration and pipeline scheduling |
| PostgreSQL | Healthcare data storage and management |
| Docker | Application and service containerisation |
| Docker Compose | Multi-container service management |
| Pandas | Data manipulation and transformation |
| SQLAlchemy | Database connectivity and interaction |
| Psycopg | PostgreSQL database driver |
| SQL | Data querying and transformation |
| HL7 FHIR R4 | Healthcare data interoperability |
| SNOMED CT | Clinical terminology standardisation |
| LOINC | Laboratory and observation terminology |
| Pytest | Testing and validation |
| Power BI | Analytics and reporting |
| Git and GitHub | Version control and project documentation |

## Project Objectives

The project aims to:

1. Design and implement an end-to-end healthcare data engineering pipeline.
2. Ingest clinical and healthcare reference data from multiple sources and formats.
3. Implement a Medallion Architecture for organised healthcare data processing.
4. Integrate FHIR R4 resources into a relational data environment.
5. Apply clinical terminology standardisation using SNOMED CT and LOINC.
6. Implement data quality checks, validation, deduplication, and data traceability mechanisms.
7. Orchestrate data pipelines using Apache Airflow.
8. Develop integrated, analytics-ready healthcare datasets for reporting and decision support.
9. Demonstrate practical applications of healthcare data interoperability and data engineering.

## Repository Structure

```text
healthcare-data-lakehouse/
│
├── airflow/
│   ├── dags/
│   ├── logs/
│   ├── plugins/
│   └── config/
│
├── data/
│   ├── raw/
│   │   ├── synthea/
│   │   ├── loinc/
│   │   ├── snomed/
│   │   └── nhfr/
│   ├── processed/
│   └── rejected/
│
├── docker/
│   └── warehouse/
│
├── scripts/
│
├── sql/
│   ├── bronze/
│   ├── silver/
│   └── gold/
│
├── src/
│   └── health_lakehouse/
│       ├── common/
│       ├── database/
│       ├── ingestion/
│       ├── transformation/
│       └── validation/
│
├── tests/
├── docs/
├── requirements.txt
├── README.md
└── .gitignore
```

## Project Status

**The core pipeline is complete. NHFR ingestion is deferred (API key requested, not yet received).**

Working:

- Docker PostgreSQL warehouse with Bronze, Silver and Gold schemas.
- Python loaders for FHIR bundles and CSV reference data. Rejected records are saved to `data/rejected`.
- Bronze: Synthea FHIR R4 1K sample (1,180 patients) and the LOINC table.
- Silver: patients, encounters, observations, conditions, procedures, medications, claims, benefits, imaging and LOINC codes.
- 27 data quality checks, and a quality gate that stops the pipeline before Gold when a check fails.
- 12 Gold tables for the Power BI dashboard (dashboard in progress).
- Apache Airflow DAG that runs the whole pipeline daily.
- Pytest tests (database tests are skipped when no warehouse is running) and GitHub Actions checks.

Not done yet:

- NHFR facility data (waiting for API access).
- Validation against the official SNOMED CT release. The licence was not obtained on purpose.
- ICD classification, left out for now.
- Dashboard polish.

## Current Results

| Layer | Content |
|---|---|
| Bronze | About 527,000 Synthea FHIR resources from 1,180 patient files, and 112,405 LOINC records. Every load is logged in `bronze.ingestion_batches`. |
| Silver | 1,180 patients, 46,868 encounters, 259,929 observations, plus conditions, procedures, medications, claims, benefits, imaging studies and LOINC codes. |
| Data quality | 27 checks (missing values, orphan records, date order, Bronze to Silver counts, LOINC code match, billing and imaging links). All passed on the latest run. |
| Gold | 12 reporting tables for patients, visits, conditions, medications, billing and imaging. |
## Getting Started

Requirements: Docker Desktop, Python 3.12 or later, PowerShell.

1. Copy `docker/warehouse/.env.example` to `docker/warehouse/.env` and set your own username and password.
2. Create the shared network and start the warehouse:

```powershell
docker network create lakehouse_net
cd docker\warehouse
docker compose up -d
```

3. Create the schemas and Bronze tables:

```powershell
cd ..\..
Get-Content .\sql\create_schemas.sql -Raw | docker exec -i healthcare-warehouse-db sh -c 'psql -U $POSTGRES_USER -d $POSTGRES_DB'
```

4. Set up Python:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
```

5. Download the data into `data/raw/` (not included in this repository): the Synthea sample FHIR R4 files into `data/raw/synthea_1k`, and the LOINC table (free account and licence required) into `data/raw/loinc`.
6. Start Airflow (web page on `localhost:8085`). Create `airflow/.env` with `WAREHOUSE_USER` and `WAREHOUSE_PASSWORD`, then:

```powershell
cd airflow
docker compose up -d
```

7. Add an Airflow connection named `healthcare_warehouse` (host `warehouse-db`, port `5432`), then run the `lakehouse_pipeline` DAG.
8. Run the tests:

```powershell
python -m pytest -v
```

The raw data files, LOINC files and all `.env` files are excluded from Git.
## Billing Data Notes

Claims and benefits come from Synthea and use synthetic US-style amounts in US dollars. They do not represent Nigerian costs. In this data, the claim header total does not equal the sum of the service lines, while the line items match the benefit records exactly, so line-item charges are used as the cost measure. Every payer shows the same 80/20 payment split, which comes from how Synthea writes its records and is not a real payer pattern.
## Radiology Data Notes

Imaging data comes from the Synthea ImagingStudy resources (977 studies, 249 patients). The data holds study records only (modality, body site, number of image records), with no image files and no radiology reports. All DiagnosticReport resources in this sample are laboratory reports, so they are not used for radiology. Most CT studies belong to a small number of patients, so imaging counts are better read as patients and studies than as image records.
## Data Dictionary

The full list of tables and columns is in [docs/DATA_DICTIONARY.md](docs/DATA_DICTIONARY.md).

## Limitations

- The clinical data is synthetic (Synthea). It does not represent Nigeria's patient population, and costs are synthetic US-style amounts in US dollars.
- There are no privacy or access controls, because no real patient data is used.
- The project runs on one machine with local Docker containers. Passwords and keys in the Compose files are local placeholders, not real secrets.
- Patients come with one clean ID each, so patient matching across systems is not covered.
- Terminology work covers LOINC only.
## Expected Outcome

The expected outcome is a functional and reproducible healthcare data engineering platform that demonstrates how clinical and healthcare reference data can be ingested, preserved, standardised, validated, integrated, and transformed into reliable datasets for healthcare analytics, operational reporting, and evidence-based decision-making.
