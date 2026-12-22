# Registration football team catalog

`football_teams.json` is the initial server-side seed for the two required registration choices. It contains 28 Egyptian club entries and 2,774 international club entries parsed from the CC0 OpenFootball clubs dataset, plus 211 current FIFA member national teams from the national-team-grid `members.json` snapshot. Team names and coverage can change upstream; review updates before creating a new catalog-data migration. No crests/logos are bundled.

Sources:
- OpenFootball clubs (CC0 1.0): https://github.com/openfootball/clubs — the Egypt list and country-specific lists under the repository.
- Current FIFA members snapshot: https://github.com/dgoodenough/national-team-grid/blob/main/docs/data/members.json — generated 2026-12-21. The repository README describes this as current FIFA member nations.

This initial catalog is persisted by migration `20261221130000_RegistrationFootballTeams`; subsequent edits should be delivered through reviewed backend migrations, not Flutter assets.
