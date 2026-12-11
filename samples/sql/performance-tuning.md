# SQL Server query tuning walkthrough

I tune SQL by comparing the actual execution plan, row estimates, logical reads, and CPU and elapsed time with representative parameters and data volumes. This synthetic employee search illustrates a common query-shape issue; it is not a measured production incident. The sample data is too small to produce meaningful performance results.

## Original query shape

```sql
DECLARE @Search nvarchar(100)=N'Morgan', @DepartmentId int=1;
SELECT EmployeeId,FirstName,LastName,DepartmentId,HireDate
FROM dbo.Employee
WHERE DepartmentId=@DepartmentId
  AND CONCAT(FirstName,N' ',LastName) LIKE N'%'+@Search+N'%'
  AND YEAR(HireDate)=2021;
```

Applying `CONCAT` and `YEAR` to columns, along with a leading wildcard, can prevent efficient index seeks on those predicates. Confirm the impact in the target execution plan and workload.

## Revised query for prefix search

```sql
DECLARE @FirstNamePrefix nvarchar(60)=N'Mor', @DepartmentId int=1;
DECLARE @StartDate date='20210101', @EndDate date='20220101';
SELECT EmployeeId,FirstName,LastName,DepartmentId,HireDate
FROM dbo.Employee
WHERE DepartmentId=@DepartmentId
  AND FirstName LIKE @FirstNamePrefix + N'%'
  AND HireDate >= @StartDate AND HireDate < @EndDate;
```

One covering index candidate for this access pattern is. It includes every selected column so the query can avoid key lookups when the optimizer finds the index selective and the sort cost acceptable:

```sql
CREATE INDEX IX_Employee_Department_HireDate_FirstName
ON dbo.Employee(DepartmentId,HireDate,FirstName)
INCLUDE(LastName,EmployeeId);
```

The reproducible 100,000-row setup creates a covering candidate for the benchmark query. Compare it with the actual plan and reads before deciding whether to keep it. Choose index order based on selectivity, sorting, and competing workloads. Test candidates rather than adding every suggested index. For arbitrary substring search, consider full-text search or another search design; a regular B-tree does not make `%term%` efficient.

## Measure and validate

Run `SET STATISTICS IO ON; SET STATISTICS TIME ON;` with representative data and parameters. Compare actual plans, logical reads, CPU and elapsed time, estimated and actual rows, lookups, spills, warnings, memory grants, and plan stability. This project contains no measured timings or claimed improvement percentages.
