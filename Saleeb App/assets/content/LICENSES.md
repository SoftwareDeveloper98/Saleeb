# Content sources & rights

| Content | Source | Status |
|---|---|---|
| Arabic Van Dyck Bible | eBible.org `arb-vd` (Syrian Mission / American Bible Society) | Public domain per eBible.org (copyright page: `arb-vd` / copr.htm). Bundled: 66 books, 31,104 verses, imported with `tool/usfm_to_json.dart`. Attribution is shown at the bottom of every chapter. |
| Agpeya | none | No authorised source confirmed. orsozoxi.net: "© All Rights Reserved", no reuse terms, Prime only. UI, schedule and data schema ready (see agpeya/README.md). |
| Reel sample videos | Flutter docs sample clips (flutter.github.io/assets-for-api-docs) | Demo only; replace with Saleeb media. |

## St-Takla.org (Bible reader)

St-Takla.org publishes the same Smith & Van Dyck (1865) text, but its pages carry no
reuse licence or terms statement and it offers no API. Therefore **nothing is scraped,
copied or bundled from St-Takla**. The app uses the public-domain eBible.org edition and
only credits St-Takla as a related reference. If St-Takla grants written permission (or an
API), add a new `BibleRepository` implementation; the UI does not need to change.
