# SSRS attendance report

I develop and maintain SSRS reports using parameterized datasets, T-SQL stored procedures, shared data sources, and subscriptions. These files provide a sample attendance report for the independent Employee Management and Reporting System demonstration.

Create a shared SQL Server data source targeting `EmployeeDemo`. Configure a stored procedure dataset for `dbo.Report_AttendanceSummary`, mapping `StartDate`, `EndDate`, and nullable `DepartmentId`. Group by department, sort by employee name, and display present and absent counts. Add text or an icon alongside conditional color so status is not conveyed by color alone. Validate CSV, Excel, and PDF output and access controls before deployment.

For performance, filter in SQL, return only required columns and rows, inspect the execution plan, and test parameter selectivity. Investigate missing parameters, credential failures, timeouts, subscriptions, and rendering size through report server logs and execution history.

`AttendanceSummary.rdl` is an illustrative starter definition. Its XML is well-formed, but it has not been validated in Report Builder, Visual Studio, or SSRS and has not been deployed. It references a shared data source named `EmployeeDemo` and the procedure in `attendance-dataset.sql`.
