-- Run after employee-demo.sql in EmployeeDemo. Generates exactly 100,000 synthetic employees
-- and 300,000 attendance rows. No production data is used.
USE EmployeeDemo;
GO
SET NOCOUNT ON;
DECLARE @EmployeeCount int=100000;
IF EXISTS(SELECT 1 FROM dbo.Employee WHERE EmployeeId BETWEEN 1000000 AND 1099999)
 THROW 50020,'Benchmark employee IDs already exist; remove the benchmark dataset before rerunning.',1;
;WITH Digit(n) AS (SELECT n FROM (VALUES(0),(1),(2),(3),(4),(5),(6),(7),(8),(9)) d(n)),
N AS (
 SELECT TOP (@EmployeeCount) CONVERT(int,ROW_NUMBER() OVER(ORDER BY (SELECT NULL))) AS n
 FROM Digit a CROSS JOIN Digit b CROSS JOIN Digit c CROSS JOIN Digit d CROSS JOIN Digit e
)
INSERT dbo.Employee(EmployeeId,DepartmentId,FirstName,LastName,JobTitle,EmploymentStatus,HireDate,AnnualSalary)
SELECT 999999+n,
       1+(n%3),
       CONCAT(N'First',n%997),
       CONCAT(N'Family',n%7919),
       CASE n%5 WHEN 0 THEN N'Database Engineer' WHEN 1 THEN N'Software Engineer' WHEN 2 THEN N'Analyst' WHEN 3 THEN N'Operations Specialist' ELSE N'HR Specialist' END,
       CASE n%20 WHEN 0 THEN 'Leave' WHEN 1 THEN 'Inactive' ELSE 'Active' END,
       DATEADD(day,-(n%3650),CONVERT(date,'20260101')),
       CONVERT(decimal(12,2),55000+(n%95000))
FROM N;
;WITH AttendanceDay(dayOffset) AS (SELECT dayOffset FROM (VALUES(0),(1),(2)) v(dayOffset))
INSERT dbo.Attendance(EmployeeId,AttendanceDate,AttendanceStatus)
SELECT e.EmployeeId,DATEADD(day,d.dayOffset,DATEADD(day,-(e.EmployeeId%30),CONVERT(date,'20260401'))),
       CASE WHEN (e.EmployeeId+d.dayOffset)%17=0 THEN 'Absent' ELSE 'Present' END
FROM dbo.Employee e CROSS JOIN AttendanceDay d
WHERE e.EmployeeId BETWEEN 1000000 AND 1099999;
GO
CREATE INDEX IX_Employee_BenchmarkSearch
ON dbo.Employee(DepartmentId,EmploymentStatus,HireDate,FirstName)
INCLUDE(LastName,JobTitle,AnnualSalary);
GO
SELECT COUNT_BIG(*) AS SyntheticEmployeeRows FROM dbo.Employee WHERE EmployeeId BETWEEN 1000000 AND 1099999;
SELECT COUNT_BIG(*) AS SyntheticAttendanceRows FROM dbo.Attendance WHERE EmployeeId BETWEEN 1000000 AND 1099999;
GO
-- Remove only these synthetic rows when cleaning up this benchmark database.
-- DELETE dbo.Attendance WHERE EmployeeId BETWEEN 1000000 AND 1099999;
-- DELETE dbo.Employee WHERE EmployeeId BETWEEN 1000000 AND 1099999;
