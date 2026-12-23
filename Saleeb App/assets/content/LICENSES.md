# Content sources and rights

This file records bundled content, demo media and app imagery, and the
release-gate action required for each item. Items marked **OPEN** must be
licensed, replaced with original Saleeb material, or removed before public
store submission.

| Content | Source / provenance | Status | Release action |
|---|---|---|---|
| Arabic Van Dyck Bible | eBible.org `arb-vd` (Smith & Van Dyck 1865, public domain per eBible.org copyright page). Converted with `tool/usfm_to_json.dart`. | Cleared; attribution shown at the bottom of every chapter. | Keep attribution and monitor eBible.org terms. |
| Cairo font (`assets/fonts/Cairo[slnt,wght].ttf`) | Google Fonts repository `ofl/cairo` (variable font, Copyright 2009 The Cairo Project Authors). License text bundled at `assets/fonts/OFL.txt` (SIL Open Font License 1.1). | Cleared; OFL 1.1 permits bundling and redistribution with the app. | Keep `assets/fonts/OFL.txt` with the font; do not rename reserved font names on modified versions. |
| Egyptian league football club catalogue | `Saleeb Backend/src/Saleeb.Infrastructure/Seed/Data/FOOTBALL_TEAMS_SOURCE.md` and `Saleeb Backend/src/Saleeb.Api/Assets/FootballClubs/ATTRIBUTION.md`; imported team names/crests as documented there. | Documented per source file; verify crest/trademark usage for public listing. | Retain attribution; review crest usage with counsel or replace with generic badges. |
| Agpeya prayer texts (`assets/content/agpeya/*.json`) | Copied verbatim from `https://agpeya.org/<hour>/` (Arabic and English side by side). `assets/content/agpeya/README.md` records that the project owner states he has the site's permission; no written licence or permission record is checked into the repository. | **OPEN - unverified permission.** No independent licence confirmation in repo. | Obtain and archive written permission/licence from agpeya.org before public launch, or replace with licensed/public-domain text. Keep the existing attribution/source note until resolved. |
| Sample reel videos (demo seed posts) | Flutter documentation sample clips from `flutter.github.io/assets-for-api-docs` (demo seed data only). | **OPEN - demo only.** Third-party sample videos are not licensed for production distribution. | Replace demo seed/post media with Saleeb-owned uploaded videos (original or licensed) before public launch; keep demo clips only in local/dev seeds. |
| Product and marketing imagery (`assets/images/saleeb/prod_airpods.jpg`, `prod_headphones.jpg`, `prod_powerbank.jpg`, `prod_watch.jpg`) | Bundled demo imagery; no source/licence record is checked in. Product names/shapes may reference third-party brands/trademarks. | **OPEN - provenance undocumented.** | Replace with original Saleeb photography/illustration or archive written licences and trademark clearance; review store screenshots for brand/logo issues. |
| Other Saleeb imagery (`hero_home.jpg`, `hero_community.jpg`, `hero_signup.jpg`, `bible_banner.jpg`, `card_first_hour.jpg`, `card_trip.jpg`, `card_weekly_lesson.jpg`, `qr_scan_bg.jpg`, `reel_thumb.jpg`, `thumb_lesson.jpg`, `thumb_worship.jpg`, avatars `avatar_*.jpg`, `saleeb_icon.png`) | Bundled app artwork/demo imagery; no third-party source/licence record is checked in. | **OPEN - provenance undocumented; likely project-commissioned/AI/demo.** | Confirm ownership/AI-generation provenance or replace with commissioned original artwork; record authorship/licence in this file before submission. |
| Seed avatars/profiles/demo names, phones, National IDs | Synthetic seed/test data in `Saleeb Backend/src/Saleeb.Infrastructure/Seed/Data/*.json`; no real personal data intended. | Synthetic demo data only. | Never enable demo seeding on public production; audit seed data for accidental real personal information before sharing. |

## St-Takla.org (Bible reader)

St-Takla.org publishes the same Smith & Van Dyck (1865) text, but its pages carry no
reuse licence or terms statement and it offers no API. Therefore **nothing is scraped,
copied or bundled from St-Takla**. The app uses the public-domain eBible.org edition and
only credits St-Takla as a related reference. If St-Takla grants written permission (or an
API), add a new `BibleRepository` implementation; the UI does not need to change.

## Release gate

Before submitting to Google Play or the App Store:

1. Archive written permission/licence evidence for Agpeya or replace the bundled text.
2. Replace demo reel videos with Saleeb-owned media.
3. Replace or document licences/trademark clearance for product imagery and every other
   bundled image; keep the evidence with the release record.
4. Confirm the stored privacy/terms/community-standards text and contact
   (`support@saleeb.app`) with legal counsel and update this file if any item changes.
