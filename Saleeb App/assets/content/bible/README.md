# Bible text (Smith & Van Dyck / ترجمة فان دايك)

The app currently bundles the Arabic Van Dyck text in 66 book files in this directory. The source is eBible.org's `arb-vd` USFM package, which eBible.org identifies as public domain. See `../LICENSES.md` for attribution and the project's content policy.

Each book file has this shape:

```json
{"book":"GEN","chapters":[["verse 1", "verse 2"], ...]}
```

To regenerate the JSON from an authorised local copy of the source package, run from the project root:

```sh
dart run tool/usfm_to_json.dart <folder-with-usfm-files> "Saleeb App/assets/content/bible"
```

`bible_canon.json` contains the book order and chapter counts. The Bible reader uses the bundled text offline; if an individual book file is absent, it displays an unavailable-content state rather than inventing verses. The app includes Bible text and reading tools only—no commentary/tafsir content.
