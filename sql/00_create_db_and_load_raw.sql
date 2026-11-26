/* =====================================================================
   Hospital Patient Records | 00 - Create database and land raw CSVs
   ---------------------------------------------------------------------
   Source : Maven Analytics Data Playground - Hospital Patient Records
   Engine : SQL Server 2017+ (needs BULK INSERT ... FORMAT = 'CSV')

   Design principle
     [raw]   = exact copy of the CSVs, every column stored as text.
               Nothing is converted, trimmed or fixed here, so a bad
               value can never make the load fail or silently vanish.
     [clean] = typed, validated tables built in script 02 (later step).

   BEFORE RUNNING
     1. Put the 5 CSVs in one folder the SQL Server *service* can read,
        e.g. C:\Data\hospital_patient_records\
        (Downloads/Desktop usually fail: the service account has no access.)
     2. Ctrl+H: replace  C:\Data\hospital_patient_records\  with your folder.
     3. File names assumed: encounters.csv, procedures.csv, patients.csv,
        payers.csv, organizations.csv
   ===================================================================== */

IF DB_ID('HospitalDB') IS NULL
    CREATE DATABASE HospitalDB;
GO
USE HospitalDB;
GO

IF SCHEMA_ID('raw')   IS NULL EXEC('CREATE SCHEMA raw');
IF SCHEMA_ID('clean') IS NULL EXEC('CREATE SCHEMA clean');
GO

/* ---------------------------------------------------------------------
   1. Raw landing tables
   - Column names exactly as in the CSV headers.
   - All VARCHAR, sized generously: an oversized value makes BULK INSERT
     raise a truncation error instead of silently cutting data.
   - SNOMED codes stay text: some procedure codes are 17 digits, which
     overflows INT, and codes are identifiers, not quantities.
   --------------------------------------------------------------------- */
DROP TABLE IF EXISTS raw.encounters;
CREATE TABLE raw.encounters (
    Id                   VARCHAR(50),
    [START]              VARCHAR(30),
    [STOP]               VARCHAR(30),
    PATIENT              VARCHAR(50),
    ORGANIZATION         VARCHAR(50),
    PAYER                VARCHAR(50),
    ENCOUNTERCLASS       VARCHAR(30),
    CODE                 VARCHAR(30),
    DESCRIPTION          VARCHAR(255),
    BASE_ENCOUNTER_COST  VARCHAR(30),
    TOTAL_CLAIM_COST     VARCHAR(30),
    PAYER_COVERAGE       VARCHAR(30),
    REASONCODE           VARCHAR(30),
    REASONDESCRIPTION    VARCHAR(255)
);

DROP TABLE IF EXISTS raw.procedures;
CREATE TABLE raw.procedures (
    [START]              VARCHAR(30),
    [STOP]               VARCHAR(30),
    PATIENT              VARCHAR(50),
    ENCOUNTER            VARCHAR(50),
    CODE                 VARCHAR(30),
    DESCRIPTION          VARCHAR(255),
    BASE_COST            VARCHAR(30),
    REASONCODE           VARCHAR(30),
    REASONDESCRIPTION    VARCHAR(255)
);

DROP TABLE IF EXISTS raw.patients;
CREATE TABLE raw.patients (
    Id                   VARCHAR(50),
    BIRTHDATE            VARCHAR(20),
    DEATHDATE            VARCHAR(20),
    PREFIX               VARCHAR(20),
    FIRST                VARCHAR(100),
    LAST                 VARCHAR(100),
    SUFFIX               VARCHAR(20),
    MAIDEN               VARCHAR(100),
    MARITAL              VARCHAR(10),
    RACE                 VARCHAR(50),
    ETHNICITY            VARCHAR(50),
    GENDER               VARCHAR(10),
    BIRTHPLACE           VARCHAR(150),
    ADDRESS              VARCHAR(150),
    CITY                 VARCHAR(100),
    STATE                VARCHAR(50),
    COUNTY               VARCHAR(100),
    ZIP                  VARCHAR(20),   -- text: keeps leading zeros (e.g. 02186)
    LAT                  VARCHAR(30),
    LON                  VARCHAR(30)
);

DROP TABLE IF EXISTS raw.payers;
CREATE TABLE raw.payers (
    Id                   VARCHAR(50),
    NAME                 VARCHAR(100),
    ADDRESS              VARCHAR(150),
    CITY                 VARCHAR(100),
    STATE_HEADQUARTERED  VARCHAR(10),
    ZIP                  VARCHAR(20),
    PHONE                VARCHAR(30)
);

DROP TABLE IF EXISTS raw.organizations;
CREATE TABLE raw.organizations (
    Id                   VARCHAR(50),
    NAME                 VARCHAR(150),
    ADDRESS              VARCHAR(150),
    CITY                 VARCHAR(100),
    STATE                VARCHAR(10),
    ZIP                  VARCHAR(20),
    LAT                  VARCHAR(30),
    LON                  VARCHAR(30)
);
GO

/* ---------------------------------------------------------------------
   2. Bulk load
   FIRSTROW = 2        skip the header row
   ROWTERMINATOR       files use Windows line endings (CR LF = 0x0d0a)
   CODEPAGE = '65001'  files are UTF-8 (with a BOM on the header line)
   KEEPNULLS           empty fields land as NULL, not ''
   TABLOCK             faster, minimally logged load
   --------------------------------------------------------------------- */
BULK INSERT raw.encounters
FROM 'C:\Data\hospital_patient_records\encounters.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0d0a',
      CODEPAGE = '65001', KEEPNULLS, TABLOCK);

BULK INSERT raw.procedures
FROM 'C:\Data\hospital_patient_records\procedures.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0d0a',
      CODEPAGE = '65001', KEEPNULLS, TABLOCK);

BULK INSERT raw.patients
FROM 'C:\Data\hospital_patient_records\patients.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0d0a',
      CODEPAGE = '65001', KEEPNULLS, TABLOCK);

BULK INSERT raw.payers
FROM 'C:\Data\hospital_patient_records\payers.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0d0a',
      CODEPAGE = '65001', KEEPNULLS, TABLOCK);

BULK INSERT raw.organizations
FROM 'C:\Data\hospital_patient_records\organizations.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDTERMINATOR = ',', ROWTERMINATOR = '0x0d0a',
      CODEPAGE = '65001', KEEPNULLS, TABLOCK);
GO

/* ---------------------------------------------------------------------
   3. Load reconciliation: row counts must match the source files
      Expected values come from profiling the CSVs with pandas.
   --------------------------------------------------------------------- */
SELECT tbl, loaded_rows, expected_rows,
       CASE WHEN loaded_rows = expected_rows THEN 'PASS' ELSE 'FAIL' END AS status
FROM (
          SELECT 'encounters'    AS tbl, COUNT(*) AS loaded_rows, 27891 AS expected_rows FROM raw.encounters
    UNION ALL SELECT 'procedures',          COUNT(*),              47701                FROM raw.procedures
    UNION ALL SELECT 'patients',            COUNT(*),                974                FROM raw.patients
    UNION ALL SELECT 'payers',              COUNT(*),                 10                FROM raw.payers
    UNION ALL SELECT 'organizations',       COUNT(*),                  1                FROM raw.organizations
) AS t;

-- Spot-check: no stray carriage returns or BOM characters landed in the data
SELECT TOP (3) Id, [START], ENCOUNTERCLASS, REASONDESCRIPTION FROM raw.encounters;
SELECT COUNT(*) AS rows_with_CR_in_last_col
FROM raw.encounters
WHERE REASONDESCRIPTION LIKE '%' + CHAR(13) + '%';   -- expect 0
