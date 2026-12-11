-- Run after employee-demo.sql. Optional large test data can be loaded with employee-benchmark-setup.sql.
USE EmployeeDemo;
GO
CREATE OR ALTER PROCEDURE dbo.Employee_SearchAdvanced
 @DepartmentId int=NULL,
 @Status varchar(20)=NULL,
 @NamePrefix nvarchar(60)=NULL,
 @HireDateFrom date=NULL,
 @HireDateToExclusive date=NULL,
 @Page int=1,
 @PageSize int=50
AS
BEGIN
 SET NOCOUNT ON;
 IF @Page<1 OR @PageSize NOT BETWEEN 1 AND 500 THROW 50021,'Invalid paging arguments.',1;
 IF @HireDateFrom IS NOT NULL AND @HireDateToExclusive IS NOT NULL AND @HireDateFrom>=@HireDateToExclusive
   THROW 50022,'Hire date range must be half-open and increasing.',1;
 DECLARE @sql nvarchar(max)=N'
 SELECT e.EmployeeId,e.FirstName,e.LastName,e.DepartmentId,e.JobTitle,e.EmploymentStatus,e.HireDate,e.AnnualSalary,
        COUNT_BIG(*) OVER() AS TotalRows
 FROM dbo.Employee AS e
 WHERE 1=1';
 IF @DepartmentId IS NOT NULL SET @sql+=N' AND e.DepartmentId=@DepartmentId';
 IF @Status IS NOT NULL SET @sql+=N' AND e.EmploymentStatus=@Status';
 IF @NamePrefix IS NOT NULL SET @sql+=N' AND (e.FirstName LIKE @NamePrefix+N''%'' OR e.LastName LIKE @NamePrefix+N''%'')';
 IF @HireDateFrom IS NOT NULL SET @sql+=N' AND e.HireDate>=@HireDateFrom';
 IF @HireDateToExclusive IS NOT NULL SET @sql+=N' AND e.HireDate<@HireDateToExclusive';
 SET @sql+=N' ORDER BY e.LastName,e.FirstName,e.EmployeeId OFFSET @Offset ROWS FETCH NEXT @PageSize ROWS ONLY;';
 EXEC sys.sp_executesql @sql,
   N'@DepartmentId int,@Status varchar(20),@NamePrefix nvarchar(60),@HireDateFrom date,@HireDateToExclusive date,@Offset bigint,@PageSize int',
   @DepartmentId,@Status,@NamePrefix,@HireDateFrom,@HireDateToExclusive,CONVERT(bigint,@Page-1)*@PageSize,@PageSize;
END;
GO
CREATE OR ALTER PROCEDURE dbo.Report_EmployeeDetails
 @DepartmentId int=NULL,@Status varchar(20)=NULL,@HireDateFrom date=NULL,@HireDateToExclusive date=NULL
AS
BEGIN
 SET NOCOUNT ON;
 SELECT e.EmployeeId,e.FirstName,e.LastName,d.DepartmentName,e.JobTitle,e.EmploymentStatus,e.HireDate,e.AnnualSalary
 FROM dbo.Employee e JOIN dbo.Department d ON d.DepartmentId=e.DepartmentId
 WHERE (@DepartmentId IS NULL OR e.DepartmentId=@DepartmentId)
   AND (@Status IS NULL OR e.EmploymentStatus=@Status)
   AND (@HireDateFrom IS NULL OR e.HireDate>=@HireDateFrom)
   AND (@HireDateToExclusive IS NULL OR e.HireDate<@HireDateToExclusive)
 ORDER BY d.DepartmentName,e.LastName,e.FirstName,e.EmployeeId;
END;
GO
CREATE OR ALTER PROCEDURE dbo.Report_DepartmentSalary @DepartmentId int=NULL AS
BEGIN
 SET NOCOUNT ON;
 ;WITH SalaryBase AS (
   SELECT d.DepartmentId,d.DepartmentName,e.EmployeeId,e.EmploymentStatus,e.AnnualSalary
   FROM dbo.Department d LEFT JOIN dbo.Employee e ON e.DepartmentId=d.DepartmentId
   WHERE @DepartmentId IS NULL OR d.DepartmentId=@DepartmentId
 )
 SELECT DepartmentId,DepartmentName,
   COUNT_BIG(EmployeeId) AS EmployeeCount,
   SUM(CASE WHEN EmploymentStatus='Active' THEN 1 ELSE 0 END) AS ActiveEmployeeCount,
   COALESCE(SUM(CASE WHEN EmploymentStatus='Active' THEN AnnualSalary END),0) AS ActiveSalaryTotal,
   AVG(CASE WHEN EmploymentStatus='Active' THEN AnnualSalary END) AS ActiveAverageSalary
 FROM SalaryBase GROUP BY DepartmentId,DepartmentName ORDER BY DepartmentName;
END;
GO
IF OBJECT_ID(N'dbo.EmployeeImportStage',N'U') IS NULL
CREATE TABLE dbo.EmployeeImportStage(
 StageId bigint IDENTITY(1,1) NOT NULL CONSTRAINT PK_EmployeeImportStage PRIMARY KEY,
 BatchId uniqueidentifier NOT NULL,SourceRowNumber int NOT NULL,
 EmployeeIdText nvarchar(50) NULL,DepartmentName nvarchar(100) NULL,FirstName nvarchar(60) NULL,LastName nvarchar(60) NULL,
 JobTitle nvarchar(100) NULL,EmploymentStatus nvarchar(20) NULL,HireDateText nvarchar(50) NULL,AnnualSalaryText nvarchar(50) NULL,
 ParsedEmployeeId int NULL,ParsedHireDate date NULL,ParsedAnnualSalary decimal(12,2) NULL,DepartmentId int NULL,
 LoadStatus char(1) NOT NULL CONSTRAINT DF_EmployeeImportStage_Status DEFAULT('N'),RejectReason nvarchar(500) NULL,
 CONSTRAINT UQ_EmployeeImportStage_BatchRow UNIQUE(BatchId,SourceRowNumber));
GO
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.EmployeeImportStage') AND name=N'IX_EmployeeImportStage_Batch_Status_EmployeeId')
 CREATE INDEX IX_EmployeeImportStage_Batch_Status_EmployeeId ON dbo.EmployeeImportStage(BatchId,LoadStatus,ParsedEmployeeId) INCLUDE(SourceRowNumber);
GO
IF OBJECT_ID(N'dbo.EmployeeLoadAudit',N'U') IS NULL
CREATE TABLE dbo.EmployeeLoadAudit(
 BatchId uniqueidentifier NOT NULL CONSTRAINT PK_EmployeeLoadAudit PRIMARY KEY,
 SourceFile nvarchar(260) NOT NULL,StartedAtUtc datetime2(0) NOT NULL CONSTRAINT DF_EmployeeLoadAudit_Start DEFAULT SYSUTCDATETIME(),
 CompletedAtUtc datetime2(0) NULL,InsertedRows int NOT NULL DEFAULT(0),UpdatedRows int NOT NULL DEFAULT(0),RejectedRows int NOT NULL DEFAULT(0),
 LoadStatus varchar(20) NOT NULL DEFAULT('Started'),ErrorMessage nvarchar(2000) NULL);
GO
CREATE OR ALTER PROCEDURE dbo.Employee_StageAndPromote @BatchId uniqueidentifier AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 DECLARE @Inserted int=0,@Updated int=0,@Rejected int=0;
 DECLARE @BatchStatus varchar(20);
 BEGIN TRY
  BEGIN TRAN;
  SELECT @BatchStatus=LoadStatus FROM dbo.EmployeeLoadAudit WITH(UPDLOCK,HOLDLOCK) WHERE BatchId=@BatchId;
  IF @BatchStatus IS NULL THROW 50023,'Import batch audit record was not found.',1;
  IF @BatchStatus='Succeeded'
  BEGIN
   SELECT @Inserted=InsertedRows,@Updated=UpdatedRows,@Rejected=RejectedRows FROM dbo.EmployeeLoadAudit WHERE BatchId=@BatchId;
   COMMIT;
   SELECT @Inserted AS InsertedRows,@Updated AS UpdatedRows,@Rejected AS RejectedRows;
   RETURN;
  END;
  IF @BatchStatus NOT IN('Started','Failed') THROW 50024,'Import batch is not in a promotable state.',1;
  UPDATE s SET ParsedEmployeeId=TRY_CONVERT(int,NULLIF(LTRIM(RTRIM(EmployeeIdText)),N'')),
    ParsedHireDate=TRY_CONVERT(date,NULLIF(LTRIM(RTRIM(HireDateText)),N''),23),
    ParsedAnnualSalary=TRY_CONVERT(decimal(12,2),NULLIF(LTRIM(RTRIM(AnnualSalaryText)),N'')),
    DepartmentId=d.DepartmentId
  FROM dbo.EmployeeImportStage s LEFT JOIN dbo.Department d ON d.DepartmentName=LTRIM(RTRIM(s.DepartmentName))
  WHERE s.BatchId=@BatchId AND s.LoadStatus='N';
  UPDATE s SET RejectReason=CONCAT_WS(N'; ',
    CASE WHEN ParsedEmployeeId IS NULL THEN N'Invalid employee ID' END,
    CASE WHEN NULLIF(LTRIM(RTRIM(FirstName)),N'') IS NULL THEN N'First name is required' END,
    CASE WHEN NULLIF(LTRIM(RTRIM(LastName)),N'') IS NULL THEN N'Last name is required' END,
    CASE WHEN NULLIF(LTRIM(RTRIM(JobTitle)),N'') IS NULL THEN N'Job title is required' END,
    CASE WHEN DepartmentId IS NULL THEN N'Unknown department' END,
    CASE WHEN NULLIF(LTRIM(RTRIM(EmploymentStatus)),N'') IS NULL OR LTRIM(RTRIM(EmploymentStatus)) NOT IN(N'Active',N'Inactive',N'Leave') THEN N'Invalid employment status' END,
    CASE WHEN ParsedHireDate IS NULL THEN N'Invalid hire date (use YYYY-MM-DD)' END,
    CASE WHEN ParsedAnnualSalary IS NULL OR ParsedAnnualSalary<0 THEN N'Invalid salary' END)
  FROM dbo.EmployeeImportStage s WHERE BatchId=@BatchId AND LoadStatus='N';
  ;WITH DuplicateRows AS(
   SELECT StageId,ROW_NUMBER() OVER(PARTITION BY BatchId,ParsedEmployeeId ORDER BY SourceRowNumber) AS rn
   FROM dbo.EmployeeImportStage WHERE BatchId=@BatchId AND LoadStatus='N' AND RejectReason IS NULL)
  UPDATE s SET RejectReason=N'Duplicate employee ID within import batch'
  FROM dbo.EmployeeImportStage s JOIN DuplicateRows d ON d.StageId=s.StageId WHERE d.rn>1;
  UPDATE e SET DepartmentId=s.DepartmentId,FirstName=LTRIM(RTRIM(s.FirstName)),LastName=LTRIM(RTRIM(s.LastName)),
    JobTitle=LTRIM(RTRIM(s.JobTitle)),EmploymentStatus=LTRIM(RTRIM(s.EmploymentStatus)),HireDate=s.ParsedHireDate,AnnualSalary=s.ParsedAnnualSalary
  FROM dbo.Employee e JOIN dbo.EmployeeImportStage s ON s.ParsedEmployeeId=e.EmployeeId
  WHERE s.BatchId=@BatchId AND s.LoadStatus='N' AND s.RejectReason IS NULL;
  SET @Updated=@@ROWCOUNT;
  INSERT dbo.Employee(EmployeeId,DepartmentId,FirstName,LastName,JobTitle,EmploymentStatus,HireDate,AnnualSalary)
  SELECT s.ParsedEmployeeId,s.DepartmentId,LTRIM(RTRIM(s.FirstName)),LTRIM(RTRIM(s.LastName)),LTRIM(RTRIM(s.JobTitle)),LTRIM(RTRIM(s.EmploymentStatus)),s.ParsedHireDate,s.ParsedAnnualSalary
  FROM dbo.EmployeeImportStage s WHERE s.BatchId=@BatchId AND s.LoadStatus='N' AND s.RejectReason IS NULL
    AND NOT EXISTS(SELECT 1 FROM dbo.Employee e WITH(UPDLOCK,HOLDLOCK) WHERE e.EmployeeId=s.ParsedEmployeeId);
  SET @Inserted=@@ROWCOUNT;
  UPDATE dbo.EmployeeImportStage SET LoadStatus=CASE WHEN RejectReason IS NULL THEN 'P' ELSE 'R' END
  WHERE BatchId=@BatchId AND LoadStatus='N';
  SELECT @Rejected=COUNT(*) FROM dbo.EmployeeImportStage WHERE BatchId=@BatchId AND LoadStatus='R';
  UPDATE dbo.EmployeeLoadAudit SET CompletedAtUtc=SYSUTCDATETIME(),InsertedRows=@Inserted,UpdatedRows=@Updated,RejectedRows=@Rejected,LoadStatus='Succeeded'
  WHERE BatchId=@BatchId;
  COMMIT;
  SELECT @Inserted AS InsertedRows,@Updated AS UpdatedRows,@Rejected AS RejectedRows;
 END TRY
 BEGIN CATCH
  IF XACT_STATE()<>0 ROLLBACK;
  UPDATE dbo.EmployeeLoadAudit SET CompletedAtUtc=SYSUTCDATETIME(),LoadStatus='Failed',ErrorMessage=ERROR_MESSAGE() WHERE BatchId=@BatchId;
  THROW;
 END CATCH
END;
GO
-- Reproducible synthetic import batch: one insert, one duplicate, and one invalid row.
DECLARE @BatchId uniqueidentifier=NEWID();
INSERT dbo.EmployeeLoadAudit(BatchId,SourceFile) VALUES(@BatchId,N'employees-demo-import.csv');
INSERT dbo.EmployeeImportStage(BatchId,SourceRowNumber,EmployeeIdText,DepartmentName,FirstName,LastName,JobTitle,EmploymentStatus,HireDateText,AnnualSalaryText)
VALUES(@BatchId,1,N'1500001',N'Operations',N'Jamie',N'Nguyen',N'Reporting Analyst',N'Active',N'2026-01-15',N'82000'),
      (@BatchId,2,N'1500001',N'Operations',N'Jamie',N'Nguyen',N'Reporting Analyst',N'Active',N'2026-01-15',N'82000'),
      (@BatchId,3,N'bad-id',N'Unknown',N'',N'Row',N'Analyst',N'Active',N'not-a-date',N'bad-salary');
EXEC dbo.Employee_StageAndPromote @BatchId;
SELECT SourceRowNumber,LoadStatus,RejectReason FROM dbo.EmployeeImportStage WHERE BatchId=@BatchId ORDER BY SourceRowNumber;
SELECT * FROM dbo.EmployeeLoadAudit WHERE BatchId=@BatchId;
GO
-- Parameterized dynamic search; all values remain parameters, only known predicate fragments vary.
EXEC dbo.Employee_SearchAdvanced @DepartmentId=1,@Status='Active',@NamePrefix=N'Family',@Page=1,@PageSize=25;
EXEC dbo.Report_DepartmentSalary;
-- Temporary-table example for multi-step report analysis.
SELECT e.DepartmentId,e.EmployeeId,e.AnnualSalary INTO #ActiveEmployeeSalary
FROM dbo.Employee e WHERE e.EmploymentStatus='Active';
SELECT d.DepartmentName,COUNT_BIG(t.EmployeeId) EmployeeCount,SUM(t.AnnualSalary) SalaryTotal
FROM #ActiveEmployeeSalary t JOIN dbo.Department d ON d.DepartmentId=t.DepartmentId
GROUP BY d.DepartmentName ORDER BY SalaryTotal DESC;
DROP TABLE #ActiveEmployeeSalary;
GO
