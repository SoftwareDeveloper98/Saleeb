# Scripture module (Bible & Agpeya)

Merged from **Saleeb Backend 2** into the Saleeb monolith. The module keeps Backend 2's route shapes and response contracts (including its non-standard status codes such as `201` on read endpoints and `POST` for the bookmark list), while adapting identifiers to the merged API's GUIDs and putting the use cases in `Saleeb.Application` behind thin controllers.

| Layer | Files |
|---|---|
| Domain | `src/Saleeb.Domain/Scripture.cs` — `BibleBook`, `BibleChapter`, `BibleVerse`, `ReadingMark` |
| Application | `src/Saleeb.Application/Features/Scripture/` — `ScriptureOptions.cs`, `ScriptureDtos.cs`, `BibleService.cs`, `AgpeyaService.cs` |
| Api | `src/Saleeb.Api/Features/BibleController.cs`, `AgpeyaController.cs` |
| Infrastructure | `AppDbContext.cs` (DbSets + model configuration), `DependencyInjection.cs` (options binding) |
| Tests | `tests/Saleeb.IntegrationTests/ScriptureTests.cs`, `tests/Saleeb.UnitTests/ScriptureUnitTests.cs` |

## Authentication & authorization

* Every Bible and Agpeya endpoint requires a signed-in account (`[Authorize]`). No extra permission key is added to the catalogue for Scripture.
* Reading endpoints (`home`, `bookmarks`, `is-bookmarked`, `toggle-bookmark`, `mark-read`) take the user id in the URL (Backend 2's contract) but **only accept the caller's own id**; any other id returns `403`.
* `POST /api/v1/bible/import/chapters` is allowed for the account configured in `Scripture:ImporterUserId`; when that setting is empty, administrators may import (everyone else gets `403`).

## No bundled text

No Bible translation and no Agpeya prayer text is shipped in the repository. Until data/configuration is supplied:

* catalog endpoints return empty lists / `404` for missing chapters,
* `home` and `bookmarks` return empty lists,
* all Agpeya hours report `hasText: false` and `POST /api/v1/agpeya/prayer/{hourId}` returns `404`.

Bible chapters are loaded through the import endpoint; book display metadata and Agpeya prayers come from configuration (see below).

## Bible endpoints (`/api/v1/bible`)

| Method & path | Description | Success | Errors |
|---|---|---|---|
| `GET /home/{userId:guid}` | Books of the current edition with chapter counts, the book codes (`available`), completed chapters per book (`readChapters`, key casing preserved e.g. `"JHN"`) and `lastRead` (the most recently marked chapter as `{bookCode, chapter: 1, verse: 1}`). | `200` `BibleHomeDto` | `401`, `403` (not self) |
| `POST /chapter` | One chapter of the current edition. Body `{ "bookCode": "JHN", "chapter": 1 }`. Returns `{ book, chapter, verses: string[] }` where `verses[0]` is verse 1. | `201` `BibleChapterResponse` | `400`, `401`, `403` (not self), `404` (no edition/chapter) |
| `GET /search?query=&page=` | Substring search over verse text in the current edition, 50 hits per page. `query` ≤ 150 chars, `page` 1..100000. | `200` `BibleSearchHit[]` (`{ref, text}`) | `400`, `401` |
| `POST /bookmarks/{userId:guid}` | The caller's bookmarked verses in the current edition, newest first: `{ref, text, createdAt}`. Kept as `POST` to match Backend 2. | `201` `BibleBookmarkDto[]` | `401`, `403` (not self) |
| `GET /is-bookmarked/{userId:guid}?bookCode=&chapter=&verse=` | Whether the verse is bookmarked. | `200` `true`/`false` | `400`, `401`, `403`, `404` (unknown verse) |
| `PUT /toggle-bookmark/{userId:guid}` | Toggles a verse bookmark. Body `{ "ref": { "bookCode": "JHN", "chapter": 1, "verse": 1 } }`. | `204` | `400`, `401`, `403`, `404` (unknown verse), `409` (concurrent change) |
| `PUT /mark-read/{userId:guid}` | Marks a chapter as read (idempotent upsert of the completion mark). Body `{ "bookCode": "JHN", "chapter": 1 }`. | `204` | `400`, `401`, `403`, `404` (unknown chapter), `409` (concurrent change) |
| `GET /{edition}/books` | Books of an explicit edition, in import order: `{ code, name }`. | `200` `BibleBookDto[]` | `401` |
| `GET /{edition}/books/{book}/chapters` | Chapter numbers of a book in an edition (book code case-insensitive). | `200` `int[]` | `401` |
| `GET /{edition}/books/{book}/chapters/{number:int}` | One chapter of an explicit edition: `{ number, verses: [{ number, text }] }`. | `200` `BibleChapterDto` | `401`, `404` |
| `POST /import/chapters` | Imports one chapter. Body `BibleChapterInput` (see below). | `204` | `400` (validation), `401`, `403`, `409` (`chapter_exists`) |

### Import rules (`BibleChapterInput`)

```json
{
  "edition": "SVD",
  "bookCode": "JHN",
  "bookName": "John",
  "number": 1,
  "verses": [ { "number": 1, "text": "…" } ]
}
```

* Limits: `edition` ≤ 64, `bookCode` ≤ 16 (stored upper-cased), `bookName` ≤ 120, `number` 1..200, 1..200 verses, unique positive verse numbers, `text` ≤ 4000 characters.
* A new book is created on first import. Re-using an existing `(edition, bookCode)` with a different `bookName` is a `400`. Re-importing an existing chapter returns `409` (`chapter_exists`).
* Importing a chapter and its verses is a single `SaveChanges` round-trip.

## Agpeya endpoints (`/api/v1/agpeya`)

The seven canonical hours are fixed metadata:

| Id | Order | Name (ar) | Name (en) | Suggested time |
|---|---|---|---|---|
| `prime` | 1 | باكر | Prime | 06:00 |
| `terce` | 2 | الساعة الثالثة | Terce | 09:00 |
| `sext` | 3 | الساعة السادسة | Sext | 12:00 |
| `none` | 4 | الساعة التاسعة | None | 15:00 |
| `vespers` | 5 | الغروب | Vespers | 17:00 |
| `compline` | 6 | النوم | Compline | 18:00 |
| `midnight` | 7 | نصف الليل | Midnight | 00:00 |

| Method & path | Description | Success | Errors |
|---|---|---|---|
| `POST /hours` | The seven hours with `hasText` telling the client which prayers are available. Kept as `POST` with `201` to match Backend 2. | `201` `AgpeyaHourDto[]` | `401` |
| `POST /prayer/{hourId}` | One hour's prayer: `{ hour, source, sections: [{ title, paragraphs: string[] }] }`. | `201` `AgpeyaPrayerDto` | `401`, `404` (unknown hour or no valid text configured) |

An hour is treated as configured only when `Source` is non-empty and there is at least one section with a non-empty `Title` and at least one non-blank paragraph; otherwise `hasText` is `false` and the prayer endpoint returns `404`.

## Configuration

Both sections bind from `appsettings*.json` or environment variables (`__` as separator). `appsettings.json` ships empty defaults.

| Key | Meaning |
|---|---|
| `Scripture:DefaultEdition` | Edition used by the "current edition" endpoints. When empty, the earliest imported edition is used; when no book exists, read endpoints return empty results. |
| `Scripture:ImporterUserId` | Optional GUID of the only account allowed to import chapters. When empty, administrators may import. |
| `Scripture:Books:{CODE}` | Optional display metadata for a book code: `NameAr`, `NameEn`, `Order`, `IsOldTestament`. Missing fields fall back to the imported book name and import order. |
| `Agpeya:Hours:{hourId}` | Prayer text for an hour: `{ "Source": "…", "Sections": [ { "Title": "…", "Paragraphs": [ "…" ] } ] }`. |

Example (environment variables):

```bash
Scripture__DefaultEdition=SVD
Scripture__Books__JHN__NameAr="إنجيل يوحنا"
Scripture__Books__JHN__NameEn="John"
Scripture__Books__JHN__Order=43
Scripture__Books__JHN__IsOldTestament=false
Agpeya__Hours__prime__Source="Agpeya"
Agpeya__Hours__prime__Sections__0__Title="Introduction"
Agpeya__Hours__prime__Sections__0__Paragraphs__0="…"
```

JSON equivalent:

```json
{
  "Scripture": {
    "DefaultEdition": "SVD",
    "ImporterUserId": "",
    "Books": { "JHN": { "NameAr": "إنجيل يوحنا", "NameEn": "John", "Order": 43, "IsOldTestament": false } }
  },
  "Agpeya": {
    "Hours": {
      "prime": { "Source": "Agpeya", "Sections": [ { "Title": "Introduction", "Paragraphs": [ "…" ] } ] }
    }
  }
}
```

## Data model

* `BibleBooks` — `Edition`, `Code`, `Name`; filtered unique index on `(Edition, Code)`.
* `BibleChapters` — `BookId` (FK → `BibleBooks`, `RESTRICT`), `Number`; filtered unique index on `(BookId, Number)`.
* `BibleVerses` — `ChapterId` (FK → `BibleChapters`, `RESTRICT`), `Number`, `Text`; filtered unique index on `(ChapterId, Number)`.
* `ReadingMarks` — `UserId` (FK → `Users`, `RESTRICT`), `ChapterId` (FK → `BibleChapters`, `RESTRICT`), `Verse` (`0` = chapter completion mark, `> 0` = verse bookmark), `MarkedAt`; filtered unique index on `(UserId, ChapterId, Verse)`.

All four tables use the monolith's `BaseEntity` conventions: GUID v7 `Id`, audit columns, soft delete (`IsDeleted`) with global query filters, and filtered unique indexes scoped to `[IsDeleted] = 0`. Migration: `20261217230051_ScriptureAndChurchManagement`.
