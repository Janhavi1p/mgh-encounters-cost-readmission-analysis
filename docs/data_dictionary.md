# Data Dictionary

Reference for the `hospital_db` tables used in this project. Descriptions come from the original Maven / Synthea dictionary (`docs/data_dictionary_original.csv`). Types, null counts and notes were added after profiling the raw CSVs.

This project was built solely to showcase data analysis, SQL querying, and reporting skills. The dataset is used purely for personal learning and non-commercial portfolio demonstration.

- **Source:** Synthea synthetic patient data, Massachusetts General Hospital, packaged by Maven Analytics

## Tables at a glance

| Table | Rows | One row is... | Primary key |
|---|---|---|---|
| encounters | 27,891 | one patient visit or stay | `Id` |
| procedures | 47,701 | one procedure done during an encounter | none (see notes) |
| patients | 974 | one patient | `Id` |
| payers | 10 | one insurer or program | `Id` |
| organizations | 1 | one hospital | `Id` |

## encounters

| Column | Description | Clean type | Nulls | Distinct | Notes |
|---|---|---|---|---|---|
| `Id` | Primary key of the encounter | `varchar(36)` | 0 | 27,891 | Unique |
| `START` | Start date-time, ISO-8601 UTC | `datetimeoffset(0)` | 0 | 27,541 | Converted to Boston local time for reporting (D2) |
| `STOP` | End date-time, ISO-8601 UTC | `datetimeoffset(0)` | 0 | 27,765 | Never before `START` |
| `PATIENT` | FK → patients.`Id` | `varchar(36)` | 0 | 974 | 0 orphans |
| `ORGANIZATION` | FK → organizations.`Id` | `varchar(36)` | 0 | 1 | 0 orphans |
| `PAYER` | FK → payers.`Id` | `varchar(36)` | 0 | 10 | 0 orphans |
| `ENCOUNTERCLASS` | Encounter class | `varchar(20)` | 0 | 6 | `ambulatory`, `outpatient`, `urgentcare`, `emergency`, `wellness`, `inpatient` |
| `CODE` | SNOMED-CT encounter code | `varchar(20)` | 0 | 45 | Identifier: stored as text |
| `DESCRIPTION` | Encounter type description | `varchar(100)` | 0 | 53 | |
| `BASE_ENCOUNTER_COST` | Base cost, excluding line items | `decimal(12,2)` | 0 | 5 | Range 85.55 – 146.18 |
| `TOTAL_CLAIM_COST` | Total cost including all line items | `decimal(12,2)` | 0 | 13,529 | 89 rows = 0 (D6) |
| `PAYER_COVERAGE` | Amount covered by the payer | `decimal(12,2)` | 0 | 5,606 | 13,586 rows = 0 |
| `REASONCODE` | SNOMED-CT diagnosis code (only when the encounter targeted a condition) | `varchar(20)` | 19,541 | 73 | Null = no specific condition (not missing data) |
| `REASONDESCRIPTION` | Description of the reason code | `varchar(100)` | 19,541 | 73 | |

## procedures

| Column | Description | Clean type | Nulls | Distinct | Notes |
|---|---|---|---|---|---|
| `START` | When the procedure was performed (UTC) | `datetimeoffset(0)` | 0 | 39,251 | |
| `STOP` | When the procedure was completed (UTC) | `datetimeoffset(0)` | 0 | 42,263 | |
| `PATIENT` | FK → patients.`Id` | `varchar(36)` | 0 | 793 | Always matches the encounter's patient |
| `ENCOUNTER` | FK → encounters.`Id` | `varchar(36)` | 0 | 14,670 | 0 orphans |
| `CODE` | SNOMED-CT procedure code | `varchar(20)` | 0 | 157 | Up to 17 digits: text, not INT |
| `DESCRIPTION` | Procedure description | `varchar(255)` | 0 | 163 | 4 codes have 2 spellings (D7) |
| `BASE_COST` | Line-item cost of the procedure | `decimal(12,2)` | 0 | 8,268 | |
| `REASONCODE` | SNOMED-CT reason for the procedure | `varchar(20)` | 36,945 | 46 | |
| `REASONDESCRIPTION` | Description of the reason code | `varchar(100)` | 36,945 | 46 | |

## patients

| Column | Description | Clean type | Nulls | Distinct | Notes |
|---|---|---|---|---|---|
| `Id` | Primary key | `varchar(36)` | 0 | 974 | |
| `BIRTHDATE` | Date of birth | `date` | 0 | 880 | |
| `DEATHDATE` | Date of death | `date` | 820 | 148 | Null = alive at extract |
| `PREFIX` | Name prefix | `varchar(10)` | 0 | 3 | |
| `FIRST` | First name | `varchar(50)` | 0 | 842 | |
| `LAST` | Last name | `varchar(50)` | 0 | 498 | |
| `SUFFIX` | Name suffix | `varchar(10)` | 953 | 3 | |
| `MAIDEN` | Maiden name | `varchar(50)` | 588 | 279 | |
| `MARITAL` | M = married, S = single | `char(1)` | 1 | 2 | |
| `RACE` | Primary race | `varchar(20)` | 0 | 6 | |
| `ETHNICITY` | Primary ethnicity | `varchar(20)` | 0 | 2 | |
| `GENDER` | M / F | `char(1)` | 0 | 2 | |
| `BIRTHPLACE` | Town of birth | `varchar(100)` | 0 | 297 | |
| `ADDRESS` | Street address | `varchar(100)` | 0 | 974 | |
| `CITY` | City | `varchar(50)` | 0 | 29 | |
| `STATE` | State | `varchar(30)` | 0 | 1 | |
| `COUNTY` | County | `varchar(30)` | 0 | 5 | |
| `ZIP` | ZIP code | `varchar(10)` | 142 | 70 | 
| `LAT` / `LON` | Coordinates | `decimal(18,15)` | 0 | 974 | |

> ⚠️ **Dictionary vs file mismatch:** the dictionary lists `Middle` and `FIPS County Code` for patients, but **neither column exists in `patients.csv`**.

## payers 

| Column | Description | Clean type | Notes |
|---|---|---|---|
| `Id` | Primary key | `varchar(36)` | |
| `NAME` | Payer name | `varchar(50)` | Includes `NO_INSURANCE` |
| `ADDRESS`, `CITY`, `STATE_HEADQUARTERED`, `ZIP`, `PHONE` | Payer contact details | `varchar` | All blank for `NO_INSURANCE`. Aetna and Cigna ZIPs are 4 digits (`6156`, `6002`) because the source dropped the leading zero |

## organizations

| Column | Description | Clean type |
|---|---|---|
| `Id` | Primary key | `varchar(36)` |
| `NAME`, `ADDRESS`, `CITY`, `STATE`, `ZIP` | Hospital details | `varchar` |
| `LAT`, `LON` | Coordinates | `decimal(9,6)` |
