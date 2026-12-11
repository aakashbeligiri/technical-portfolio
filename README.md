# Technical Portfolio

A responsive portfolio and independent Employee Management and Reporting System demonstration by Aakash Beligiri. The system uses synthetic employee data. The website is static: interactive browser examples do not connect to SQL Server, SSRS, SSIS, or the API project.

## Run the website locally

Run `./run-local.ps1` from this directory with Node.js installed, then open `http://localhost:8000`.

## SQL Server samples

Use a disposable SQL Server 2019+ development instance. In SSMS, run `samples/sql/employee-demo.sql` to create the database and baseline schema, then `samples/sql/employee-advanced.sql` for parameterized search, reporting datasets, staging/audit objects, and the transactional import demonstration. Run `samples/ssrs/attendance-dataset.sql` for the attendance report procedure.

For the large-data exercise, run `samples/sql/employee-benchmark-setup.sql` after the baseline setup. It creates 100,000 synthetic employee rows and 300,000 attendance rows. Then run `samples/sql/employee-benchmark-run.sql` with actual execution plans enabled. It sets `STATISTICS IO`, `STATISTICS TIME`, and `STATISTICS XML`; compare actual plans and the messages tab for both query forms. The included candidate index covers selected query columns, but its usefulness depends on workload and selectivity. No measured performance result is claimed: the scripts have not been run against an authenticated SQL Server connection in this environment.

See `samples/sql/performance-tuning.md` for the query-shape case study and `samples/sql/blocking-deadlocks-parameter-sniffing.md` for production investigation examples. The benchmark data setup is repeatable only after cleaning up the reserved synthetic employee ID range; cleanup statements are commented at the bottom of its setup script.

## SSRS

`samples/ssrs/` includes employee details, department salary summary, and attendance RDLs, plus their dataset procedures and a setup/validation guide. Dataset columns, stored procedure names, and report parameters are aligned. Status text in the employee and attendance reports has supplementary conditional text color. RDL files are XML-well-formed but have not been validated in Report Builder/Visual Studio, previewed, or deployed to SSRS. No data-source credentials are included.

## SSIS

`samples/ssis/ssis-implementation-guide.md` describes a CSV-to-staging ETL design, including conversion, lookup, derived values, conditional routing, duplicate handling, rejected rows, audit counts, and transactional promotion. `samples/sql/employee-advanced.sql` contains the executable SQL staging/promotion portion and `data/employees-rejected.csv` is a synthetic rejected-row example. No DTSX package was available or executed; the website ETL preview is explicitly a browser simulation.

## ASP.NET Core API

`samples/dotnet/EmployeeDemo.Api/` contains a small .NET 10 minimal API using asynchronous parameterized SQL access, dependency injection, validation, Problem Details, and structured logging. Run `employee-demo.sql` and `employee-advanced.sql` first. Set `ConnectionStrings__EmployeeDemo` in the environment to a development-only SQL Server connection string, then run `dotnet run --project samples/dotnet/EmployeeDemo.Api`. Create requests require an explicit positive `EmployeeId` because the demonstration schema uses a non-identity key. This project has not been exercised against a live database here.

Unit tests for request validation are in `samples/dotnet/EmployeeDemo.Api.Tests/`; `dotnet test` completed successfully with 2 passing tests. They do not test database integration. The API is a sample service, not a production-ready authenticated application.

## Front end and accessibility

The site demonstrates semantic HTML, a skip link, labeled controls, keyboard-visible focus, accessible table structure, live updates, and form validation. The site was audited locally with axe-core 4.14.1 against WCAG 2.0/2.1 A and AA tags at desktop and mobile viewports. The committed `tests/accessibility/results.json` and `docs/accessibility-test-results.md` record the results and scope. Automated checks are not a conformance determination; no screen-reader audit of this site is claimed. I have professional experience implementing WCAG 2.1 AA practices and testing with JAWS for government applications.

`samples/accessibility-patterns.md` contains focused before/after examples. `samples/frontend/portfolio-layout.scss` is a standalone example of variables, mixins, responsive layout, and focus styling. `tests/accessibility/` contains the reproducible Playwright/axe browser test harness; from that folder, run `npm ci` and `npm test` with Chrome available. Set `CHROME_PATH` if Chrome is installed elsewhere.

## CI and validation

`samples/devops/azure-pipelines.yml` is an example pipeline. See `docs/accessibility-test-results.md` for the current browser audit, and use the target tools/environment to validate SQL execution, RDL rendering, and SSIS behavior before relying on those runtime results. The local test results file does not imply that SQL Server, SSRS, or SSIS were available.

The public Pages site is hosted at [aakashbeligiri.github.io/technical-portfolio](https://aakashbeligiri.github.io/technical-portfolio/). All demo data is synthetic, and the source contains no credentials or proprietary client code.
