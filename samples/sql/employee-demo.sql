/* Synthetic Employee Management and Reporting demo; SQL Server 2019+ */
IF DB_ID(N'EmployeeDemo') IS NULL CREATE DATABASE EmployeeDemo;
GO
USE EmployeeDemo;
GO
IF OBJECT_ID(N'dbo.Attendance',N'U') IS NOT NULL DROP TABLE dbo.Attendance;
IF OBJECT_ID(N'dbo.Employee',N'U') IS NOT NULL DROP TABLE dbo.Employee;
IF OBJECT_ID(N'dbo.Department',N'U') IS NOT NULL DROP TABLE dbo.Department;
CREATE TABLE dbo.Department(DepartmentId int NOT NULL CONSTRAINT PK_Department PRIMARY KEY, DepartmentName nvarchar(100) NOT NULL UNIQUE);
CREATE TABLE dbo.Employee(EmployeeId int NOT NULL CONSTRAINT PK_Employee PRIMARY KEY, DepartmentId int NOT NULL, FirstName nvarchar(60) NOT NULL, LastName nvarchar(60) NOT NULL, JobTitle nvarchar(100) NOT NULL, EmploymentStatus varchar(20) NOT NULL, HireDate date NOT NULL, AnnualSalary decimal(12,2) NOT NULL, CONSTRAINT FK_Employee_Department FOREIGN KEY(DepartmentId) REFERENCES dbo.Department(DepartmentId), CONSTRAINT CK_Employee_Salary CHECK(AnnualSalary>=0), CONSTRAINT CK_Employee_EmploymentStatus CHECK(EmploymentStatus IN('Active','Inactive','Leave')));
CREATE TABLE dbo.Attendance(AttendanceId bigint IDENTITY PRIMARY KEY, EmployeeId int NOT NULL, AttendanceDate date NOT NULL, AttendanceStatus varchar(12) NOT NULL, CONSTRAINT FK_Attendance_Employee FOREIGN KEY(EmployeeId) REFERENCES dbo.Employee(EmployeeId), CONSTRAINT UQ_Attendance UNIQUE(EmployeeId,AttendanceDate), CONSTRAINT CK_Attendance_Status CHECK(AttendanceStatus IN('Present','Absent')));
INSERT dbo.Department VALUES(1,N'Platform Engineering'),(2,N'Operations'),(3,N'People Services');
INSERT dbo.Employee VALUES(101,1,N'Morgan',N'Lee',N'Software Engineer','Active','20210412',108000),(102,2,N'Riley',N'Chen',N'Operations Analyst','Active','20220803',79000),(103,1,N'Jordan',N'Patel',N'Database Engineer','Active','20190121',121000),(104,3,N'Casey',N'Rivera',N'HR Specialist','Leave','20230619',72000),(105,2,N'Taylor',N'Brooks',N'Reporting Analyst','Active','20201102',86000),(106,3,N'Avery',N'Kim',N'HR Analyst','Active','20240214',75000);
INSERT dbo.Attendance(EmployeeId,AttendanceDate,AttendanceStatus) VALUES(101,'20260401','Present'),(101,'20260402','Present'),(101,'20260403','Absent'),(102,'20260401','Present'),(102,'20260402','Present'),(103,'20260401','Present');
GO
CREATE OR ALTER PROCEDURE dbo.Employee_Search @DepartmentId int=NULL,@Status varchar(20)=NULL,@Page int=1,@PageSize int=25 AS
BEGIN
 SET NOCOUNT ON;
 IF @Page<1 OR @PageSize NOT BETWEEN 1 AND 200 THROW 50001,'Invalid paging arguments.',1;
 SELECT e.EmployeeId,e.FirstName,e.LastName,d.DepartmentName,e.JobTitle,e.EmploymentStatus,e.HireDate,e.AnnualSalary
 FROM dbo.Employee e INNER JOIN dbo.Department d ON d.DepartmentId=e.DepartmentId
 WHERE (@DepartmentId IS NULL OR e.DepartmentId=@DepartmentId) AND (@Status IS NULL OR e.EmploymentStatus=@Status)
 ORDER BY e.LastName,e.FirstName,e.EmployeeId OFFSET (@Page-1)*@PageSize ROWS FETCH NEXT @PageSize ROWS ONLY;
END;
GO
CREATE OR ALTER VIEW dbo.vw_DepartmentSalary AS
 SELECT d.DepartmentId,d.DepartmentName,COUNT_BIG(e.EmployeeId) EmployeeCount,COALESCE(SUM(e.AnnualSalary),0) AnnualSalaryTotal,AVG(e.AnnualSalary) AverageSalary
 FROM dbo.Department d LEFT JOIN dbo.Employee e ON e.DepartmentId=d.DepartmentId GROUP BY d.DepartmentId,d.DepartmentName;
GO
-- Attendance report dataset: date range and department are explicit parameters.
DECLARE @StartDate date='20260401',@EndDate date='20260430',@DepartmentId int=NULL;
SELECT e.EmployeeId,e.FirstName,e.LastName,d.DepartmentName,
 SUM(CASE WHEN a.AttendanceStatus='Present' THEN 1 ELSE 0 END) PresentDays,
 SUM(CASE WHEN a.AttendanceStatus='Absent' THEN 1 ELSE 0 END) AbsentDays,
 COUNT(a.AttendanceId) RecordedDays
FROM dbo.Employee e JOIN dbo.Department d ON d.DepartmentId=e.DepartmentId
LEFT JOIN dbo.Attendance a ON a.EmployeeId=e.EmployeeId AND a.AttendanceDate>=@StartDate AND a.AttendanceDate<DATEADD(day,1,@EndDate)
WHERE @DepartmentId IS NULL OR e.DepartmentId=@DepartmentId
GROUP BY e.EmployeeId,e.FirstName,e.LastName,d.DepartmentName ORDER BY d.DepartmentName,e.LastName,e.FirstName;
GO
-- CTE and window functions: salary ranking within department.
WITH Ranked AS(SELECT EmployeeId,DepartmentId,FirstName,LastName,AnnualSalary,
 ROW_NUMBER() OVER(PARTITION BY DepartmentId ORDER BY AnnualSalary DESC,EmployeeId) AS RowNum,
 RANK() OVER(PARTITION BY DepartmentId ORDER BY AnnualSalary DESC) AS SalaryRank,
 SUM(AnnualSalary) OVER(PARTITION BY DepartmentId) AS DeptTotal
 FROM dbo.Employee)
SELECT * FROM Ranked ORDER BY DepartmentId,SalaryRank,EmployeeId;
GO
-- Duplicate check pattern in an incoming staging table.
-- SELECT EmployeeId,COUNT(*) DuplicateCount FROM dbo.EmployeeStage GROUP BY EmployeeId HAVING COUNT(*)>1;
-- SARGable date predicate: keep the indexed column unwrapped.
DECLARE @MonthStart date='20260401',@NextMonth date='20260501';
SELECT EmployeeId,AttendanceDate,AttendanceStatus FROM dbo.Attendance WHERE AttendanceDate>=@MonthStart AND AttendanceDate<@NextMonth;
GO
CREATE INDEX IX_Employee_Department_Status ON dbo.Employee(DepartmentId,EmploymentStatus) INCLUDE(LastName,FirstName,JobTitle,HireDate,AnnualSalary);
CREATE INDEX IX_Attendance_Date_Employee ON dbo.Attendance(AttendanceDate,EmployeeId) INCLUDE(AttendanceStatus);
GO
-- Tuning exercise: compare predicates, estimates, logical reads, and elapsed/CPU time.
SET STATISTICS IO ON; SET STATISTICS TIME ON;
DECLARE @Department int=1,@Status varchar(20)='Active';
-- Avoid non-SARGable examples such as WHERE YEAR(HireDate)=2024 or
-- WHERE CONCAT(FirstName,' ',LastName) LIKE @Search. Prefer bounded ranges
-- and separate prefix-searchable predicates; inspect plans before adding indexes.
SELECT EmployeeId,FirstName,LastName,HireDate FROM dbo.Employee
WHERE DepartmentId=@Department AND EmploymentStatus=@Status
ORDER BY LastName,FirstName;
SET STATISTICS IO OFF; SET STATISTICS TIME OFF;
GO
-- Transaction and exception pattern for a controlled write.
BEGIN TRY
 BEGIN TRAN;
 UPDATE dbo.Employee SET AnnualSalary=AnnualSalary WHERE EmployeeId=101;
 IF @@ROWCOUNT<>1 THROW 50002,'Expected one employee row.',1;
 COMMIT;
END TRY
BEGIN CATCH
 IF XACT_STATE()<>0 ROLLBACK;
 THROW;
END CATCH;
GO
