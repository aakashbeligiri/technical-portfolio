using System.ComponentModel.DataAnnotations;
using Microsoft.Data.SqlClient;
using System.Data;

var builder = WebApplication.CreateBuilder(args);
builder.Services.AddProblemDetails();
builder.Services.AddScoped<IEmployeeRepository, SqlEmployeeRepository>();
var app = builder.Build();
app.UseExceptionHandler();
app.MapEmployeeEndpoints();
app.Run();

public sealed record EmployeeDto(
    int EmployeeId,
    string FirstName,
    string LastName,
    int DepartmentId,
    string JobTitle,
    string EmploymentStatus,
    DateTime HireDate,
    decimal AnnualSalary);

public sealed record EmployeeInput(
    [property: Range(1, int.MaxValue)] int EmployeeId,
    [property: Required, StringLength(60, MinimumLength=1)] string FirstName,
    [property: Required, StringLength(60, MinimumLength=1)] string LastName,
    [property: Range(1, int.MaxValue)] int DepartmentId,
    [property: Required, StringLength(100, MinimumLength=1)] string JobTitle,
    [property: Required, RegularExpression("^(Active|Inactive|Leave)$")] string EmploymentStatus,
    DateTime HireDate,
    [property: Range(typeof(decimal), "0", "9999999999")] decimal AnnualSalary);

public interface IEmployeeRepository
{
    Task<EmployeeDto?> FindAsync(int id, CancellationToken ct);
    Task<IReadOnlyList<EmployeeDto>> SearchAsync(int? departmentId, string? status, int page, int pageSize, CancellationToken ct);
    Task<int> CreateAsync(EmployeeInput input, CancellationToken ct);
    Task<bool> UpdateAsync(int id, EmployeeInput input, CancellationToken ct);
    Task<bool> DeleteAsync(int id, CancellationToken ct);
}

public sealed class SqlEmployeeRepository(IConfiguration configuration) : IEmployeeRepository
{
    private string ConnectionString => configuration.GetConnectionString("EmployeeDemo")
        ?? throw new InvalidOperationException("Set ConnectionStrings__EmployeeDemo in the environment.");

    public async Task<EmployeeDto?> FindAsync(int id, CancellationToken ct)
    {
        const string sql = "SELECT EmployeeId,FirstName,LastName,DepartmentId,JobTitle,EmploymentStatus,HireDate,AnnualSalary FROM dbo.Employee WHERE EmployeeId=@id;";
        await using var connection = new SqlConnection(ConnectionString);
        await connection.OpenAsync(ct);
        await using var command = new SqlCommand(sql, connection);
        command.Parameters.Add("@id", SqlDbType.Int).Value = id;
        await using var reader = await command.ExecuteReaderAsync(CommandBehavior.SingleRow, ct);
        return await reader.ReadAsync(ct) ? Map(reader) : null;
    }

    public async Task<IReadOnlyList<EmployeeDto>> SearchAsync(int? departmentId, string? status, int page, int pageSize, CancellationToken ct)
    {
        await using var connection = new SqlConnection(ConnectionString);
        await connection.OpenAsync(ct);
        await using var command = new SqlCommand("dbo.Employee_SearchAdvanced", connection) { CommandType = CommandType.StoredProcedure };
        command.Parameters.Add("@DepartmentId", SqlDbType.Int).Value = (object?)departmentId ?? DBNull.Value;
        command.Parameters.Add("@Status", SqlDbType.VarChar, 20).Value = (object?)status ?? DBNull.Value;
        command.Parameters.Add("@NamePrefix", SqlDbType.NVarChar, 60).Value = DBNull.Value;
        command.Parameters.Add("@HireDateFrom", SqlDbType.Date).Value = DBNull.Value;
        command.Parameters.Add("@HireDateToExclusive", SqlDbType.Date).Value = DBNull.Value;
        command.Parameters.Add("@Page", SqlDbType.Int).Value = page;
        command.Parameters.Add("@PageSize", SqlDbType.Int).Value = pageSize;
        var results = new List<EmployeeDto>();
        await using var reader = await command.ExecuteReaderAsync(ct);
        while (await reader.ReadAsync(ct)) results.Add(Map(reader));
        return results;
    }

    public async Task<int> CreateAsync(EmployeeInput input, CancellationToken ct)
    {
        const string sql = "INSERT dbo.Employee(EmployeeId,DepartmentId,FirstName,LastName,JobTitle,EmploymentStatus,HireDate,AnnualSalary) OUTPUT inserted.EmployeeId VALUES(@employeeId,@departmentId,@firstName,@lastName,@jobTitle,@status,@hireDate,@salary);";
        await using var connection = new SqlConnection(ConnectionString);
        await connection.OpenAsync(ct);
        await using var command = new SqlCommand(sql, connection);
        AddInput(command, input);
        return (int)(await command.ExecuteScalarAsync(ct) ?? throw new InvalidOperationException("Insert returned no employee ID."));
    }

    public async Task<bool> UpdateAsync(int id, EmployeeInput input, CancellationToken ct)
    {
        const string sql = "UPDATE dbo.Employee SET DepartmentId=@departmentId,FirstName=@firstName,LastName=@lastName,JobTitle=@jobTitle,EmploymentStatus=@status,HireDate=@hireDate,AnnualSalary=@salary WHERE EmployeeId=@id;";
        await using var connection = new SqlConnection(ConnectionString);
        await connection.OpenAsync(ct);
        await using var command = new SqlCommand(sql, connection);
        AddInput(command, input);
        command.Parameters.Add("@id", SqlDbType.Int).Value = id;
        return await command.ExecuteNonQueryAsync(ct) == 1;
    }

    public async Task<bool> DeleteAsync(int id, CancellationToken ct)
    {
        await using var connection = new SqlConnection(ConnectionString);
        await connection.OpenAsync(ct);
        await using var command = new SqlCommand("DELETE dbo.Employee WHERE EmployeeId=@id;", connection);
        command.Parameters.Add("@id", SqlDbType.Int).Value = id;
        return await command.ExecuteNonQueryAsync(ct) == 1;
    }

    private static void AddInput(SqlCommand command, EmployeeInput input)
    {
        command.Parameters.Add("@employeeId", SqlDbType.Int).Value = input.EmployeeId;
        command.Parameters.Add("@departmentId", SqlDbType.Int).Value = input.DepartmentId;
        command.Parameters.Add("@firstName", SqlDbType.NVarChar, 60).Value = input.FirstName.Trim();
        command.Parameters.Add("@lastName", SqlDbType.NVarChar, 60).Value = input.LastName.Trim();
        command.Parameters.Add("@jobTitle", SqlDbType.NVarChar, 100).Value = input.JobTitle.Trim();
        command.Parameters.Add("@status", SqlDbType.VarChar, 20).Value = input.EmploymentStatus;
        command.Parameters.Add("@hireDate", SqlDbType.Date).Value = input.HireDate.Date;
        var salary = command.Parameters.Add("@salary", SqlDbType.Decimal);
        salary.Precision = 12;
        salary.Scale = 2;
        salary.Value = input.AnnualSalary;
    }

    private static EmployeeDto Map(SqlDataReader reader) => new(
        reader.GetInt32(0), reader.GetString(1), reader.GetString(2), reader.GetInt32(3),
        reader.GetString(4), reader.GetString(5), reader.GetDateTime(6), reader.GetDecimal(7));
}

public static class EmployeeEndpoints
{
    public static IEndpointRouteBuilder MapEmployeeEndpoints(this IEndpointRouteBuilder app)
    {
        var group = app.MapGroup("/api/employees").WithTags("Employees");
        group.MapGet("/{id:int}", async (int id, IEmployeeRepository repository, ILoggerFactory logs, CancellationToken ct) =>
        {
            if (id < 1) return Results.ValidationProblem(new Dictionary<string, string[]> { ["id"] = ["ID must be positive."] });
            var employee = await repository.FindAsync(id, ct);
            return employee is null ? Results.NotFound() : Results.Ok(employee);
        }).Produces<EmployeeDto>().Produces(StatusCodes.Status404NotFound);
        group.MapGet("/", async (int? departmentId, string? status, int? page, int? pageSize, IEmployeeRepository repository, CancellationToken ct) =>
        {
            var currentPage = page ?? 1; var size = pageSize ?? 50;
            if (currentPage < 1 || size is < 1 or > 200) return Results.ValidationProblem(new Dictionary<string, string[]> { ["paging"] = ["Page must be positive and pageSize must be between 1 and 200."] });
            var rows = await repository.SearchAsync(departmentId, status, currentPage, size, ct);
            return Results.Ok(rows);
        });
        group.MapPost("/", async (EmployeeInput input, IEmployeeRepository repository, ILogger<Program> log, CancellationToken ct) =>
        {
            var errors = Validate(input);
            if (errors.Count > 0) return Results.ValidationProblem(errors);
            var id = await repository.CreateAsync(input, ct);
            log.LogInformation("Created employee {EmployeeId}", id);
            return Results.Created($"/api/employees/{id}", new { employeeId = id });
        });
        group.MapPut("/{id:int}", async (int id, EmployeeInput input, IEmployeeRepository repository, CancellationToken ct) =>
        {
            var errors = Validate(input);
            if (id < 1) errors["id"] = ["ID must be positive."];
            if (errors.Count > 0) return Results.ValidationProblem(errors);
            return await repository.UpdateAsync(id, input, ct) ? Results.NoContent() : Results.NotFound();
        });
        group.MapDelete("/{id:int}", async (int id, IEmployeeRepository repository, CancellationToken ct) =>
        {
            if (id < 1) return Results.ValidationProblem(new Dictionary<string, string[]> { ["id"] = ["ID must be positive."] });
            return await repository.DeleteAsync(id, ct) ? Results.NoContent() : Results.NotFound();
        });
        return app;
    }

    private static Dictionary<string, string[]> Validate(EmployeeInput input)
    {
        var results = new List<ValidationResult>();
        Validator.TryValidateObject(input, new ValidationContext(input), results, validateAllProperties: true);
        var errors = results.Where(r => r.MemberNames.Any()).GroupBy(r => r.MemberNames.First())
            .ToDictionary(g => g.Key, g => g.Select(r => r.ErrorMessage ?? "Invalid value.").ToArray());
        if (string.IsNullOrWhiteSpace(input.FirstName)) errors[nameof(input.FirstName)] = ["First name is required."];
        if (string.IsNullOrWhiteSpace(input.LastName)) errors[nameof(input.LastName)] = ["Last name is required."];
        if (string.IsNullOrWhiteSpace(input.JobTitle)) errors[nameof(input.JobTitle)] = ["Job title is required."];
        if (input.HireDate == default) errors[nameof(input.HireDate)] = ["Hire date is required."];
        return errors;
    }
}
