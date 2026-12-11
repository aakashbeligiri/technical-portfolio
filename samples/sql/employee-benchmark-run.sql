-- Run employee-demo.sql, employee-benchmark-setup.sql, then this file in EmployeeDemo.
-- Both queries return the same result set. STATISTICS XML emits an actual runtime plan;
-- save the XML and message output for the tested server and data volume before reporting measurements.
USE EmployeeDemo;
GO
DECLARE @DepartmentId int=2,@Status varchar(20)='Active',@Year int=2024,@NamePrefix nvarchar(60)=N'First4';
SET STATISTICS IO ON; SET STATISTICS TIME ON; SET STATISTICS XML ON;
-- Baseline: YEAR(HireDate) is non-SARGable for a normal index on HireDate.
SELECT EmployeeId,FirstName,LastName,JobTitle,HireDate,AnnualSalary
FROM dbo.Employee
WHERE DepartmentId=@DepartmentId AND EmploymentStatus=@Status
  AND YEAR(HireDate)=@Year AND FirstName LIKE @NamePrefix+N'%';
-- Revised: a half-open date range preserves the HireDate predicate as searchable.
SELECT EmployeeId,FirstName,LastName,JobTitle,HireDate,AnnualSalary
FROM dbo.Employee
WHERE DepartmentId=@DepartmentId AND EmploymentStatus=@Status
  AND HireDate>=DATEFROMPARTS(@Year,1,1) AND HireDate<DATEFROMPARTS(@Year+1,1,1)
  AND FirstName LIKE @NamePrefix+N'%';
SET STATISTICS XML OFF; SET STATISTICS TIME OFF; SET STATISTICS IO OFF;
GO
-- Compare logical reads and CPU/elapsed time per statement. Check whether the optimizer
-- chooses a seek or scan based on selectivity, estimated rows, and needed lookups.
-- A scan can be the right plan when many rows qualify or a covering scan costs less.
-- Additional indexes improve some reads but consume storage and increase write/maintenance cost.
