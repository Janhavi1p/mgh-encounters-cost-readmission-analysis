# Data

The source CSVs are **not committed** to this repository (see `.gitignore`). Download them from the original source:

**Source:** [Maven Analytics – Data Playground: Hospital Patient Records](https://mavenanalytics.io/data-playground/hospital-patient-records)

## Setup
1. Download and unzip the dataset.
2. Copy the files into `data/raw/` **and** into a folder the SQL Server service can read (e.g. `C:\Data\hospital_patient_records\`).
3. Rename them, if needed, to:

| File | Rows (excl. header) | Notes |
|---|---|---|
| `encounters.csv` | 27,891 | UTF-8 with BOM, CRLF line endings |
| `procedures.csv` | 47,701 | UTF-8 with BOM, CRLF line endings |
| `patients.csv` | 974 | UTF-8 with BOM, CRLF line endings |
| `payers.csv` | 10 | UTF-8 with BOM, CRLF line endings |
| `organizations.csv` | 1 | UTF-8 with BOM, CRLF line endings |
| `data_dictionary.csv` | 64 | Field descriptions (see `docs/data_dictionary.md`) |

4. Run `sql/00_create_db_and_load_raw.sql`. Its final query checks these row counts.

## Folder convention
- `raw/`: original files, never edited.
- `processed/`: outputs produced by SQL/Python (also not committed).
