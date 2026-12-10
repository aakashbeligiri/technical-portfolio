-- Dataset procedure for a sample SSRS attendance summary.
CREATE OR ALTER PROCEDURE dbo.Report_AttendanceSummary
 @StartDate date,
 @EndDate date,
 @DepartmentId int = NULL
AS
BEGIN
 SET NOCOUNT ON;
 IF @StartDate IS NULL OR @EndDate IS NULL OR @EndDate < @StartDate
   THROW 50010, 'A valid date range is required.', 1;
 SELECT e.EmployeeId,e.FirstName,e.LastName,d.DepartmentName,
   SUM(CASE WHEN a.AttendanceStatus='Present' THEN 1 ELSE 0 END) AS PresentDays,
   SUM(CASE WHEN a.AttendanceStatus='Absent' THEN 1 ELSE 0 END) AS AbsentDays,
   COUNT(a.AttendanceId) AS RecordedDays
 FROM dbo.Employee AS e JOIN dbo.Department AS d ON d.DepartmentId=e.DepartmentId
 LEFT JOIN dbo.Attendance AS a ON a.EmployeeId=e.EmployeeId
   AND a.AttendanceDate >= @StartDate AND a.AttendanceDate < DATEADD(day,1,@EndDate)
 WHERE @DepartmentId IS NULL OR e.DepartmentId=@DepartmentId
 GROUP BY e.EmployeeId,e.FirstName,e.LastName,d.DepartmentName
 ORDER BY d.DepartmentName,e.LastName,e.FirstName;
END;
GO
