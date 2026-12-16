# NogorSheba · Intelligent GIS & Hazard Analysis

**Phase 01 technical documentation**
The module runs on the phone from map-eligible reports. A user can switch among approximate risk zones, a smooth density layer and individual reports. The estimates help prioritize inspection. No score or absence of markers certifies a road as safe.

## 1 · Problem, objective and scope

A single road can have several reports close together. Counting raw markers makes it hard to see concentrations. Grouping can also conceal an isolated open manhole. This implementation preserves both scales. It estimates local groups without choosing their number, makes every included report accessible through a list and explains how much each of four inputs contributes to the displayed risk.

The original route planner, municipal status map, complaint and verification flows keep their existing logic. The new screen only reads data. Following a link to the original Report details screen returns the user to its normal permissions and controls. No new service, write, server query, database field, paid provider or package is required.

## 2 · Architecture and data flow

The app's existing ChangeNotifier pattern and Flutter localization system are retained. The project root is the folder containing pubspec.yaml. All new production code lives under `lib/features/gis/`.

| Component | Responsibility |
|---|---|
| `controllers/gis_controller.dart` | Check the opening session, scope the source, copy minimal fields, invalidate results, debounce, retry and dispose listeners. |
| `models/gis_analysis.dart` | Resolve duplicate IDs, apply the two filtering stages, orchestrate clustering and scoring, create ranked results. |
| `services/dbscan_service.dart` | Spatial index, meter distance, neighborhoods, expansion, member IDs, core and border counts, center and radius. |
| `services/risk_scoring_service.dart` | Immutable observation records, group statistics, scores, contributions, evidence and time handling. |
| `services/density_grid.dart` | Scale-aware compact kernels and bounded grid allocation. |
| `screens/hazard_intelligence_screen.dart` | Screen lifecycle, existing map tiles, controls, sheets and session-checked navigation. |
| `widgets/` | Geographical circles and pins, heatmap mesh, filters, ranked directory, details and localized legends. |

The citizen map and municipal heatmap each push a dedicated route. The source remains the existing HazardStore. A store notification causes a fresh, role-scoped projection. Records contain only internal report ID, coordinates, type, severity, confirmation count, witness count and lastSeen. There are no names, photos, descriptions, user identifiers or witness lists in the analytical snapshots. IDs are used for identity and navigation and are omitted from the visible GIS labels.

```text
current session + active store
 → authority and eligibility checks
 → immutable observations
 → coordinate validation and one observation per report ID
 → type and severity selection
 → DBSCAN → zones and isolated reports
 → zone statistics + individual and group risk
 → risk selection and unclustered visibility
 → summary, ranking, lists, density and markers
```

### Authorization and privacy

A citizen session must be present and match the opening identity and role. The citizen path starts with `activeHazards`. An officer session needs a non-null matching authority. It starts with `forAuthority(authority)`, which by itself also includes pending and repaired complaints. Both paths enforce `isOnMap` and exclude `isDemoReport`. This admits user-submitted reports in progress, including eligible reopened ones. Pending, repaired, dashcam-only and demo records do not enter clustering. Acceptance is a workflow status and does not independently prove the physical hazard.

A role, authority or account mismatch invalidates this controller permanently. It clears observations, results and selection, cancels pending timers, invalidates outstanding work and closes subordinate views. A new user must open a new route. Before and during navigation to existing report details, the app checks eligibility and uniqueness against the whole local store. A duplicated ID cannot accidentally open the wrong report. The existing application can restore a cached role. This module cannot attest server-side role freshness, so it only admits the public active subset within the officer's scope. Existing device-wide storage and authentication behavior were preserved.

### Data quality

Latitude and longitude must be finite within ±90° and ±180°. An empty ID cannot be safely referenced. Skipped invalid or redundant records are counted. Of repeated valid IDs, latest observation wins. Ties use coordinates, severity, type and evidence in deterministic order. Distinct IDs still count at the same coordinates. This policy applies to the local calculation only. It never merges, deletes or edits stored reports.

## 3 · DBSCAN and geographical distance

The neighborhood of p is Nε(p) = {q in the filtered sample where d(p,q) ≤ ε}. Each point counts itself once. Defaults and limits are in `GisSettings`.

| Parameter | Initial | Allowed | Practical effect |
|---|---:|---:|---|
| ε | 50 m | 10–200 m | A larger neighborhood may connect more distant observations. |
| MinPts | 3 | 2–10 | Higher values require stronger local concentration before a point expands the group. |

These are engineering assumptions suitable for a first demonstration. GPS uncertainty, block length and reporting frequency vary across cities. No universal road-safety threshold is claimed.

### Haversine calculation

For latitude φ and longitude λ in radians, use R = 6,371,008.8 m and

```text
h = sin²((φ₂ − φ₁)/2) + cos(φ₁) cos(φ₂) sin²((λ₂ − λ₁)/2)
d = 2 R asin(√clamp(h, 0, 1))
```

Clamping protects the square root and inverse sine against round-off. An inclusive tolerance of 10⁻⁷ m protects exact boundary cases. The spherical approximation is adequate for local grouping. It ignores road topology, legal routes, elevation, bridges and barriers.

### Spatial index and expansion

Each location goes into a cubic cell using Cartesian coordinates R(cos φ cos λ, cos φ sin λ, sin φ) and cell width ε plus the numerical tolerance. A straight chord is no longer than its surface arc. A qualifying neighbor must be in the same or an adjacent cell in each dimension. Query 27 bins and verify candidates with Haversine distance. This avoids longitude seam and polar special cases in the clustering calculation.

1. Visit valid points in sorted report ID order. If the neighborhood has at least MinPts entries, the seed is a **core**.
2. Queue newly claimed neighbors. Each further core extends the queue. A reachable non-core is a **border**. Only cores propagate connectivity.
3. A previously visited isolated candidate may still be claimed as border. Visited and assigned are different sets. If two groups can claim one border, the first expanding group keeps it.
4. At completion, valid unassigned samples form the **noise** list. Their individual scores and drill-down remain available. The conservation check is sum of cluster sizes plus noise count equals the valid, distinct, prefiltered sample size.

A zone's display number is deterministic for the same input and settings. It can change after a filter or source change. It is never persisted as an official identifier. The spherical mean of the member vectors gives the center. The greatest great-circle distance from that center gives the approximate bounding radius. A coincident group has essentially zero radius and a count marker. A chain can extend much farther than ε.

### Worked clustering example near Rajshahi

Choose latitude 24.37° N, longitude 88.60° E. Add offsets 0, 40, 80 and 500 metres due north by adding offset × 180/(πR) to latitude. At ε = 50 m the first three neighborhood sizes are 2, 3 and 2. Only the middle point is core at MinPts 3. The first point is initially unassigned and later becomes a border. The third is also border. The 500 m point remains selectable by itself. The zone center is about 40 m north of the origin, with a radius of about 40 m. At ε = 30 m all four are isolated.

## 4 · Transparent risk scoring

The final approved weights are centralized in `RiskScoringService`. Only ratings 1 through 5 count toward severity. Missing, zero or out-of-range ratings are counted as unrated. Unrated group members still contribute to type totals, density, timestamps and evidence. Where no valid severity exists, the result is **insufficient information**, with no numerical score or low-risk inference.

For a zone of n members, define the following unit-interval quantities.

| Symbol | Normalization | Maximum points |
|---|---|---:|
| A | Arithmetic mean of rated severities divided by 5 | 50 |
| M | Highest rated severity divided by 5 | 25 |
| D | Sum over members of min(5, number of **other** members within 50 m) divided by 5n | 20 |
| C | min(1, sum of additional confirmations / 10) | 5 |

```text
additionalᵢ = max(0, confirmationCountᵢ − 1) + max(0, witnessCountᵢ)
score = clamp(50A + 25M + 20D + 5C, 0, 100)
```

The initial submission accounts for one confirmation per report. Subtract it separately before summing. The UI distinguishes total confirmation counters including submissions, witness entries and additional evidence. They can overlap across reports. None of these counts establishes a number of independently verified individuals.

**Why these factors?** Severity accounts for 75 possible points. The mean represents the usual reported impact and the maximum preserves the worst rating as a separate term. These related inputs intentionally share severity information. The fixed 50 m neighborhood, five-neighbor cap and ten-entry evidence cap are documented assumptions, independent of the adjustable clustering parameters. Changing ε may still change membership. A fixed sample and fixed geography preserve density when only the clustering controls change. Confirmations have bounded influence. Type distribution and latest observation provide context without extra scoring weight. An old unresolved hazard is never discounted solely for age. A future lastSeen is capped at the injected calculation time and flagged. Time is displayed in the device's local zone.

**Individual score.** For severity s, A = M = s/5, D = 0 and C uses that report alone. This gives 15s + 5C. A severity-five isolated open manhole starts at 75. An unrated report has no score even with many confirmations. The UI preserves a separate red warning on every zone with a severity-five member and orders the member list by individual score. A moderate group can still contain a critical member.

### Worked risk examples

- Three mutually close reports have severities 3, 4 and 5. Confirmation counters are 1, 4 and 1, with one witness entry on the third. Additional evidence totals 0 + 3 + 1 = 4. The rated mean is 4 and peak is 5. Each point has two other neighbors. A = 0.8, M = 1, D = 6/15 = 0.4 and C = 0.4. Contributions are 40, 25, 8 and 2. The **75/100 critical** score includes a severity-five warning.
- Six coincident severity-one reports with no additional evidence yield 10 + 5 + 20 + 0 = **35/100 moderate**, despite maximal density.
- One unrated report plus one severity-four report 20 m away at MinPts 2 yields 40 + 20 + 4 + 0 = **64/100 high** with one missing rating. The unrated member retains its own insufficient-information label.

| Interval using the underlying score | Category | Cue |
|---|---|---|
| [0,25) | Low | Green arrow |
| [25,50) | Moderate | Amber bars |
| [50,75) | High | Orange warning triangle |
| [75,100] | Critical | Red alert |
| No rated severity | Insufficient information | Neutral question mark |

The user sees normalized percentages, point contributions and the leading contributor. The displayed decimals are rounded for readability. Ranking uses the underlying score, then more reports, then ascending zone number. Only high and critical zones enter the ranked list. Critical singles remain individually selectable.

## 5 · Map, heatmap and filter behavior

The original flutter_map 7.0.2 and `osmTileLayer()` configuration supply the map and attribution. The screen keeps one MapController as modes change. Fit frames visible locations, recenter returns to the default regional or authority center, and the focus action frames a single zone. The directory gives a second path to coincident pins. The map guide explains the approximate circles and risk categories.

**Density field.** Each visible report contributes one kernel irrespective of risk, type or evidence. MapCamera.latLngToScreenPoint applies the current pan, zoom and rotation. At latitude φ and zoom z, the projected radius is approximately 50 × 256 × 2ᶻ / (2πR cos φ) logical pixels. Latitude is limited to ±85° in this scale calculation. The display radius is clamped to 24–88 pixels. At grid location x and distance r to a projected point, that report contributes max(0, 1 − (r/radius)²)². Sum the kernels and cap at five, then divide by five for intensity t. At a shared center one report yields 0.2 and five yield 1.0.

Grid spacing is max(6 px, longest viewport side / 240). Points just outside the viewport still contribute if their kernel overlaps. A mesh of triangles interpolates adjacent vertex colors and alpha. Zero-density areas are transparent. The palette follows the active theme. Opacity is adjustable from 20% to 90%, initially 70%, multiplied by min(1, 3t). The layer ignores input and has a repaint boundary. Its painter compares camera, data identity, palette and opacity. This is a display-scale concentration estimate. Zoom limits and reporting bias make cross-scale comparisons of absolute population risk inappropriate.

**Selection order.** Multiple choices within a dimension form a union. Type and severity combine by intersection before DBSCAN. Empty selection means All. The optional risk filter is evaluated on the group score or unclustered report score after computation. In every mode it keeps matching zones intact, so a displayed member's individual category can differ from the selected zone category. Hide unclustered removes only that output subset. Reset filters restores all types, ratings, levels and isolated reports. Restore clustering defaults changes only ε and MinPts. Opacity is a separate display choice. No setting is written to Firebase.

## 6 · Performance and offline behavior

Sorting takes O(n log n). Binning takes O(n). With k candidate pairs, spatial searches cost O(n + k) plus ordering and presentation sorting. The fixed-radius density pass has its own index and stops after five matches per member. In dense or adversarial cells total time can reach O(n²). Spatial storage, queues, snapshots and output are O(n). Neighborhood lists are transient. No n × n matrix is stored. Rendering uses O(g + n b) work for g grid vertices and at most b visited vertices per kernel, plus O(g) mesh memory. Density paint still runs on the UI thread.

The controller compares immutable observations across notifications, avoids running clustering from build, debounces clustering sliders by 240 ms and sends batches of at least 100 records to Flutter compute on native targets. Revisions reject out-of-date responses. Superseded isolates can finish in the background. Identical filter selections are ignored. Changing a risk or visibility filter currently reruns the pipeline before projecting output. Pan, zoom, theme, mode and opacity changes do not recluster.

With the existing local cache populated, analytics, ranking, lists and filtering work without a network. A reported offline connection suppresses tiles. If a tile server is inaccessible despite connectivity, the existing provider may show missing tiles while the overlay and directory continue to work. No bulk tile cache is introduced. The source can be incomplete or stale after an offline interval. Store updates trigger fresh analysis and an open outdated detail sheet asks to be reopened.

## 7 · Verification and limitations

Flutter 3.47.1 and Dart 3.13.1 resolved the unchanged dependency lock on Linux x64. Both original and final analyzers reported no issues. The original suite had 243 passes and five failures. The integrated suite had 306 passes and the same five failures. All 63 new GIS tests passed in a separate run. Widget tests used disabled HTTP, synthetic reports and in-memory authentication. They checked route access, scope changes, offline operation, enlarged Bangla text, filter gestures, ranking and actual heatmap pixels before and after pan and rotation. A Linux-targeted Flutter debug bundle compiled. The Android build stopped at the missing Android SDK. No physical phone, production service or live tile checks were performed.

### Local performance sample

Synthetic points lie in an approximate 1 km square near Rajshahi. The fixture uses seed 7, a range of severity values, the default settings, one warm-up and five timed runs per size. The timer starts with an already constructed observation request and ends after reading the visible count. This includes validation, sorting, grouping, scoring and output assembly. It excludes store access, isolate startup, map paint and phone hardware. The test ran under the Linux x64 Flutter debug test runner with two concurrent test files. Results vary with JIT warm-up and other work on the host.

| Records | Five observed times in ms, sorted | Median ms |
|---:|---|---:|
| 100 | 13.042, 16.677, 25.596, 49.498, 55.006 | 25.596 |
| 500 | 58.487, 73.379, 87.737, 107.895, 184.723 | 87.737 |
| 1,000 | 81.318, 101.961, 103.045, 112.181, 262.153 | 103.045 |

The separate 1,000-point coincident test used Flutter compute and verified one cluster containing 1,000 cores. This is a correctness check. No device frame rate is inferred.

For a live demonstration without database writes, run the offline GIS test suite, explain the four-point northward example, compare the 75-point and 35-point cases, then show a previously populated map and switch layers. With an empty store, use the isolated tests as reproducible evidence. No production demonstration data was added.

**Limitations and future work.** Thresholds and weights require comparison against independently reviewed local outcomes. GPS errors and street topology may split or join observations incorrectly. Dense coincident markers still need the list. The current model does not estimate traffic exposure, crash probability, road direction or travel paths. Future studies could evaluate uncertainty-aware distances and calibration across reporting rates. Profile large cities, low-end devices, text scaling and field use before changing assumptions. The current work stops at Phase 01.

See TESTING_GUIDE.md for Windows commands and PHASE01_TEST_REPORT.md for evidence and remaining phone checks. Source and baseline risks are tracked in docs/phase_00_baseline.md.
