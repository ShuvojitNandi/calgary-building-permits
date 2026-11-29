# Project Scope: Calgary Building Permits

## What this is
An end-to-end reporting project built on the City of Calgary's open Building Permits data: pulling it from the API, modelling it in SQL Server and Azure SQL, and turning it into dashboards and reports that anyone can read.

## Questions it answers
1. Where in Calgary is the most building happening, and how has that changed over the years?
2. How long does it take to get a permit approved, and which permit types are the slowest?
3. How much construction value was approved this year compared to the same point last year?
4. What is driving growth: new homes, commercial projects, or renovations?

## Data
- Source: City of Calgary Open Data, Building Permits dataset (Socrata API)
- Window: permits applied for from 2015 onward
- Grain: one row per permit

## Tech stack and what each piece does
- **Python**: pulls the data from the API and saves it as a CSV
- **SQL Server / Azure SQL**: staging, star-schema model, validation queries, reporting views
- **SSIS**: loads the CSV into staging and runs the transform
- **Power BI**: interactive dashboard, DAX measures, row-level security
- **SSRS**: one paginated monthly summary report
- **Excel (Power Query, Power Pivot, VBA)**: companion workbook with a refresh-and-export macro
- **Azure Logic Apps or Data Factory**: scheduled automation that runs the refresh and sends a summary
- **GitHub**: version control, documentation, and a public write-up

## Data quality approach
Check row counts against the API, look for duplicate permits, bad dates, and zero or missing costs, and reconcile totals between staging and the final model. Everything gets written down in `docs/data-profile.md`.

## Out of scope
- Forecasting or predictive modelling
- Real-time or live-streaming data
- Ranking or evaluating individual contractors
- Showing individual property addresses on the public dashboard
- Adjusting costs for inflation (values are in nominal dollars)