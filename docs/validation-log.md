# Validation Log: SQL Server Model

Environment: local SQL Server (Developer edition), database `CalgaryPermits`
Source file: `building_permits.csv` (238,975 permits applied for since 2015-01-01)
Run on: December 01, 2026
Scripts: `sql/01` to `sql/05`

## Results

| # | Check | Expected | Actual | Result |
|---|---|---|---|---|
| 1 | Staging rows / distinct permits / fact rows | 238,975 each | 238,975 each | Pass |
| 2 | Conversion failures (dates, costs) | 0 | 0 | Pass |
| 3 | Total estimated cost, staging vs. fact | Equal | Equal | Pass |
| 4 | Null cost / issued date / completed date | 24,708 / 14,307 / 19,434 | 24,708 / 14,307 / 19,434 | Pass |
| 5 | Issued before applied | 1 | 1 | Pass (documented exception) |
| 5 | Completed before issued | 28 | 28 | Pass (documented exception) |
| 5 | Negative DaysToIssue or DaysToComplete | 0 | 0 | Pass |
| 6 | Suspect-cost permits (cost under $100) | 608 | 608 | Pass |
| 6 | Value-eligible permits | Not set in advance | 213,659 | Cross-checked below |
| 6 | Issued permits | Not set in advance | 224,668 | Equals 238,975 minus 14,307 null issued dates |
| 7 | DimStatus rows | 24 | 24 | Pass |
| 7 | Other dimensions | Not set in advance | PermitType 5, Use 292, Work 9, Community 308 | Reviewed |
| 8 | Status groups | Sum to 238,975 | Completed 202,816; Closed 16,695; Active 14,135; Pre-issuance / in review 5,329 | Pass |

## Cross-checks
- Value-eligible permits: 230,939 building permits, minus 16,672 with missing cost, minus 608 suspect costs, equals 213,659. This matches the result in check 6.
- Status groups: the four groups add up to 238,975.
- Closed (16,695) matches the sum of Cancelled, Expired, Refused, File Closed and Suspended-Expired from the profile.

## Exceptions handled
- 1 permit was issued before it was applied for, and 28 were completed before they were issued. The rows are kept, and the affected day counts (DaysToIssue, DaysToComplete) are set to NULL so they do not distort the medians.
- Community code UND was used for two names: UNIVERSITY DISTRICT (243 permits) and "Undefined" (138 permits). "Undefined" appears to be a placeholder from the source, so it is [treated as Unknown / relabelled as University District, based on the permit coordinates]. DimCommunity went from 308 to 307 rows.

## Notes
- The load is re-runnable: new dimension values are inserted and permits are upserted by PermitNum.
- The CSV is loaded with BULK INSERT during development; SSIS replaces this in the next phase.
- Azure run matched local.