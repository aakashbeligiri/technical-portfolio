# SSRS Report Authoring Notes

These are illustrative authoring inputs; not opened, validated, or deployed in an SSRS environment.

Create a shared SQL Server data source targeting EmployeeDemo. Add a stored procedure dataset for `dbo.Report_AttendanceSummary`, map `StartDate`, `EndDate`, and nullable `DepartmentId` report parameters, and validate date boundaries. Group by department, sort by employee name, and show present/absent counts. Conditional formatting should include a text or icon cue as well as color. Enable CSV/Excel/PDF rendering only after validating output and access controls.

For performance, filter in SQL, return only needed rows and columns, inspect the execution plan, and test parameter selectivity. Troubleshoot missing parameters, credential failures, timeouts, subscriptions, and rendering size through report server logs and execution history.


AttendanceSummary.rdl is an illustrative starter report definition. It has only been checked for XML well-formedness, not validated by Report Builder, Visual Studio, or SSRS. It refers to a shared data source named EmployeeDemo and expects the procedure from attendance-dataset.sql.

