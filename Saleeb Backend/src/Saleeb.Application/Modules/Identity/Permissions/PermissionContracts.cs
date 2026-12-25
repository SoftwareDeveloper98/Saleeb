using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Identity.Contracts;

namespace Saleeb.Application.Modules.Identity.Permissions;

public sealed record GetPermissionCatalogQuery : IQuery<List<PermissionDto>>;
public sealed record GetMyPermissionsQuery(Guid? FamilyId) : IQuery<List<string>>;
public sealed record GetUserGrantsQuery(Guid UserId) : IQuery<List<GrantDto>>;
public sealed record SetUserGrantsCommand(Guid UserId, SetGrantsRequest Request) : ICommand<List<GrantDto>>;
public sealed record GetPermissionWorkspaceQuery : IQuery<WorkspaceGrants>;
public sealed record SavePermissionWorkspaceCommand(WorkspaceGrants Workspace) : ICommand<WorkspaceGrants>;
public sealed record ResetPermissionWorkspaceCommand : ICommand<WorkspaceGrants>;
public sealed record GetCustomRolesQuery : IQuery<CustomRoleSet>;
public sealed record SaveCustomRolesCommand(CustomRoleSet Roles) : ICommand<CustomRoleSet>;
public sealed record AssignCustomRoleCommand(Guid UserId, AssignCustomRoleRequest Request) : ICommand<CustomRoleSet>;
