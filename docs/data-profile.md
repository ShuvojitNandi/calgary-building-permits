# Data Profile: Calagary Building Permits

## Extraction
- Soucre: City of Calgary Open Data, Building Permits (SODA2 API)
- Window: permits applied for on or after 2015-01-01
- Rows pulled: 238,975 across 24 columns (heavy location columns left out on purpose)
- API count vs. rows pulled: 238,975 vs. 238,975 (match)
- Date ranges applied 2015-01-02 to 2026-11-27; issued 2015-01-02 to 2026-11-26; completed 2015-01-05 to 2026-11-26

## Findings and decisions
| Check | Result | Decision|
|---|---|---|
| Duplicate permit numbers | 0 | PermitNum is the business key |
| Missing EstProjectCost | 24,708 (10.3%): 8,036 are demolition permits (all of them have no cost); the other 16,672 (7.2% of building permits) are real gaps, mostly Residential Improvement (9.8% missing) and Commercial / Multi Family (7.1%) | Leave as NULL; value measures use Building permits only; report cost coverage next to every value total |
| Zero or negative cost | 0 | None needed |
| Placeholder-looking costs | 1 under $1, 608 under $100, 2,892 under $1,000 | Flag costs under $100 as suspect and leave them out of value measures; dollar impact is negligible |
| Missing IssuedDate | 14,307 (6.0%): mostly Cancelled before issue (8,302), Hold (1,748), In Review (654) and permits still in intake | Expected; treated as not issued. 19 Completed permits with no issued date are logged as exceptions |
| Issued before applied | 1 | Keep row, set DaysToIssue to NULL, log as an exception |
| Completed before issued | 28 | Keep row, set DaysToComplete to NULL, log as exceptions |
| Completed date on non-Completed statuses | 16,734, mostly Cancelled (10,097), Expired (3,204), File Closed (2,573) and Refused (800) | Date appears to be a file-closure date, not a construction-finish date; build-duration measures only use status = Completed |
| Completed status with no completed date | 9 | DaysToComplete is NULL; excluded from build-duration measures |
| Missing TotalSqFt | 181,762 (76.1%) | Expected (only single construction permits); not used in headline metrics |
| Missing ContractorName / ApplicantName | 101,012 (42.3%) / 81,186 (34.0%) | Contractor analysis out of scope; left out of the model |
| Missing community (name, code) | 159 (0.07%) | Label as "Unknown" |
| Missing WorkClassMapped | 4,342 (1.8%) | Label as "Unknown" |
| PermitTypeMapped has only 2 values | Building 230,939; Demolition 8,036 | Use PermitType and PermitClassGroup for breakdowns instead |
| 24 distinct statuses | See notebook | Group into a StatusGroup column in DimStatus |
| Largest permits | Top 10 are all Commercial / Multi Family, from $868M down to $162M; two are from 2026 | Keep; total value is lumpy, so dashboards show permit counts alongside value |


## Notes
- Costs are in nominal dollars.
- Permits applied for before 2015 but issued later are not in the window, so early-2015 issued counts are slightly understated.
- The data runs through late November 2026, so a year-to-date comparison must stop at the same calendar date last year, not compare against a full prior year.
- The ten largest permits were checked against their descriptions and are real large projects (e.g. the Calgary Cancer Centre, BMO Centre expansion, SAIT Campus Centre redevelopment), so they are kept.

## Definitions used in this project
- **Issued:** IssuedDate is not null. This includes permits that were later cancelled, expired or closed, since they were issued at the time.
- **Approval time:** IssuedDate minus AppliedDate, only for permits with both dates and a non-negative result. Reported as a median.
- **Build duration:** CompletedDate minus IssuedDate, only for status = Completed.
- **Permit value:** EstProjectCost for Building permits (demolitions excluded) with cost of $100 or more.
- **Status groups:**
  - Completed: Completed
  - Active: Issued Permit, Final Phase, Work Restarted, Re-instated, Pre Backfill Phase, Pre Board Phase
  - Closed: Cancelled, Expired, Refused, File Closed, Suspended-Expired
  - Pre-issuance / in review: everything else (Application Received, New, In Review, Pending..., Hold...)
- **Sector groups (for the growth question):** Housing (Single Family, Two Family, Townhouse, Apartment, Secondary Suites, Additional Dwelling); Commercial and Industrial; Institutional and Government; Accessories (Garage, Swimming Pool, Retaining Wall); Other (General, Special Function Ten, Unspecified). Combined with New vs. Existing work class, this gives categories like new housing and housing renovations.

## Exceptions
- Community code UND was used for two names: UNIVERSITY DISTRICT (243 permits) and "Undefined" (138 permits). "Undefined" appears to be a placeholder from the source, so it is [treated as Unknown / relabelled as University District, based on the permit coordinates]. DimCommunity went from 308 to 307 rows.