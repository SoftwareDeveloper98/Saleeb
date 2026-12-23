using System.ComponentModel.DataAnnotations;
using System.Net;
using System.Text;
using System.Text.Json;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.RateLimiting;
using Microsoft.EntityFrameworkCore;
using Saleeb.Application.Abstractions;
using Saleeb.Application.Common;
using Saleeb.Application.Features;

namespace Saleeb.Api.Features;

public sealed record PublicAccountDeletionRequest(
    [Required, RegularExpression(@"^\d{14}$", ErrorMessage = "National ID must be 14 digits.")] string NationalId,
    [Required, StringLength(200, MinimumLength = 3)] string FullName,
    [Required, StringLength(200, MinimumLength = 5)] string Contact,
    [StringLength(1000)] string? Reason = null);

/// <summary>
/// Public store-compliance pages (privacy, terms, community standards, account deletion) and the
/// unauthenticated account-deletion request intake used when a user cannot open the app.
/// </summary>
[ApiController]
[AllowAnonymous]
public sealed class PublicComplianceController : ControllerBase
{
    private readonly IAppDbContext _db;
    private readonly ILogger<PublicComplianceController> _log;

    public PublicComplianceController(IAppDbContext db, ILogger<PublicComplianceController> log)
    {
        _db = db;
        _log = log;
    }

    [HttpGet("/privacy"), Produces("text/html")]
    public IActionResult Privacy() => HtmlPage("privacy", LegalDocuments.Find(LegalDocuments.PrivacyKey)!);

    [HttpGet("/terms"), Produces("text/html")]
    public IActionResult Terms() => HtmlPage("terms", LegalDocuments.Find(LegalDocuments.TermsKey)!);

    [HttpGet("/community-standards"), Produces("text/html")]
    public IActionResult CommunityStandards() => HtmlPage("community-standards", LegalDocuments.Find(LegalDocuments.CommunityStandardsKey)!);

    [HttpGet("/account-deletion"), Produces("text/html")]
    public IActionResult AccountDeletionPage() => Content(LegalHtml.AccountDeletion(LegalDocuments.CurrentVersion), "text/html; charset=utf-8");

    [HttpGet("/legal/{key}"), Produces("text/html")]
    public IActionResult LegalPage(string key)
    {
        var doc = LegalDocuments.Find(key);
        if (doc == null) return NotFound();
        return HtmlPage(doc.Key, doc);
    }

    [HttpGet("/api/v1/legal/documents")]
    public IReadOnlyList<object> Documents() => LegalDocuments.All
        .Select(d => new { d.Key, d.TitleEn, d.TitleAr, d.Path, d.Version })
        .ToList();

    [HttpPost("/api/v1/public/account-deletion-requests")]
    [EnableRateLimiting("auth")]
    [Consumes("application/json")]
    [Produces("application/json")]
    public async Task<IActionResult> SubmitDeletionRequest([FromBody] PublicAccountDeletionRequest request, CancellationToken ct)
    {
        if (!ModelState.IsValid) return ValidationProblem(ModelState);
        await RecordAsync(request, ct);
        // Always the same response: do not reveal whether the supplied National ID matches an account.
        return Accepted(new
        {
            status = "received",
            message = "Your account deletion request has been received. Our support team will verify ownership and complete the request within 7 days.",
        });
    }

    [HttpPost("/api/v1/public/account-deletion-requests/form")]
    [EnableRateLimiting("auth")]
    [Consumes("application/x-www-form-urlencoded")]
    [Produces("text/html")]
    public async Task<IActionResult> SubmitDeletionRequestForm(
        [FromForm] string? nationalId,
        [FromForm] string? fullName,
        [FromForm] string? contact,
        [FromForm] string? reason,
        CancellationToken ct)
    {
        var nid = (nationalId ?? "").Trim();
        var name = (fullName ?? "").Trim();
        var reach = (contact ?? "").Trim();
        if (!System.Text.RegularExpressions.Regex.IsMatch(nid, @"^\d{14}$") || name.Length < 3 || reach.Length < 5)
            return Content(LegalHtml.AccountDeletion(LegalDocuments.CurrentVersion, "Please enter a valid 14-digit National ID, full name and contact method."), "text/html; charset=utf-8");
        await RecordAsync(new PublicAccountDeletionRequest(nid, name, reach, reason), ct);
        return Content(LegalHtml.AccountDeletion(LegalDocuments.CurrentVersion, "Request received. Our support team will verify ownership and complete it within 7 days."), "text/html; charset=utf-8");
    }

    private async Task RecordAsync(PublicAccountDeletionRequest request, CancellationToken ct)
    {
        var detail = JsonSerializer.Serialize(new
        {
            nationalId = request.NationalId,
            fullName = request.FullName.Trim(),
            contact = request.Contact.Trim(),
            reason = string.IsNullOrWhiteSpace(request.Reason) ? null : request.Reason.Trim(),
            source = "public-web",
        });
        _db.AuditLogs.Add(new AuditLog
        {
            Action = "account.deletion_request",
            Entity = "User",
            Detail = detail,
            At = DateTime.UtcNow,
        });
        await _db.SaveChangesAsync(ct);
        _log.LogInformation("Public account deletion request recorded.");
    }

    private ContentResult HtmlPage(string key, LegalDocumentInfo doc) => Content(
        LegalHtml.Document(key, doc.TitleEn, doc.TitleAr, doc.Version), "text/html; charset=utf-8");
}

internal static class LegalHtml
{
    private static string Shell(string titleEn, string titleAr, string version, string body) => $$"""
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{{WebUtility.HtmlEncode(titleEn)}} - Saleeb</title>
<style>
body{font-family:system-ui,-apple-system,Segoe UI,sans-serif;max-width:820px;margin:0 auto;padding:24px;line-height:1.65;color:#1f2937;background:#faf7f2}
h1,h2{color:#7b1d2b}a{color:#7b1d2b}nav a{margin-right:16px}footer{margin-top:40px;font-size:.9rem;color:#6b7280}
input,textarea,button{font:inherit;padding:10px;margin:6px 0;width:100%;box-sizing:border-box}
button{background:#7b1d2b;color:white;border:0;border-radius:8px;cursor:pointer}
.rtl{direction:rtl;text-align:right}.card{background:white;border:1px solid #eadfd0;border-radius:12px;padding:20px;margin:16px 0}
</style>
</head>
<body>
<nav><a href="/privacy">Privacy</a><a href="/terms">Terms</a><a href="/community-standards">Community Standards</a><a href="/account-deletion">Account Deletion</a></nav>
{{body}}
<footer>Version {{version}} &middot; Saleeb (Osrety) &middot; Last updated {{version}}</footer>
</body>
</html>
""";

    public static string Document(string key, string titleEn, string titleAr, string version) => key switch
    {
        LegalDocuments.PrivacyKey => Shell(titleEn, titleAr, version, $"""
<h1>{WebUtility.HtmlEncode(titleEn)}</h1>
<p class="rtl" lang="ar" dir="rtl"><strong>{WebUtility.HtmlEncode(titleAr)}</strong></p>
<div class="card">
<p>Saleeb (Osrety) is a church-family application for students, servants and church staff. This policy explains what we collect, why, and the choices you have. It is provided for transparency and must be reviewed by qualified counsel before public launch.</p>
<h2>Data we collect</h2>
<ul>
<li>Account and identity data: full name, National ID, phone, email (optional), birth date, grade/group, family and service roles, guardian and parent phone numbers.</li>
<li>Church/confessional data you provide: confession father, confession church, talents and participation details.</li>
<li>Content you create: profile photo, posts, comments, reel videos, chat messages, challenge submissions, reports and support requests.</li>
<li>Usage and device data: push notification token, attendance records, points and rewards history, and security logs (IP address, user agent, request correlation IDs).</li>
</ul>
<h2>How we use it</h2>
<p>To operate accounts and approvals, provide church activities, attendance, events, rewards, moderated social features and notifications; to protect users and investigate reports; and to meet legal obligations. We do not sell personal data or use it for third-party advertising.</p>
<h2>Sharing</h2>
<p>Data is visible to authorised church staff within your family according to their permissions. Media storage and push notifications may use service providers acting on our instructions. We disclose data only when required by law or to protect safety.</p>
<h2>Children and minors</h2>
<p>The service is intended for church members, including minors under guardian supervision. Where required, a parent or guardian may need to consent to registration and use. Contact support to review or remove a minor's data.</p>
<h2>Retention and deletion</h2>
<p>You can delete your account in the app (Settings &gt; Delete account) or through the <a href="/account-deletion">account deletion page</a>. We de-identify or delete personal data, media, posts, messages and friendships. We may retain limited records required for legal, security, financial or audit purposes. Backups are rotated within a reasonable period.</p>
<h2>Your choices</h2>
<p>You can access and correct profile fields in the app, withdraw notification permission from device settings, and contact support to request export, correction or deletion. Email: support@saleeb.app (placeholder until the support mailbox is activated).</p>
</div>
"""),

        LegalDocuments.TermsKey => Shell(titleEn, titleAr, version, $"""
<h1>{WebUtility.HtmlEncode(titleEn)}</h1>
<p class="rtl" lang="ar" dir="rtl"><strong>{WebUtility.HtmlEncode(titleAr)}</strong></p>
<div class="card">
<p>By creating an account or using Saleeb (Osrety) you agree to these Terms and to our <a href="/privacy">Privacy Policy</a> and <a href="/community-standards">Community Standards</a>.</p>
<h2>Eligibility and accounts</h2>
<p>Use accurate registration details and keep your password and device secure. Accounts may be approved, restricted or deactivated by authorised church staff for safety, misuse or administrative reasons. You must be old enough to use the service under applicable law, or have guardian authorisation.</p>
<h2>Acceptable use</h2>
<p>Do not post unlawful, abusive, harassing, hateful, sexual, exploitative or misleading content; do not impersonate others; do not upload malware or attempt to bypass security or permissions; do not spam or scrape other users. Sharing of media requires consent of the people shown.</p>
<h2>Content and ownership</h2>
<p>You keep ownership of content you submit and grant Saleeb and your church family permission to host, display and moderate it inside the service. We may remove content that violates these Terms or the Community Standards.</p>
<h2>Moderation and reports</h2>
<p>Users can report content and block other users. Moderators review reports and may warn, hide or remove content and restrict accounts. See the <a href="/community-standards">Community Standards</a> for escalation and response expectations.</p>
<h2>Termination</h2>
<p>You may stop using the service and delete your account at any time through the app or <a href="/account-deletion">this page</a>. We may suspend accounts that violate these Terms or create risk.</p>
<h2>Disclaimers</h2>
<p>The service is provided as available for church community coordination. To the extent permitted by law, liability is limited; nothing excludes liability that cannot be excluded. Governing law and formal dispute terms require review by counsel.</p>
</div>
"""),

        LegalDocuments.CommunityStandardsKey => Shell(titleEn, titleAr, version, $"""
<h1>{WebUtility.HtmlEncode(titleEn)}</h1>
<p class="rtl" lang="ar" dir="rtl"><strong>{WebUtility.HtmlEncode(titleAr)}</strong></p>
<div class="card">
<p>Saleeb is a church-family community for students and servants. Everyone must be able to participate safely, especially minors.</p>
<h2>What is welcome</h2>
<p>Encouraging, respectful and age-appropriate content that builds up the family, including approved photos, videos, challenges and events.</p>
<h2>What is not allowed</h2>
<ul>
<li>Bullying, threats, harassment, hate speech, discrimination or encouraging self-harm.</li>
<li>Sexual content, exploitation of minors, grooming, or inappropriate private contact with students.</li>
<li>Sharing another person's private data, photos or messages without permission.</li>
<li>Spam, scams, gambling, illegal activity, malware or commercial advertising.</li>
<li>Misusing reports, blocking or staff permissions.</li>
</ul>
<h2>Reporting and blocking</h2>
<p>Use the report action on any post, comment, reel, chat or profile; you can block users you do not want to interact with. Reports are visible to moderators with the relevant family permission. Private student-to-student chat restrictions remain enforced by the server.</p>
<h2>Moderation roles and response</h2>
<p>Family servants, assistant secretaries, secretaries and administrators with moderation permissions review reports. Content that threatens immediate safety is escalated to church leadership and, where required, authorities. Target response: safety reports within 24 hours, other reports within 3 business days. Contract: support@saleeb.app (placeholder mailbox until launch).</p>
<h2>Enforcement</h2>
<p>Moderators may warn the author, hide or remove content, or restrict/suspend accounts. Decisions can be appealed through support. Repeated or serious violations lead to account removal.</p>
</div>
"""),

        _ => HtmlPage(version, null),
    };

    public static string AccountDeletion(string version, string? notice = null)
    {
        var noticeHtml = string.IsNullOrEmpty(notice) ? "" : $"<p class=\"card\"><strong>{WebUtility.HtmlEncode(notice)}</strong></p>";
        return Shell("Delete your Saleeb account", "حذف حساب سليب", version, $"""
<h1>Delete your Saleeb (Osrety) account</h1>
<p class="rtl" lang="ar" dir="rtl"><strong>حذف الحساب</strong></p>
{noticeHtml}
<div class="card">
<h2>Option 1: In the app (fastest)</h2>
<p>Open Saleeb, go to <strong>Settings &gt; Delete account</strong>, confirm with your password, and your session ends immediately. Personal profile data, media, posts, comments, messages, friendships and device tokens are de-identified or deleted without undue delay.</p>
<h2>Option 2: Request deletion from this page</h2>
<p>If you cannot open the app, submit the form below. We use your National ID, full name and contact method only to verify ownership of the account and confirm completion. We respond within 7 days.</p>
<form method="post" action="/api/v1/public/account-deletion-requests/form">
<label>National ID (14 digits)<input name="nationalId" required pattern="\d{14}" maxlength="14"></label>
<label>Full name<input name="fullName" required minlength="3" maxlength="200"></label>
<label>Contact (email or phone)<input name="contact" required minlength="5" maxlength="200"></label>
<label>Reason (optional)<textarea name="reason" maxlength="1000" rows="3"></textarea></label>
<button type="submit">Submit deletion request</button>
</form>
<h2>What is deleted and what may be retained</h2>
<p>We remove or anonymise your profile (name, National ID, phone, email, birth date, confession fields, photos), posts, comments, messages, challenge submissions, friendships, blocks, memberships and push tokens, and delete uploaded media files. Limited records such as attendance history, points/shop ledger entries, moderation/audit logs and legally required records may be retained in de-identified or restricted form to meet legal and safety obligations.</p>
<p>Signing in ends when deletion completes; all refresh tokens and device tokens are revoked. If you later sign in with the same National ID, no account will exist.</p>
</div>
""");
    }

    private static string HtmlPage(string version, string? notice) =>
        Shell("Saleeb", "سليب", version, string.IsNullOrEmpty(notice) ? "" : $"<p>{WebUtility.HtmlEncode(notice)}</p>");
}
