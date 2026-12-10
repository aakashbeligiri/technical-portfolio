# Technical Portfolio

A static, responsive portfolio by Aakash Beligiri, Senior .NET Developer. It highlights experience documented in the source resume and provides an independent Employee Management and Reporting System demonstration using fictional records.

## Run locally

From this directory, run `./run-local.ps1`, then open `http://localhost:8000`. The included Node.js static server is used so browser clipboard features work. Run `./run-local.ps1` with Node.js installed. Python is an alternate; opening `index.html` directly can disable clipboard access under `file://`.

## Demonstration project

The browser interface includes employee search and department filtering, salary rollups, an accessible registration form, an attendance report preview, and a simulated ETL validation interaction. These are client-side previews backed by synthetic data. They do not connect to SQL Server, SSRS, SSIS, or an ASP.NET API.

## SQL Server

Open `samples/sql/employee-demo.sql` in SSMS and execute it in a disposable development instance. It creates `EmployeeDemo`, relational Department/Employee/Attendance tables, sample records, a parameterized paging procedure, a reporting view, attendance aggregation, ranking/window examples, SARGable date filters, indexes, and transaction error handling.

The script requires permission to create a database and objects. Review it before running in any shared instance. Performance tuning is an exercise: run the before and after predicates with representative data, capture actual execution plans, and compare logical reads and CPU/elapsed time with `SET STATISTICS IO/TIME`. No execution timings or percentage improvements are claimed here.

## SSRS

` samples/ssrs/` (see directory) contains a parameterized report dataset procedure and a sample RDL definition for a browser-independent report authoring starting point. The RDL has not been validated or deployed. Open it with Report Builder or Visual Studio with the Reporting Services Projects extension, configure a local shared data source, and verify dataset mapping, parameter types, rendering, export, and permissions in a test SSRS environment before deployment.

The live page contains a clearly labeled browser report preview. It is not an SSRS runtime.

## SSIS

`samples/ssis/ssis-implementation-guide.md` documents a Flat File Source to staging and validation flow. The CSVs in `data/` contain synthetic valid and invalid/duplicate rows. No DTSX package is included, and no SSIS execution is claimed. Build and test in Visual Studio with the SSIS Projects extension and a SQL Server/SSIS Catalog environment.

## .NET and Azure DevOps

`samples/dotnet/EmployeeEndpoints.cs` illustrates a minimal API endpoint contract, async repository dependency injection, and HTTP response behavior. It is a code sample, not a complete running service. `samples/devops/azure-pipelines.yml` demonstrates restore/build/test stages and requires adaptation to a real solution and test project.

## Accessibility

The website uses semantic landmarks, heading hierarchy, a skip link, explicit labels, keyboard-operable controls, visible focus, table captions and scoped headers, and live status messages. The resume documents WCAG 2.1 AA work and JAWS validation in government applications. The portfolio itself has not been certified as conformant. Run axe or WAVE, test keyboard-only navigation, and verify with NVDA/JAWS. Review errors and responsive reflow manually.

## Testing status and limitations

This is a static client-side demo. No live SQL Server, SSRS, SSIS, .NET service, or authenticated system is connected. No performance measurements, WCAG certification, RDL validation, or deployment testing is claimed. Browser interactions should be checked locally before sharing.

## GitHub Pages

1. Create a repository named `technical-portfolio` under the intended GitHub account.
2. From this directory, initialize Git, commit the project, and push to the repository's default branch.
3. In repository Settings → Pages, select deployment from the default branch and `/ (root)`.
4. Wait for the Pages build to finish; verify the URL shown by GitHub Pages. Replace `GITHUB-USERNAME` with the actual account name.

The original resume, contact details, and proprietary client code are not included. Confirm the repository owner and public visibility before publishing.

