# Design system (from the supplied references)

References: `docs/design_reference/ref_01…14.jpg` (01 logo, 02 splash, 03 register, 04 Bible/Agpeya, 05 attendance, 06 reels, 07 reward confirm, 08 profile, 09 competition map, 10 shop, 11 community, 12 "what did you miss", 13 home, 14 notifications).

| Token | Value | Use |
|---|---|---|
| purple | `#531858` | logo, deep surfaces |
| wine | `#7A1650` | buttons, headers, active nav |
| gold | `#E8B04D` / light `#FFE9B0` | pills, borders, coins |
| cream / ivory / blush | `#F5F0EA` / `#FFF8F1` / `#F9E3EA` | backgrounds |
| text | `#3B0D3A`, muted `#8A6A87` | text |

* Typeface: **Cairo** (Arabic, rounded) bundled as app assets (no runtime `google_fonts` fetch), styles in `AppText`.
* Shapes: 22 px rounded cards, pill buttons/chips, soft wine shadows, gold hairline borders.
* Components (`lib/core/widgets`): `SaleebPage/SaleebHeader` (curved wine bar + logo + gold pill), `SaleebCard`, `PrimaryButton` (tactile press), `SecondaryButton`, `GoldPill`, `SectionTitle`, `StafroChip/StafroCoin`, `AnimatedCounter`, `PillTabs`, `SaleebTextField/SelectField`, `UserAvatar`, `SaleebBottomNav`, `SkeletonBox/List`, `EmptyState/ErrorState`, `AnimatedResultIcon`, `CelebrationLayer` (confetti, only for real successes).
* RTL: forced app-wide through `Directionality`; digits shown Arabic-Indic via `ar()`.

## Assets
`assets/images/saleeb/` holds the logo and illustrations **cropped from the reference screenshots** (JPEG-quality, ~1000 px). They are placeholders for the original artwork: drop the original files in with the same names (see `AppAssets`) and nothing else changes. The logo is never redrawn, only cropped and background-keyed for the launcher icon.
