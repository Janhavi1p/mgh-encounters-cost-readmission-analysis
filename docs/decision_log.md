# Decision Log

Every analytical judgement call is recorded here: what we chose, the alternatives, why, and what it changes in the numbers. Reviewers should be able to see how a result would differ under the alternative.

| ID | Topic | Options | Recommended | Impact on results (from profiling) | Status |
|---|---|---|---|---|---|
| D1 | 24-hour threshold (Q1c) | strictly > 24h · ≥ 24h | ≥ 24h, also reporting 3 buckets (< 24h / exactly 24h / > 24h) | > 24h = 75 encounters; ≥ 24h = 1,152 (1,077 are exactly 24h, all `inpatient`) | Pending |
| D2 | Reporting time zone | UTC (as stored) · Boston local (`Eastern Standard Time`, DST-aware) | Boston local | 18 encounters change year; 57 change quarter | Pending |
| D3 | Partial year 2022 | include · exclude · flag | Keep in totals; flag in trends; leave out of YoY growth | 2022 = 220 encounters, last `START` 2022-02-05 | Pending |
| D4 | "Admitted" in Q3a | any encounter · `inpatient` only | Any encounter (primary) + inpatient-only (deep dive) | TBD in Step 3 | Pending |
| D5 | Readmission definition (Q3b/3c) | (A) any encounter within 30 days of the previous one ending · (B) inpatient → inpatient within 30 days of discharge | Both; A = literal answer, B = clinical standard | TBD in Step 3 | Pending |
| D6 | $0 total-claim encounters | keep · exclude · flag | Keep + flag; show Q2d with and without them | 89 encounters, all with total claim < base cost | Pending |
| D7 | Procedure grouping key | `CODE` · `DESCRIPTION` | `CODE` (description = one chosen label per code) | 157 codes vs 163 code/description pairs | Decided (data-driven) |
| D8 | Raw data handling | overwrite in place · raw + clean layers | Raw kept untouched; cleaning only in `clean` | Full traceability back to the source files | Decided |
