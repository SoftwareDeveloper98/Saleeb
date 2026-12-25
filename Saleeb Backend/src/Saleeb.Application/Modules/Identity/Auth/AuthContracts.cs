using Saleeb.Application.Common;
using Saleeb.Application.Common.Messaging;
using Saleeb.Application.Modules.Identity.Contracts;

namespace Saleeb.Application.Modules.Identity.Auth;

public sealed record LoginCommand(LoginRequest Request) : ICommand<AuthResponse>;
public sealed record RefreshTokenCommand(RefreshRequest Request) : ICommand<AuthResponse>;
public sealed record LogoutCommand(RefreshRequest Request) : ICommand<ApiResult>;
public sealed record RegisterStudentCommand(RegisterRequest Request) : ICommand<ApiResult>;
public sealed record GetGradesQuery : IQuery<List<IdName>>;
public sealed record GetGroupsForGradeQuery(Guid GradeId) : IQuery<List<GroupOption>>;
public sealed record GetFootballTeamsQuery(string Category, string? Search) : IQuery<List<FootballTeamOption>>;
public sealed record GetMeQuery : IQuery<AppUserDto>;
public sealed record GetMyQrQuery : IQuery<UserQrDto>;
public sealed record ChangePasswordCommand(ChangePasswordRequest Request) : ICommand<AuthResponse>;
public sealed record RequestPasswordResetCommand(RecoveryRequestDto Request) : ICommand<RecoveryCodeDto>;
public sealed record ConfirmPasswordResetCommand(RecoveryConfirmRequest Request) : ICommand<ApiResult>;
