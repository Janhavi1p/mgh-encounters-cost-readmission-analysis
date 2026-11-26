# 01 · Project Scoping & Business Framing

> **Status:** Phase 1 draft. The KPI definitions marked *Pending (D#)* are waiting on the decisions in [decision_log.md](decision_log.md).

---

## 1. Business problem

Massachusetts General Hospital (the only organization in this dataset) has 11+ years of encounter, procedure, patient and payer records. It needs one view that answers three questions:

1. **Volume & mix:** how much activity the hospital handles, what kinds of visits, and how long they last.
2. **Cost & coverage:** where care costs money and how much of that cost payers actually cover.
3. **Patient behaviour:** how many patients use the hospital over time, and who comes back soon after a visit.

## 2. Stakeholders and the decisions they make

| Stakeholder | Decision this analysis supports | Objective |
|---|---|---|
| **CEO of MGH (primary audience)** | Overall hospital performance: volume trends, coverage gaps, readmission risk | 1, 2, 3 |
| Hospital Operations / COO | Staff and capacity planning by encounter class; bed planning for long stays | 1 |
| Finance / Revenue Cycle | Where uncovered care is concentrated; payer mix and payer negotiations | 2 |
| Clinical leadership / Service lines | Which procedures drive volume and which drive cost | 2 |
| Quality & Care Management | Readmission-reduction targets; which patients need follow-up | 3 |

## 3. Data in scope

| Table | Grain (one row = …) | Rows | Primary key |
|---|---|---|---|
| `encounters` | one patient visit | 27,891 | `Id` |
| `procedures` | one procedure done during an encounter | 47,701 | none in the file. `START`+`PATIENT`+`ENCOUNTER`+`CODE` was unique when profiled |
| `patients` | one patient | 974 | `Id` |
| `payers` | one insurer (includes `NO_INSURANCE`) | 10 | `Id` |
| `organizations` | one hospital | 1 | `Id` |

**Date coverage:** encounter `START` runs from 2011-01-02 to 2022-02-05 (UTC).

### Out of scope / known gaps
- **One hospital only.** No comparisons between organizations are possible.
- **No medication or immunization tables.** `TOTAL_CLAIM_COST` includes those line items, but we can't break them out.
- **No clinical outcomes** (diagnosis severity, mortality linked to an encounter), so readmissions can't be risk-adjusted.
- **Synthetic data.** Patient names have numeric suffixes (e.g. `Nikita578`), which suggests generated records. Findings show the method; they are not real-world clinical conclusions.

## 4. Business questions → KPI definitions

| # | Question | KPI / formula | Source & grain | Edge cases handled |
|---|---|---|---|---|
| 1a | Total encounters per year | `COUNT(encounters.Id)` grouped by year of `START` | encounters | Time zone for year boundaries *(Pending D2)*; 2022 is a partial year *(Pending D3)* |
| 1b | % of encounters per class, per year | class encounters ÷ all encounters that year × 100 | encounters | Each year's percentages must add up to 100%. The stored value is `urgentcare` (no space) |
| 1c | % of encounters over vs under 24h | encounters in bucket ÷ all encounters × 100. Duration = `STOP` − `START` in **seconds** | encounters | 1,077 encounters last exactly 24h *(Pending D1)*. Extreme outliers (longest = 1,872 days) |
| 2a | Encounters with zero payer coverage, and the % | `COUNT(*) WHERE PAYER_COVERAGE = 0` ÷ all encounters | encounters | Zero coverage happens for insured patients too, not just `NO_INSURANCE`. Report both groups |
| 2b | Top 10 most frequent procedures + average base cost | `COUNT(*)` and `AVG(BASE_COST)` grouped by procedure **`CODE`** | procedures | 4 codes have 2 description spellings, so group by `CODE`, not `DESCRIPTION`. Ties at rank 10 (`TOP 10 WITH TIES` / `DENSE_RANK`) |
| 2c | Top 10 procedures by highest average base cost + times performed | `AVG(BASE_COST)` and `COUNT(*)` grouped by `CODE` | procedures | Rarely performed procedures can top a ranking by average. Always show the count next to the average |
| 2d | Average total claim cost by payer | `AVG(TOTAL_CLAIM_COST)` grouped by payer `NAME` | encounters ⋈ payers | Costs are heavily skewed (mean 3,639.68 vs median 278.58), so show the median too. 89 encounters have a $0 claim *(Pending D6)* |
| 3a | Unique patients admitted each quarter | `COUNT(DISTINCT PATIENT)` per year-quarter | encounters | What "admitted" means *(Pending D4)*. Quarterly counts **can't be added up** to a total |
| 3b | Patients readmitted within 30 days | distinct patients with ≥1 encounter where next `START` − previous `STOP` is between 0 and 30 days | encounters (self-sequence via `LAG`/`LEAD`) | Which encounter classes count *(Pending D5)*. Overlapping encounters (negative gap). Report **patients** and **readmission events** separately |
| 3c | Patients with the most readmissions | readmission events per patient, ranked | encounters ⋈ patients | Ties (`DENSE_RANK`). Same definition as 3b |

## 5. Solution architecture

```mermaid
flowchart LR
    A[CSV files<br/>Maven Analytics] --> B[(SQL Server<br/>raw schema<br/>all text, untouched)]
    B --> C[(SQL Server<br/>clean schema<br/>typed + validated)]
    C --> D[SQL analysis<br/>11 business questions]
    C --> E[Python / Jupyter<br/>EDA + independent re-calculation]
    C --> F[Excel<br/>Power Query + Pivot reconciliation]
    C --> G[Power BI<br/>star schema + DAX dashboard]
    D & E & F & G --> H[validation_log.md<br/>numbers must match]
    H --> I[README case study<br/>GitHub]
```

| Layer | Tool | Why this tool |
|---|---|---|
| Ingestion | SQL Server `BULK INSERT` into `raw` | Repeatable, scripted and version-controlled. Text columns mean no silent type coercion |
| Cleaning & modelling | SQL Server `clean` schema + views | One source of truth that every downstream tool reads |
| Analysis | T-SQL (CTEs, window functions) | Set-based answers to the 11 questions, kept in Git as numbered scripts |
| EDA & second opinion | Python (pandas) | Distributions and outliers, plus recalculating the SQL answers a second way |
| Reconciliation | Excel | A familiar tool for stakeholders and a third check on the numbers |
| Presentation | Power BI | Interactive filters, time intelligence, executive storytelling |

## 6. Assumptions (to confirm)
1. `PAYER_COVERAGE = 0` exactly means "zero payer coverage". There are no nulls in this column.
2. Every encounter counts as activity, including wellness visits.
3. Costs are in a single currency (assumed USD; the dataset doesn't say).
