# Calgary Building Permits: Reporting Pipeline and Dashboard

An end-to-end reporting project on the City of Calgary's open building permits data. It pulls 238,975 permits (applied for since 2015) from the city's API, loads them into SQL Server and Azure SQL with SSIS, validates every load, and serves the results through a Power BI dashboard, an Excel workbook, an SSRS report, and a weekly email from Azure Logic Apps.

![Dashboard overview](docs/Images/09_powerBI-page-1.png)
![azure logic app](docs/Images/04_azure-logic-app.png)
![excel summary](docs/Images/06_excel_summary.png)
![power bi](docs/Images/13_powerBI-page-5.png)


## What the data shows

Data runs through Nov 26, 2026.

- **2026 is running behind 2025.** Calgary has issued $6,284M of building permits so far this year, 11.6% less than at the same point in 2025, across 19,433 permits (7.9% fewer). 2025 was the biggest year in the data at about $7.9 billion.
- **The money is downtown, the homes are in the new suburbs.** Downtown Commercial Core leads on permit value ($3.4B since 2015). Cornerstone leads on homes (about 8,000).
- **Housing is about 62% of permit value** across 2015 to 2026 (63% so far in 2026, 67% in 2025).
- **Approval is quick for most, slower for big projects.** The typical permit is issued in 14 days, while large commercial and multi-family projects take about 26. Median approval time went from about 7 days in 2016 to about 26 in 2026.

## How it works

```mermaid
flowchart LR
    A["City of Calgary Open Data API"] -->|Python extract| B["CSV"]
    B -->|SSIS package| C["Azure SQL: staging"]
    C -->|usp_LoadPermitModel| D["Star schema"]
    D --> E["rpt views"]
    E --> F["Power BI dashboard"]
    E --> G["Excel and VBA"]
    E --> H["SSRS monthly report"]
    E --> I["Logic Apps weekly email"]
```

| Layer | Tool | What it does |
|---|---|---|
| Extract | Python (`requests`, `pandas`) | Pages through the open data API and saves a CSV |
| Load | SSIS | Loads the CSV into staging, runs the transform, logs row counts and errors |
| Storage | SQL Server and Azure SQL Database | Staging, star schema (one fact table, six dimensions), reporting views |
| Dashboard | Power BI, DAX | Four pages plus a map, year-to-date comparisons, row-level security roles |
| Report | SSRS | Monthly paginated report by sector with prior-year comparison |
| Workbook | Excel (Power Query, Power Pivot, VBA) | Pivot summary with a refresh-and-export macro |
| Automation | Azure Logic Apps | Weekly summary email with a spike flag |

## Repository layout

```
extract/    Python extractor and profiling notebook
sql/        Numbered scripts: database, model, load procedure, validation, views
ssis/       SSIS project
powerbi/    Power BI report and theme
ssrs/       SSRS project (see note on the data source below)
excel/      Excel workbook with the VBA macro
azure/      Logic App definition (identifiers replaced with placeholders)
docs/       Data profile, validation log, automation notes, screenshots
data/sample 1,000-row sample of the extract
```

## Data quality

Every load is checked with eight reconciliation tests: row counts, conversion failures, cost totals between staging and the model, null counts, date exceptions, flags, dimension sizes and status groups. Issues found in the data (missing costs, placeholder-looking costs, date-order errors, one community code with two names) were flagged and documented rather than dropped. See [docs/data-profile.md](docs/data-profile.md) and [docs/validation-log.md](docs/validation-log.md).

The numbers also reconcile across tools. Excel, Power BI, and SSRS give the same totals and the same median approval time (14 days).

## Key definitions

- **Issued:** the permit has an issued date.
- **Permit value:** estimated cost on issued building permits, excluding demolitions, missing costs, and costs under $100.
- **Approval time:** days from applied date to issued date, shown as a median.
- **Build duration:** days from issued to completed, for permits marked Completed only.
- **Sector groups:** Housing (single family, two family, townhouse, apartment, secondary suites, additional dwelling); Commercial & Industrial; Institutional & Government; Accessories (garages, swimming pools, retaining walls); Other (general, special function, unspecified).

## Running it yourself

1. Create a database and run the scripts in `sql/` in order: `00` (local only), `01` to `04`, `06`, `07`, `08`. Script `09` creates a read-only reporting user, so set your own password first.
2. Install the Python packages in `requirements.txt`. Optionally put a Socrata app token in a `.env` file as `SOCRATA_APP_TOKEN`. Run `python extract/extract_permits.py`.
3. Open the SSIS project, point the connection manager at your server, and run the package.
4. Run `sql/05_validation.sql` and compare the results with the expected values in `docs/validation-log.md`.
5. Open the Power BI file, Excel workbook, and SSRS project and point their connections at your database.

Note: the SSRS data source is not stored in the repo. Recreate it with the name `AzurePermits`, type Microsoft SQL Server, connection string `Data Source=<server>.database.windows.net;Initial Catalog=CalgaryPermits`, and "Prompt for credentials".

## Limitations

- The extract and load are run by hand, and the Power BI report is not published to the Power BI Service. See [docs/automation.md](docs/automation.md) for what is and is not automated.
- Only permits applied for from 2015 onward are included, so early-2015 issued counts are slightly understated.
- Permits still waiting for approval are not counted in approval times, so recent medians can look better than they will end up.
- Costs are estimates in nominal dollars, and a few very large projects can swing a year.

## Data source

City of Calgary Open Data, Building Permits. License attribution: https://data.calgary.ca/Business-and-Economic-Activity/Building-Permits/c2es-76ed/about_data#:~:text=https%3A//data.calgary.ca/d/Open%2DData%2DTerms/u45n%2D7awa

## Author

Shuvojit Nandi | https://www.linkedin.com/in/shuvojit-nandi/