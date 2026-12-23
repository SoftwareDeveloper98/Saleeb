# Agpeya (الأجبية) texts

Bundled: `prime, terce, sext, none, vespers, compline, midnight, veil` (.json), taken
verbatim from https://agpeya.org/<hour>/ (the site publishes English and Arabic side
by side; the Arabic text is `paragraphs` and the site's English text is `paragraphsEn`, with the English section title in `titleEn`).
The project owner states he has the site's permission (not independently verified).
Only markup was removed; whitespace is normalised; Coptic transliteration lines
are not copied.

Limits of the source:
* **Licence status:** `assets/content/LICENSES.md` marks this text as OPEN - the project owner states he has the site's permission, but no written permission or licence record is stored in the repository. Obtain and archive written permission or replace the text before public release.
* Midnight (`midnight.json`): the site gives only English for the opening prayer,
  Psalm 133, Psalm 118 (I-XIX), the three midnight Gospels, the litanies and the
  watch rubrics. They are kept in English (`"lang": "en"`, shown left-to-right),
  never translated or invented.
* The upstream "Other Prayers" collection (confession, communion, meals...) is English only and is not bundled. The app currently provides a localized topic index for repentance, confession, communion, meals, and guidance, using user-supplied summaries; it does not contain or present those summaries as prayer text. Add actual Arabic/English wording only when supplied from an authorized source, and record its provenance before bundling it.
* Midnight sections carry `"service": 1|2|3` (the three watches); sections without it
  are shown in every service.

To add authorised text, create one file per hour using the ids in
`assets/mock/agpeya/agpeya_hours.json` (prime, terce, sext, none, vespers,
compline, midnight, veil):

```json
{
  "hour": "prime",
  "source": "Name of the publisher / licence",
  "sections": [
    { "title": "Section title", "titleEn": "Optional English title", "paragraphs": ["Arabic paragraph 1"], "paragraphsEn": ["English paragraph 1"] },
    { "title": "Only in service 2 (midnight prayer)", "paragraphs": ["..."], "service": 2 }
  ]
}
```

The UI picks the files up automatically; no code change is required.

Text is shown exactly as written in the file (no rewriting). Order of `sections` = order of the prayer.
