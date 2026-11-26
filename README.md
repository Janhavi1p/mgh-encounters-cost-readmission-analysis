# 🏥 MGH Encounters, Cost & Readmission Analysis
**Disclaimer:** The dataset used in this project was sourced from Maven Analytics and is utilized strictly for educational purposes, skill development, and portfolio demonstration. All rights and ownership of the original data belong to the respective provider.

**Tools:** SQL Server · Python (pandas) · Excel (Power Query, PivotTables) · Power BI (DAX)
**Dataset:** [Maven Analytics – Hospital Patient Records](https://mavenanalytics.io/data-playground/hospital-patient-records) · 5 tables · 27,891 encounters · 47,701 procedures · 974 patients · 2011–2022

> 🚧 **Status:** Phase 1 (scoping & data load) in progress.

---

## 📌 Business Problem
**Stakeholder:** the CEO of Massachusetts General Hospital (MGH), with Operations, Finance and Quality leads as secondary audiences.
The CEO needs one view of **patient volume, cost & insurance coverage, and patient return behaviour** to support staffing, payer strategy and readmission-reduction decisions.

## 🔍 What Makes This Analysis Different
- **Defines every KPI before calculating it**, and logs each judgement call with its impact. Example: the "over 24 hours" question gives 75 encounters if the cut is strictly over 24h, and 1,152 if it is 24h or more, because 1,077 inpatient encounters last exactly 24h ([decision log](docs/decision_log.md)).
- **Separates "uninsured" from "zero coverage".** More encounters have zero payer coverage than are recorded as `NO_INSURANCE`.
- **Compares two readmission definitions** (any encounter within 30 days vs inpatient-to-inpatient) instead of picking one silently.
- **Reconciles every headline number across SQL, Python, Excel and Power BI** ([validation log](docs/validation_log.md)).

Full scoping: [docs/01_project_scoping.md](docs/01_project_scoping.md)

## ❓ Business Questions
| Objective | Questions |
|---|---|
| **1 · Encounters overview** | Encounters per year · % mix by encounter class per year · % of encounters over vs under 24 hours |
| **2 · Cost & coverage** | Encounters with zero payer coverage (count, %) · Top 10 procedures by frequency (with avg base cost) · Top 10 procedures by avg base cost (with frequency) · Avg total claim cost by payer |
| **3 · Patient behaviour** | Unique patients per quarter · Patients readmitted within 30 days · Patients with the most readmissions |

## 🏗️ Architecture
```mermaid
flowchart LR
    A[CSV files] --> B[(SQL Server<br/>raw schema)]
    B --> C[(SQL Server<br/>clean schema)]
    C --> D[SQL analysis]
    C --> E[Python EDA]
    C --> F[Excel reconciliation]
    C --> G[Power BI dashboard]
```

## 📂 Repository Structure
```
├── README.md
├── data/                 # source files not committed; see data/README.md
├── sql/
│   ├── 00_create_db_and_load_raw.sql
│   └── 01_data_audit.sql
├── notebooks/            # Python EDA & cross-validation
├── excel/                # reconciliation workbook
├── powerbi/              # .pbix dashboard
├── images/               # dashboard screenshots
└── docs/
    ├── 01_project_scoping.md
    ├── data_dictionary.md
    ├── decision_log.md
    └── validation_log.md
```

## 🧹 Data Preparation
_Coming in Phase 2: audit results, cleaning rules and their impact._

## 📊 Key Findings
_Coming after analysis._

## 📈 Dashboard
_Screenshots and walkthrough coming after the dashboard phase._

## 💡 Recommendations
_Coming after analysis._

## ⚠️ Limitations
- A single hospital, so no comparisons between organizations.
- Medication and immunization line items aren't included, so `TOTAL_CLAIM_COST` can't be fully broken down.
- The records appear to be synthetic (generated) patient data. Findings show the analytical method, not real clinical conclusions.