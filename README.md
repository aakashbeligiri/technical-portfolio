# Technical Portfolio

A responsive technical portfolio by Aakash Beligiri, Senior .NET Developer, with an independent Employee Management and Reporting System built around synthetic records.

## Run locally

Run `./run-local.ps1` from this folder with Node.js installed, then open `http://localhost:8000`. The included static server enables the browser clipboard feature. Python can also serve the site; opening `index.html` directly may disable clipboard access.

## Demonstration project

The interactive site includes employee search and department filters, salary totals, an accessible form, attendance report preview, and ETL validation simulation. All employee records are synthetic. Browser interactions demonstrate client-side behavior and do not connect to SQL Server, SSRS, SSIS, or an ASP.NET service.

## SQL Server

Open `samples/sql/employee-demo.sql` in SSMS and run it in a disposable development instance. It creates the `EmployeeDemo` database, Department, Employee, and Attendance tables, sample rows, a parameterized paging procedure, a reporting view, attendance aggregation, ranking/window-function examples, SARGable date filters, indexes, and transaction error handling.

The script needs permission to create a database and objects. Review it before use in a shared environment. The tuning walkthrough compares query shapes and describes measuring actual plans, logical reads, and CPU/elapsed time with `SET STATISTICS IO/TIME`. The sample dataset is too small for meaningful performance measurements; no timings or improvement percentages are claimed.

## SSRS

`samples/ssrs/` includes a parameterized attendance dataset and an RDL starter. The RDL is XML-well-formed but has not been validated or deployed in SSRS. Open it with Report Builder or Visual Studio and the Reporting Services Projects extension, configure the shared data source, then verify parameter mapping, rendering, export, and permissions in a test environment. The website's report preview is browser-based and is not an SSRS runtime.

## SSIS

`samples/ssis/ssis-implementation-guide.md` outlines a CSV-to-staging workflow with conversion, validation, lookup, reject handling, and transactional promotion. The CSVs contain synthetic valid and invalid examples. No DTSX package is included, and the workflow has not been executed in SSIS. Build and test it with the SSIS Projects extension and a SQL Server/SSIS Catalog environment.

## .NET and Azure DevOps

`samples/dotnet/EmployeeEndpoints.cs` shows an asynchronous minimal API endpoint using a repository dependency and standard HTTP responses. It is a focused code example, not a complete running service. `samples/devops/azure-pipelines.yml` demonstrates restore, build, and test steps; adapt it to a solution and test project.

## Accessibility

I have implemented WCAG 2.1 AA practices and performed manual JAWS testing for government applications. This site uses semantic landmarks, a skip link, labeled controls, keyboard-operable interactions, visible focus, table captions and headers, and status messages. I have not completed a full accessibility audit of the site and do not claim full WCAG conformance. For further review, test with axe or WAVE, navigate with the keyboard, and check screen-reader output with NVDA or JAWS.

## Validation status

The browser search, department filter, ETL preview, accessible form validation, and code-copy interaction have been checked locally. JavaScript syntax and local file delivery were checked. SQL execution, measured query performance, SSRS rendering, SSIS package execution, .NET service behavior, and full WCAG conformance have not been validated in their target environments.

## GitHub Pages

The site is a static HTML, CSS, and JavaScript project and can be hosted from the repository root. In repository Settings → Pages, choose deployment from the `main` branch and `/ (root)`, then wait for the Pages build to complete. The repository does not include contact details or proprietary client code.
