# Bible text (Van Dyck / ترجمة فاندايك)

This folder is intentionally EMPTY of scripture. The app never ships invented
or hand-typed verses. To add the text:

1. Download the public-domain USFM package from eBible.org:
   https://eBible.org/Scriptures/arb-vd_usfm.zip
   (eBible.org lists the Arabic Van Dyck, id `arb-vd`, as public domain.)
2. Unzip it, then from the project root run:
   `dart run tool/usfm_to_json.dart <folder-with-usfm-files> assets/content/bible`
3. Rebuild. Each book becomes `assets/content/bible/<CODE>.json`
   (`{"book":"GEN","chapters":[["verse 1", "verse 2"], ...]}`).

Until then the reader shows an "import the text" state and keeps bookmarks
and reading progress working.
