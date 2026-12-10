# SQL Server performance tuning exercise

## Symptom

An employee search slows as the table grows. This is a reproducible query-shape exercise, not a measured production incident. The sample dataset is too small to demonstrate meaningful timing differences.

## Before

```sql
DECLARE @Search nvarchar(100)=N'Morgan', @DepartmentId int=1;
SELECT EmployeeId,FirstName,LastName,DepartmentId,HireDate
FROM dbo.Employee
WHERE DepartmentId=@DepartmentId
  AND CONCAT(FirstName,N' ',LastName) LIKE N'%'+@Search+N'%'
  AND YEAR(HireDate)=2021;
```

Wrapping indexed columns in `CONCAT` and `YEAR`, and using a leading wildcard, generally prevents efficient index seeks for those predicates. Confirm the actual behavior in the target plan and workload.

## After (when prefix matching fits the search requirement)

```sql
DECLARE @FirstNamePrefix nvarchar(60)=N'Mor', @DepartmentId int=1;
DECLARE @StartDate date='20210101', @EndDate date='20220101';
SELECT EmployeeId,FirstName,LastName,DepartmentId,HireDate
FROM dbo.Employee
WHERE DepartmentId=@DepartmentId
  AND FirstName LIKE @FirstNamePrefix + N'%'
  AND HireDate >= @StartDate AND HireDate < @EndDate;
```

An index candidate for this query shape:

```sql
CREATE INDEX IX_Employee_Department_HireDate_FirstName
ON dbo.Employee(DepartmentId,HireDate,FirstName)
INCLUDE(LastName);
```

Index order depends on selectivity, sort needs, and competing workloads; test candidates instead of adding every suggested index. For arbitrary substring matching, consider a full-text or dedicated search design rather than claiming a normal B-tree solves `%term%` efficiently.

## Measurement

Capture actual plans and compare `SET STATISTICS IO ON; SET STATISTICS TIME ON;` results for representative volume and parameter values. Inspect seek/scan choices, estimated vs actual rows, key lookups, spills, warnings, memory grant, and plan stability. Record measurements before claiming improvement; this repository reports no actual timings or percentages.
