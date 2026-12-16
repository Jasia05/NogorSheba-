# NogorSheba · Phase 00 and 01 change log

The package extends the existing 1.0.0+1 source snapshot with a local read-only GIS route. Version, branding and identifiers remain as supplied. There are 26 added files, eight modified originals and no deletions. No direct, development or transitive package version changed.

## Modified originals

| Project-relative path | Reason |
|---|---|
| `lib/screens/hazard_map_screen.dart` | Open Hazard Intelligence from the citizen route map. Adds one import and one action. |
| `lib/screens/municipal/municipal_dashboard_screen.dart` | Open the authority-scoped route on the original Heatmap tab. Adds one import and one positioned action. |
| `lib/l10n/app_en.arb` | Add 77 English GIS messages and typed placeholders. |
| `lib/l10n/app_bn.arb` | Add matching Bangla translations. |
| `lib/l10n/app_localizations.dart` | Regenerate the typed localization interface. |
| `lib/l10n/app_localizations_en.dart` | Regenerate the English implementation. |
| `lib/l10n/app_localizations_bn.dart` | Regenerate the Bangla implementation. |
| `lib/l10n/latin_digits.dart` | Regenerate the project’s alternate digit wrapper. |

## Added files

| Project-relative path | Purpose |
|---|---|
| `lib/features/gis/controllers/gis_controller.dart` | Scope snapshots, invalidate on account changes, debounce and reject stale calculations. |
| `lib/features/gis/models/gis_analysis.dart` | Immutable results, prefilters, risk selection, membership accounting and ranking. |
| `lib/features/gis/screens/hazard_intelligence_screen.dart` | Map controls, modes, offline states and guarded detail navigation. |
| `lib/features/gis/services/dbscan_service.dart` | Meter-based DBSCAN, spatial index, membership and spherical extent. |
| `lib/features/gis/services/density_grid.dart` | Bounded viewport grid and additive radial kernel. |
| `lib/features/gis/services/risk_scoring_service.dart` | Individual and zone risk, evidence, factor breakdown and statistics. |
| `lib/features/gis/widgets/gis_details.dart` | Directory, ranked zones, statistics, individual details and focus controls. |
| `lib/features/gis/widgets/hazard_filter_sheet.dart` | Type, rating and risk selection, hide singles, clustering controls and opacity. |
| `lib/features/gis/widgets/hazard_heatmap_layer.dart` | Camera projection, interpolated density rendering and legend. |
| `lib/features/gis/widgets/hazard_layers.dart` | Meter-based circles, count badges, selected outlines and critical pins. |
| `lib/features/gis/widgets/risk_legend.dart` | Localized risk labels, theme cues, explanations and counts. |
| `test/features/gis/fixtures.dart` | Isolated session and report builders used only by tests. |
| `test/features/gis/dbscan_test.dart` | Neighborhood, boundary, connectivity, accounting and identity checks. |
| `test/features/gis/risk_scoring_test.dart` | Four-factor scores, category boundaries, evidence, type and time checks. |
| `test/features/gis/density_and_filters_test.dart` | Density grid, filtering order, ranking, timing samples and dense isolate. |
| `test/features/gis/gis_controller_test.dart` | Scope, session invalidation, store updates, stale results, reset and retry. |
| `test/features/gis/gis_screen_test.dart` | Role navigation, sheets, filters, modes, rendered pixels, localization and narrow layout. |
| `docs/phase_00_baseline.md` | Original architecture, dependencies, failures and pre-existing concerns. |
| `docs/phase_01_gis_analysis.md` | Algorithm, worked examples, test evidence, complexity and limitations. |
| `docs/phase_01_viva.md` | 37 oral defense questions and answers. |
| `CHANGELOG.md` | Full file inventory, integration and rollback. |
| `TESTING_GUIDE.md` | Windows PowerShell and physical Android verification steps. |
| `PHASE01_CHECKLIST.md` | Task-level implementation and verification status. |
| `PHASE01_TEST_REPORT.md` | Baseline and final evidence including outstanding checks. |
| `PHASE01_FILE_INTEGRITY_REPORT.md` | SHA-256 accounting of every original file. |
| `PHASE01_CHANGE_MANIFEST.json` | Machine-readable review paths, change types, purposes and hashes. |

## Integration and preservation

The citizen Map action and officer Heatmap action push the same screen. Back navigation returns to the original flows. Screens retain their existing route planning and status handling. Both actions use the new localized title. All legacy messages and assets are retained. Generation used Flutter gen-l10n followed by tools/gen_latin_digits.py. No alternate translation catalog was introduced.

Camera, AI inference and all three TFLite files, authentication and role logic, source models and store, reporting, duplicate detection, privacy, sync, routes, Ride mode, platform projects, Firebase files and security rules are unchanged. No tests were modified. The original five failing Flutter cases remain documented. The physical Android workflow, real basemap availability and phone performance still require verification. Scores are heuristics, circles are approximate and cached reports may be stale.

## Rollback

Use the untouched original ZIP or your separate original folder. For a clean patch-only trial, check and apply the reverse patch as shown in TESTING_GUIDE.md. For a manual overlay, compare your own newer work first. Restore only the eight paths above from the original and remove only manifest entries marked added after preserving your changes. No data migration is needed.
