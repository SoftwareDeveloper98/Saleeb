using Microsoft.EntityFrameworkCore;
using System.ComponentModel.DataAnnotations;

namespace Saleeb.Application.Features;


public sealed record EventDto(Guid Id, Guid FamilyId, string Title, string? Description, string? Location, string? Image, DateTime StartsAt, DateTime? EndsAt, int? Capacity, bool Published, int Registered, bool RegisteredByMe, bool Archived = false, int Attended = 0, string? TitleEn = null, string? DescriptionEn = null, string? LocationEn = null);

public sealed record EventWrite([Required, StringLength(200, MinimumLength = 2)] string Title, [StringLength(2000)] string? Description, [StringLength(300)] string? Location, [StringLength(500)] string? Image, [Required] DateTime StartsAt, DateTime? EndsAt, [Range(1, 100000)] int? Capacity, [StringLength(200)] string? TitleEn = null, [StringLength(2000)] string? DescriptionEn = null, [StringLength(300)] string? LocationEn = null);

public sealed record AttendeeDto(Guid UserId, string Name, DateTime RegisteredAt, bool Attended = false);
public sealed record EventCandidateDto(Guid UserId, string Name);
public sealed record AddRegistrationWrite([Required] Guid UserId);
public sealed record AttendedWrite(bool Attended);
public sealed record EventAnnounceWrite([Required, StringLength(1000, MinimumLength = 1)] string Message);
public sealed record EventLogDto(DateTime At, string ActorName, string Action, string Detail);


public sealed record NotificationDto(Guid Id, string Title, string Body, string Type, string? Link, bool Read, DateTime CreatedAt, string? TitleEn = null, string? BodyEn = null);

public sealed record UnreadDto(int Unread);

public sealed record DeviceTokenWrite([Required, StringLength(512, MinimumLength = 10)] string Token, [Required] string Platform);
public sealed record DeviceTokenDeleteWrite([Required, StringLength(512, MinimumLength = 10)] string Token);
