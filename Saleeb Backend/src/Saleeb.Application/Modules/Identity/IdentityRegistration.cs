using Microsoft.Extensions.DependencyInjection;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Modules.Identity.Access;
using Saleeb.Application.Modules.Identity.Auth;
using Saleeb.Application.Modules.Identity.Contracts;
using Saleeb.Application.Modules.Identity.Permissions;

namespace Saleeb.Application.Modules.Identity;

public static class IdentityRegistration
{
    /// <summary>Registers identity helpers, permission evaluation rules and the workspace store; handlers and validators are discovered by AddMessaging.</summary>
    public static IServiceCollection AddIdentityModule(this IServiceCollection s)
    {
        s.AddScoped<IdentitySupport>();
        s.AddScoped<StudentRegistrationFactory>();
        s.AddScoped<PermissionsSupport>();
        s.AddScoped<PermissionWorkspaceStore>();
        s.AddScoped<ICustomRoleStore>(sp => sp.GetRequiredService<PermissionWorkspaceStore>());
        s.AddScoped<ICurrentScope, CurrentScopeService>();
        s.AddScoped<IStudentScope, StudentScopeService>();
        s.AddScoped<IPermissionRule, StudentPermissionRule>();
        s.AddScoped<IPermissionRule, FamilyReachRule>();
        s.AddScoped<IPermissionRule, FamilyPolicyRule>();
        s.AddScoped<IPermissionRule, ViewGateDenyRule>();
        s.AddScoped<IPermissionRule, UserDenyRule>();
        s.AddScoped<IPermissionRule, RoleDenyRule>();
        s.AddScoped<IPermissionRule, ExplicitAllowRule>();
        s.AddScoped<IPermissionRule, RoleDefaultRule>();
        s.AddScoped<IPermissionEvaluator, PermissionEvaluator>();
        s.AddScoped<IAccessService, AccessService>();
        return s;
    }
}
