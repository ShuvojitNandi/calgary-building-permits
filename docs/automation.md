# Automation

This project automates the parts that make sense in the cloud and keeps the rest on demand. This page lists which is which, so nothing here is overstated.

## What is automated and what is not

| Step | Tool | How it runs | Automated? |
|---|---|---|---|
| Extract permits from the City of Calgary API | Python (`extract/extract_permits.py`) | Run by hand | No |
| Load staging, transform, and upsert into the model | SSIS package (`ssis/`) plus the stored procedure `dbo.usp_LoadPermitModel` | Run by hand from Visual Studio | No |
| Weekly summary email with spike flag | Azure Logic Apps | Every Monday at 8:00 (Mountain Time) | Yes |
| Excel refresh and PDF export | VBA macro in `excel/calgary-permits-summary.xlsm` | Button on the Summary sheet | On demand |
| Monthly permit report | SSRS (`ssrs/`), parameters for year and month | Run from Visual Studio preview or export | On demand |
| Power BI dashboard refresh | Power BI Desktop | Refresh by hand | No |

## Weekly summary (Azure Logic Apps)

**What it does.** Once a week, the Logic App reads one row from the view `rpt.WeeklySummary` in Azure SQL and emails a short summary:

- the date the data runs through
- permits issued in the last 7 days
- the usual weekly pace (average of the previous 8 weeks)
- the ratio between the two (the spike ratio)
- estimated value issued in the last 7 days
- when the pipeline last loaded the model, taken from `dbo.LoadLog`

**Spike rule.** If the spike ratio is above 1.5 (last 7 days are more than 1.5 times the previous 8-week weekly average), the subject line starts with "Unusual spike". Only increases are flagged. A drop does not change the subject.

**How it is built.**

1. Trigger: Recurrence, weekly, Monday 8:00, Mountain Time.
2. Action: SQL Server "Execute a SQL query (V2)" running `SELECT * FROM rpt.WeeklySummary;`
3. Action: Compose, which takes the first row of the result.
4. Action: Send an email using the Gmail connector. The subject is built with an expression and the body is HTML with the values above.

The exported definition is in `azure/logic-app-weekly-summary.json`. Identifiers and the recipient address were replaced with placeholders.

**Status.** Disabled after testing to avoid waking the free database. Re-enable on the Logic App's Overview page.

**Notes on running it.**

- The free-tier Azure SQL database pauses when idle. The first connection after a pause can fail, so a failed run is usually fixed by running it again after a minute.
- The server setting "Allow Azure services and resources to access this server" is on, because the Logic App connects from Azure. The login it uses is read-only (see Security below).
- The summary describes the data as of the last pipeline load. If the pipeline has not been run, the email reports the older data date. The "last load" line makes this visible.

## Excel refresh and export

The workbook connects to `rpt.PermitsFlat` through Power Query and loads it into the Data Model. The macro `RefreshAndExport` refreshes all connections, waits for the queries to finish, and exports the Summary sheet to a time-stamped PDF next to the workbook.

## SSRS monthly report

`MonthlyPermitSummary.rdl` calls `rpt.usp_MonthlyPermitSummary` with a year and a month and returns permits, estimated value, and homes by sector, with the same month of the previous year for comparison. It is built in Visual Studio and exported to PDF (see `docs/sample-monthly-report.pdf`). It is not deployed to a report server.

To open the SSRS project after cloning the repo, recreate the shared data source: name `AzurePermits`, type Microsoft SQL Server, connection string `Data Source=<server>.database.windows.net;Initial Catalog=CalgaryPermits`, credentials set to "Prompt for credentials."

## Security

- Reporting tools (Excel, SSRS, the Logic App) connect as `report_reader`, a database user with `SELECT` and `EXECUTE` on the `rpt` schema only. It cannot read or change the underlying tables directly.
- No passwords, tokens, or connection credentials are stored in this repository. SSRS prompts for credentials, Excel and Power BI keep them in the user's own credential store, and the Logic App keeps them in its Azure connection.
- The pipeline's admin login is used only for creating the database objects and running the load.

## Limits and what I would do next

- The extract and load are manual. Azure SQL Database has no SQL Server Agent, so scheduling them in the cloud would use Azure Data Factory, or Windows Task Scheduler on a machine that can run the Python script and the SSIS package.
- Power BI refresh is manual because the report is not published to the Power BI Service.
- The spike check compares one week against an 8-week average and is meant as a prompt to look at the data, not as a statistical test.