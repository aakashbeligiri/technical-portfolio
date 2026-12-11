# SSRS report samples

The three RDL files are illustrative starter reports for the synthetic `EmployeeDemo` database. Their dataset fields and parameters are aligned with the stored procedures listed below. The definitions are XML-well-formed, but have not been opened in Report Builder, schema-validated, rendered, or deployed to SSRS.

| Report | Dataset procedure | Parameters | Report behavior |
| --- | --- | --- | --- |
| `EmployeeDetails.rdl` | `dbo.Report_EmployeeDetails` in `../sql/employee-advanced.sql` | Nullable `DepartmentId`, `Status`, `HireDateFrom`, `HireDateToExclusive` | Department grouping, employee detail rows, status and date filters, currency/date expressions |
| `DepartmentSalarySummary.rdl` | `dbo.Report_DepartmentSalary` in `../sql/employee-advanced.sql` | Nullable `DepartmentId` | Department grouping and counts, active salary total and average expressions |
| `AttendanceSummary.rdl` | `dbo.Report_AttendanceSummary` in `attendance-dataset.sql` | Required inclusive `StartDate` and `EndDate`, nullable `DepartmentId` | Department grouping, present/absent/recorded day counts |

## Prepare and validate

1. Run `samples/sql/employee-demo.sql`, `samples/sql/employee-advanced.sql`, then `attendance-dataset.sql` in a disposable SQL Server instance.
2. Create a shared data source named `EmployeeDemo` in Report Server and configure credentials with least privilege. The RDL files reference this shared data source by name; no credentials are stored in the project.
3. Open each RDL in Report Builder or Visual Studio with the Reporting Services Projects extension. Refresh dataset fields, confirm parameter nullability and data types, and inspect expressions and grouping.
4. Preview with empty and selective parameters. Test page breaks, long text, empty departments, date boundaries, CSV/Excel/PDF exports, access controls, and subscriptions before deployment.
5. Deploy to a non-production folder and verify data-source bindings, execution logs, and report execution history.

## Troubleshooting

For timeouts, first reproduce with the same parameters and inspect the SQL execution plan, row counts, and reads. Check data-source connectivity and permissions, parameter mapping (especially nullable values and the exclusive hire-date upper bound), report-server logs, subscription history, and rendering size. Increase timeouts only after the underlying query and rendering behavior are understood.

Text values communicate report status; any conditional color is supplementary. The site's attendance preview is a browser simulation and is not rendered by SSRS.
