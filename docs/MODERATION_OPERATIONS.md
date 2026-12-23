# Moderation Operations and Community Safety Runbook

**Owner:** Church family administration / platform operations  
**Support and appeals contact:** `support@saleeb.app`  
**Published standards:** `GET /community-standards`, `GET /terms`, `GET /privacy` (bilingual HTML), plus `GET /api/v1/legal/documents` for version metadata.

## 1. Published policy and user controls

Saleeb (Osrety) publishes bilingual Community Standards that explain allowed and
disallowed content, reporting, blocking, enforcement and appeals. The same text is
available in-app from Settings > Legal and on the registration consent step.

Every authenticated family member can:

- Report a post, comment, profile, media item or chat message
  (`POST /api/v1/families/{familyId}/community/.../report` or the unified
  `POST /reports` endpoint). Duplicate open reports by the same reporter are
  rejected with `409 duplicate_report`; self-reports of posts/comments/profiles/media
  are rejected.
- Block or unblock another user (`PUT`/`DELETE /api/v1/social/block/{userId}`).
  Blocking hides the blocked user's content and prevents new private chats/messages
  in both directions.
- Appeal any enforcement decision by emailing `support@saleeb.app` with the
  account National ID, content reference and a short explanation. Appeals are
  acknowledged within 2 business days and decided within 5 business days.

## 2. Roles and permissions

Moderation endpoints are family-scoped and require the caller to be an active
member with the relevant permission:

| Capability | Permission | Typical roles |
|---|---|---|
| View report queue and report details | `community.manage_comments` | family servant, assistant secretary, secretary, admin (or custom role grant) |
| Dismiss, resolve, hide or delete reported content | `community.manage_comments` plus `reports.remove_content` for hide/delete | assigned servants and above with the grant |
| Warn the content owner (sends localized in-app/push notice) | `reports.warn_user` | assigned servants and above with the grant |
| Add internal report notes | `reports.add_notes` | moderators and family leadership |
| View moderation audit history | `reports.view_history` | secretary/admin and delegated auditors |
| Publish/hide profile and avatar approvals | existing approval permissions | secretary/admin per hierarchy |

Students do not have moderation permissions. They can only report content and
block users. Family isolation is enforced server-side: reports, target content,
notes and moderator actions are scoped to the family in the route.

## 3. Report queue coverage

- **Target types:** `post`, `comment`, `profile`, `media`, `chat_message`
  (chat reports include private chats, where any conversation participant may
  report a message, including their own message, so a trained moderator can
  review it).
- **Queue states:** `open` (needs review), `dismissed` (no violation), `resolved`
  (action taken). The queue is ordered newest first and paginated.
- **Review actions:** `dismiss`, `resolve`, `hide` (post hidden from feeds) or
  `delete` (post/comment/chat message soft-deleted; media URL cleared for media
  reports). A report can also warn the owner and record notes. A profile cannot
  be deleted through a report; warn the member and escalate to leadership.
- **Audit trail:** every action writes a `ContentAudit` row (`removed`, `warned`,
  `noted`, `dismissed`, `approved`) with actor, target and timestamp. The
  moderation log endpoint returns the latest 500 entries for the family.

## 4. Response targets (SLA) and escalation

| Category | Examples | First review target | Resolution target |
|---|---|---|---|
| Immediate safety | Threats of violence, self-harm, child exploitation or grooming, doxxing, compromised account | Within 4 hours of report (24/7 on-call rota) | Immediate containment (hide/delete/restrict) and escalation to church leadership and, where required, civil authorities |
| Harassment / hate / sexual content | Bullying, discriminatory or sexual content, repeated unwanted contact | Within 24 hours | Within 3 business days |
| Other reports | Spam, off-topic content, minor policy breaches | Within 3 business days | Within 7 business days |
| Appeals | Request to review an enforcement action | Acknowledge within 2 business days | Decision within 5 business days |

Escalation path: duty moderator -> family secretary -> platform administrator ->
designated child-safety lead. Any immediate-risk report must be escalated even
if the content was already deleted. Preserve evidence (report ID, audit rows,
content excerpts) before taking destructive action. Do not contact the reporter's
or reported member's family/guardian about safety reports without leadership
approval, except where required by law or to protect a minor.

## 5. Appeals and enforcement

1. The warned/restricted member emails `support@saleeb.app` or contacts church
   leadership.
2. Support logs the appeal with the original report ID and decision.
3. A moderator who did not make the original decision reviews the audit trail,
   notes and content excerpt within 5 business days.
4. Outcomes: uphold, reverse (restore hidden content where possible or remove
   restriction), or escalate. The decision and reason are recorded in the audit
   trail/support log and communicated to the member.
5. Repeated or serious violations may lead to suspension or account removal.
   Account deletion remains available in-app and on the public web deletion page.

## 6. Reviewer and QA verification

The following backend integration tests exercise the moderation path in CI:

- `Saleeb.IntegrationTests.ModerationTests.Reports_on_comments_and_profiles_warn_notes_history_and_removal`
- `Saleeb.IntegrationTests.ModerationTests.Blocking_hides_a_user_and_comment_likes_and_reaction_counts_work`
- `Saleeb.IntegrationTests.ChatTests.Chat_messages_can_be_reported_and_duplicate_reports_are_rejected`
- `Saleeb.IntegrationTests.ChatTests.Blocking_a_chat_contact_prevents_new_private_chats_and_messages`

Manual store-review walkthrough (student and staff roles) is documented in
`Saleeb App/docs/STORE_REVIEW_GUIDE.md`. Because no separate appeals inbox is
stored in the database yet, appeals are operated through the monitored
`support@saleeb.app` mailbox and recorded with the report audit; this must be
staffed before public launch.

## 7. Operational checklist before public launch

- [ ] `support@saleeb.app` mailbox/alias monitored by at least two trained staff; forwarding and retention configured.
- [ ] Duty roster covers 24/7 immediate-safety escalation and business-day queue review.
- [ ] Moderators trained on the published Community Standards, evidence preservation, minors/safeguarding and appeal independence.
- [ ] Weekly report-queue metrics reviewed (open age, resolution time, dismiss rate, repeat reporters/offenders).
- [ ] Localized warning notices and Terms/Privacy/Community Standards reviewed by legal counsel.
- [ ] Emergency contact list for church leadership and authorities kept outside the repository.
