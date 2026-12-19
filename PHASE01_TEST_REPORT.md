# Phase 01 verification report

## Outcome

The isolated GIS suite passed 63 of 63 tests. The project-wide suite still fails five baseline cases. The analyzer reported no issues before and after implementation. A Flutter code and asset bundle built successfully. The Android SDK was unavailable, so no APK or Android installation is being claimed.

The environment used Linux x64, Flutter 3.47.1 stable at framework revision 6655482ec0, Dart 3.13.1 and Git 2.56.1. The toolchain was installed separately from the delivered project. All testing used disposable copies and an unchanged lockfile. Flutter version checks and telemetry were disabled. Package resolution used the locked public packages, with offline reuse after the first download. The project test configuration disables map networking and rejects HTTP. No live Firebase resources, production fixture uploads, GitHub connection or remote repository operations were used.

| Check | Original | Final |
|---|---|---|
| Enforced Flutter dependency resolution | Passed | Passed offline from the cache |
| pubspec.yaml and pubspec.lock | Recorded | Unchanged |
| Flutter analysis | No issues | No issues |
| Full Flutter suite | 243 passed, 5 failed | 306 passed, 5 failed |
| Independent GIS suite | Absent | 63 passed, 0 failed |
| Localization | 695 original keys per language | 772 per language, original values preserved, generated wrapper checked |
| Debug Flutter bundle for linux-x64 | Omitted | Exit 0, kernel and assets produced |
| Android debug APK | Omitted | Exit 1, Android SDK missing |
| Android phone, production services and actual tiles | Omitted | Awaiting separate verification |

### Commands used

The first resolution used the online package registry. Later runs added the offline option. The full suite returned a failure status on both versions. The focused run returned success. The debug bundle is a compiler and asset check only. It does not validate native plugin linking or produce an installable Android app.

```text
flutter --no-version-check --version
dart --version
flutter --no-version-check pub get --enforce-lockfile
flutter --no-version-check pub get --enforce-lockfile --offline
flutter --no-version-check gen-l10n
python3 tools/gen_latin_digits.py
flutter --no-version-check analyze --no-pub
flutter --no-version-check test --no-pub --reporter expanded --concurrency=3
flutter --no-version-check test --no-pub --reporter expanded --concurrency=2 test/features/gis
flutter --no-version-check build apk --debug --no-pub
flutter --no-version-check build bundle --debug --no-pub --target-platform=linux-x64
```

### Five existing failures reproduced

| Original test | Original and final finding |
|---|---|
| design_system_test.dart · light_en | 47,972 differing pixels, 3.88% |
| design_system_test.dart · light_bn | 52,920 differing pixels, 4.28% |
| design_system_test.dart · dark_en | 47,634 differing pixels, 3.85% |
| design_system_test.dart · dark_bn | 52,527 differing pixels, 4.25% |
| evaluation_test.dart · SUS form · line 258 | Expected one widget containing the score 50.0 and found zero |

All 16 image files produced for the four gallery failures matched between the baseline and final runs, including actual screenshots and difference images. The reason for the original discrepancies remains unresolved. No reference images or existing assertions were changed. The existing tflite_flutter 0.12.1 package is flagged as discontinued by Pub. The lock was retained as required.

## New coverage

| Test file under test/features/gis | Passed | What was exercised |
|---|---:|---|
| dbscan_test.dart | 19 | Empty and isolated input, exact threshold, separate groups, inclusive epsilon, core, border, noise reassignment, chains, invalid values, identical points, duplicate IDs, shuffle invariance, uniqueness, full accounting, seam and poles |
| risk_scoring_test.dart | 21 | Formula, limits, normalized terms, monotonic severity and evidence, saturation, display-only type and time, unknown, unrated, future and mixed observations, explanation consistency |
| gis_controller_test.dart | 8 | Citizen and municipal scope, hidden records, repeated IDs, immutable data, account changes, stale requests, debounce, store updates, disposal and error recovery |
| density_and_filters_test.dart | 6 | Kernel profile, edges and saturation, zoom, latitude, filter order, ordering, seeded workloads and a coincident 1,000-report isolate |
| gis_screen_test.dart | 9 | Both original map actions, guarded details and logout, isolated reports, ranked selection, empty data, pan and zoom retention, filters and sliders, rendered density pixels, English/dark and Bangla/light including 320 × 580 at 1.6× text |

The 19 spatial test cases include multiple assertions per case. Mixed hazard categories are covered by the controller and filter tests because the distance algorithm receives geometry only. The updated risk tests deliberately verify that type and age carry no extra weight. A filter scroll issue found during integration was corrected. A test selector was scoped to the open directory to distinguish a Bangla zone name from its background count. The final rerun includes both cases.

### Local performance sample

Synthetic points lie in an approximate 1 km square near Rajshahi. The fixture uses seed 7, a range of severity values, the default settings, one warm-up and five timed runs per size. The timer starts with an already constructed observation request and ends after reading the visible count. This includes validation, sorting, grouping, scoring and output assembly. It excludes store access, isolate startup, map paint and phone hardware. The test ran under the Linux x64 Flutter debug test runner with two concurrent test files. Results vary with JIT warm-up and other work on the host.

| Records | Five observed times in ms, sorted | Median ms |
|---:|---|---:|
| 100 | 13.042, 16.677, 25.596, 49.498, 55.006 | 25.596 |
| 500 | 58.487, 73.379, 87.737, 107.895, 184.723 | 87.737 |
| 1,000 | 81.318, 101.961, 103.045, 112.181, 262.153 | 103.045 |

The separate 1,000-point coincident test used Flutter compute and verified one cluster containing 1,000 cores. This is a correctness check. No device frame rate is inferred.

## Regression boundaries and manual work

- **Source review and automated evidence.** The original Flutter suite covers first run, roles, authentication via fakes, report logic, duplicate behavior, privacy, accountability, offline logic, AI presentation, dashboard, Ride mode, localization and settings. The new tests open both GIS entry points through original screens. All original test and production files outside the eight approved integration and localization paths remain byte-identical.
- **Physical Android.** Check SDK and Gradle provisioning, install, startup, native plugins, GPS, camera permissions and inference, real map tiles and attribution, pinch and rotation performance, accessibility, navigation back to route planning and each dashboard tab. The supplied archive lacks Gradle wrapper launchers and JAR. Check Flutter's provisioning on Windows.
- **Controlled regression checks.** Validate session restoration, registration and logout, hazard report creation, duplicate evidence, nearby and personal lists, confirmations, complaint inspection, repair and reopening, local persistence, reconnection, notifications and Ride mode with an approved test environment. Keep production records unchanged. Only automated fakes and source review were used here.
- **Scope.** No deployed rules audit, server access, Firestore emulator run, live routing, live tile request, production synchronization or phone performance measurement was undertaken. See TESTING_GUIDE.md for next steps and docs/phase_00_baseline.md for unrelated findings.
