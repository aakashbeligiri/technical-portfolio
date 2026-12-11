using System.ComponentModel.DataAnnotations;
using Xunit;

public sealed class EmployeeInputValidationTests
{
    [Fact]
    public void Valid_employee_input_passes_data_annotation_validation()
    {
        var input = new EmployeeInput(5001, "Jamie", "Nguyen", 2, "Reporting Analyst", "Active", new DateTime(2026, 1, 15), 82000m);
        var errors = Validate(input);
        Assert.Empty(errors);
    }

    [Fact]
    public void Invalid_status_department_and_salary_are_rejected()
    {
        var input = new EmployeeInput(5001, "Jamie", "Nguyen", 0, "Reporting Analyst", "OnCall", new DateTime(2026, 1, 15), -1m);
        var errors = Validate(input);
        Assert.Contains(errors, e => e.MemberNames.Contains(nameof(EmployeeInput.DepartmentId)));
        Assert.Contains(errors, e => e.MemberNames.Contains(nameof(EmployeeInput.EmploymentStatus)));
        Assert.Contains(errors, e => e.MemberNames.Contains(nameof(EmployeeInput.AnnualSalary)));
    }

    private static List<ValidationResult> Validate(EmployeeInput input)
    {
        var errors = new List<ValidationResult>();
        Validator.TryValidateObject(input, new ValidationContext(input), errors, validateAllProperties: true);
        return errors;
    }
}
