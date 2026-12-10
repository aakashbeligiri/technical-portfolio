using Microsoft.AspNetCore.Mvc;

// Example contract; pair with a parameterized repository and register the service in DI.
public sealed record EmployeeDto(int EmployeeId, string FirstName, string LastName,
    string Department, string JobTitle, string EmploymentStatus, DateOnly HireDate);
public interface IEmployeeRepository
{
    Task<EmployeeDto?> FindAsync(int id, CancellationToken cancellationToken);
}
public static class EmployeeEndpoints
{
    public static IEndpointRouteBuilder MapEmployeeEndpoints(this IEndpointRouteBuilder app)
    {
        var group = app.MapGroup("/api/employees").WithTags("Employees");
        group.MapGet("/{id:int}", async (int id, IEmployeeRepository repository, CancellationToken ct) =>
        {
            var employee = await repository.FindAsync(id, ct);
            return employee is null ? Results.NotFound() : Results.Ok(employee);
        }).Produces<EmployeeDto>().Produces(StatusCodes.Status404NotFound);
        return app;
    }
}
// Register repository via builder.Services.AddScoped<IEmployeeRepository, SqlEmployeeRepository>();
// Use async SqlCommand parameters, cancellation, validated inputs, structured logging,
// and centralized exception handling. Never concatenate user input into SQL.

