namespace Saleeb.Application.Abstractions;

/// <summary>Who is calling: resolved from the validated JWT by the API layer, so the application layer has no HTTP dependency.</summary>
public interface ICurrentUser
{
    Guid UserId { get; }
    string Role { get; }
    /// <summary>True when the current request carries a validated user; false for anonymous calls and background jobs.</summary>
    bool IsAuthenticated { get; }
}
