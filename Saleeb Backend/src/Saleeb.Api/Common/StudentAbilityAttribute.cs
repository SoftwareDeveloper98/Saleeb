using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.Filters;
using Saleeb.Application.Abstractions;

namespace Saleeb.Api.Common;

/// <summary>
/// Marks a student action that the Admin can switch off in Permissions management
/// (an own-account ability, <c>self.*</c>). Staff callers are not affected; a student whose
/// ability is off gets 403 <c>forbidden</c>.
/// </summary>
[AttributeUsage(AttributeTargets.Method, AllowMultiple = true)]
public sealed class StudentAbilityAttribute : TypeFilterAttribute
{
    public StudentAbilityAttribute(string key) : base(typeof(StudentAbilityFilter)) => Arguments = new object[] { key };

    private sealed class StudentAbilityFilter : IAsyncActionFilter
    {
        private readonly string _key;
        private readonly IAccessService _access;
        public StudentAbilityFilter(string key, IAccessService access) { _key = key; _access = access; }

        public async Task OnActionExecutionAsync(ActionExecutingContext context, ActionExecutionDelegate next)
        {
            await _access.RequireStudentAbilityAsync(_key, context.HttpContext.RequestAborted);
            await next();
        }
    }
}
