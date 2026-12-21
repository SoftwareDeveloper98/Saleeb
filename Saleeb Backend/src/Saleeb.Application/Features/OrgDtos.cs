using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;


public sealed record FamilyStatsDto(int Secretaries, int Assistants, int Servants, int Students, int Classes, int Points, double? AttendanceRate);

public sealed record FamilyDto(Guid Id, string Name, string Description, string Tagline, string? Logo, bool Enabled, FamilyStatsDto? Stats, string? NameEn = null, string? DescriptionEn = null, string? TaglineEn = null);

public sealed record FamilyWrite([Required, StringLength(200, MinimumLength = 2)] string Name, [StringLength(2000)] string? Description, [StringLength(300)] string? Tagline, [StringLength(500)] string? Logo, bool Enabled = true, [StringLength(200)] string? NameEn = null, [StringLength(2000)] string? DescriptionEn = null, [StringLength(300)] string? TaglineEn = null);

public sealed record StageDto(Guid Id, Guid FamilyId, string Name, int Order, string Status = "active", string? NameEn = null);

public sealed record StageWrite([Required, StringLength(200, MinimumLength = 1)] string Name, int Order = 0, [StringLength(200)] string? NameEn = null);

public sealed record GroupDto(Guid Id, Guid FamilyId, Guid StageId, string Name, int Order, int StudentCount, string Status = "active", string? NameEn = null);

public sealed record GroupWrite([Required] Guid StageId, [Required, StringLength(200, MinimumLength = 1)] string Name, int Order = 0, [StringLength(200)] string? NameEn = null);

public sealed record MemberDto(Guid UserId, string Name, string Role, string? Avatar, bool IsLeader, Guid? ServantId = null);

public sealed record MoveMemberRequest([Required] Guid ToFamilyId);

public sealed record AssignRequest([Required] Guid UserId, [Required] string Role, bool IsLeader = false, Guid? ServantId = null);

public sealed record FamilyMemberRequest([Required] Guid UserId, [Required] string Role);

public sealed record OrgTreeGroup(Guid Id, string Name, int Students, int Servants, string? NameEn = null);

public sealed record OrgTreeStage(Guid Id, string Name, List<OrgTreeGroup> Groups, string? NameEn = null);

public sealed record OrgStatusWrite([Required] string Status);
public sealed record MoveServantRequest([Required] Guid ToGroupId, bool WithStudents = true);
public sealed record AnnounceRequest([Required] string Audience, [Required, StringLength(200, MinimumLength = 1)] string Title, [Required, StringLength(2000, MinimumLength = 1)] string Body, [StringLength(200)] string? TitleEn = null, [StringLength(2000)] string? BodyEn = null);
public sealed record AnnounceResult(int Reached);
public sealed record SecretaryWrite(Guid? UserId);
public sealed record OrgAuditDto(Guid Id, DateTime At, Guid? ActorId, string Action, Guid? FamilyId, string? TargetId, string Detail);
public sealed record PlacementDto(string Family, string Stage, string Group, string? Secretary, string? Servant, List<string> Assistants, string? FamilyEn = null, string? StageEn = null, string? GroupEn = null);
