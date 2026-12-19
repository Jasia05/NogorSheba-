# Test NogorSheba Phase 01 on Windows and Android

## 1 · Open a fresh copy

Keep your original ZIP, local checkout and uncommitted work separate. The complete ZIP contains one folder named `NogorSheba`. Save the downloads in your Windows Downloads folder. Run this in PowerShell. Use a new destination on each run.

```powershell
$downloads = Join-Path $HOME 'Downloads'
$review = Join-Path $HOME ('NogorReview-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
Expand-Archive -LiteralPath (Join-Path $downloads 'NogorSheba_Phase01_Complete.zip') -DestinationPath $review
Set-Location (Join-Path $review 'NogorSheba')
Test-Path .\pubspec.yaml
Test-Path .\assets\models\road_hazard_model.tflite
code .
```

Both path checks should return True. If the VS Code launcher is unavailable, choose **File → Open Folder** and select the directory containing pubspec.yaml. Install VS Code's Flutter and Dart extensions.

## 2 · Check the tools

```powershell
flutter --version
dart --version
flutter doctor -v
flutter devices
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub test/features/gis
```

Flutter 3.47.1 stable and Dart 3.13.1 were used for this review. The locked minimums are Flutter 3.44 and Dart 3.12. If the lock cannot resolve, first compare your SDK to the tested version. Keep pubspec.yaml and pubspec.lock intact. Avoid a package upgrade during review. Pub's existing tflite_flutter discontinuation notice is expected.

The GIS tests use in-memory records and disabled HTTP. They need no Firebase connection, stored login or physical device. Run specific tests as needed.

```powershell
flutter test --no-pub test/features/gis/dbscan_test.dart
flutter test --no-pub test/features/gis/risk_scoring_test.dart
flutter test --no-pub test/features/gis/density_and_filters_test.dart
flutter test --no-pub test/features/gis/gis_controller_test.dart
flutter test --no-pub test/features/gis/gis_screen_test.dart
python3 --version
flutter test --no-pub --reporter expanded
```

The existing full suite launches an executable named python3, including isolated Python runs. On Windows check `Get-Command python3` and `python3 -I -c "import matplotlib"`. If unavailable, use a Python installation exposing python3.exe with matplotlib for the PNG parity check. A PowerShell alias alone cannot satisfy Process.run. The original gallery and survey tests already failed here. Compare against the original on your own SDK before drawing conclusions. Keep reference goldens unchanged. See PHASE01_TEST_REPORT.md.

Translations are already generated. To verify generation in a disposable copy, run these commands together.

```powershell
flutter gen-l10n
python3 .\tools\gen_latin_digits.py
flutter analyze --no-pub
flutter test --no-pub test/theme_language_test.dart
```

## 3 · Build and connect the phone

1. In Android Studio's SDK Manager install Android SDK Platform, Build-Tools, Platform-Tools and Command-line Tools required by `flutter doctor -v`. Complete `flutter doctor --android-licenses` if prompted and you accept the licenses. The source archive omits Gradle wrapper launchers and JAR. Flutter normally provisions them on build. Check SDK/Gradle downloads and permissions if bootstrap fails. Keep the supplied Android configuration.
2. On your phone, enable Developer options by tapping Build number seven times. Enable USB debugging. Use a data cable, unlock the phone and accept the computer's debugging prompt. Install the manufacturer's Windows USB driver if required.
3. Use a spare phone or an isolated Android profile with an approved test account. The application ID is unchanged. An existing install with a different signature may block installation. Preserve device data and unsynced reports. Avoid uninstalling a working installation to resolve signing differences.
4. The original app can sign in, sync queued reports and write account activity. The GIS module adds no writes. To avoid live operations, use an approved isolated environment or a previously initialized offline device with no outstanding queue. If neither is available, use the synthetic widget tests for account and visibility checks. Keep production reports and credentials out of fixtures.

```powershell
flutter devices
$device = Read-Host 'Paste the Android device ID shown by flutter devices'
flutter build apk --debug --no-pub
flutter run --no-pub -d $device
```

Expect the app to launch if the Android environment, Gradle and native dependencies are ready. APK compilation and the hardware checks below remain local verification steps. Press `q` in the terminal to stop a debug run.

## 4 · Find the two entry points

- **Citizen** — sign in through the usual flow, open **Map** (Safe route planner) and tap the layers icon in the top bar. Long-press it for the Hazard Intelligence tooltip.
- **Officer** — open **Heatmap** in the municipal dashboard, then tap the layers icon at the upper right of the map. The original status map remains available on return.
- The GIS title is **Hazard Intelligence** or **ঝুঁকি বিশ্লেষণ**. Use the tuning icon for filters and controls. The information icon explains colors, shapes and limits. Swipe horizontally through the mode chips and bottom controls on narrow screens. The list icon opens every visible zone and isolated report. The flame icon opens the ranked list. Contents in a sheet scroll independently.

## 5 · Verify all 14 requirements

With limited data, run the matching test files above. No manual submission, database editing or demo loading is necessary. Empty results can be correct. The app deliberately excludes the built-in demo records.

| # | Action | Expected outcome |
|---|---|---|
| 1 | Inspect three close accepted reports at 50 m and MinPts 3. Reproduce 0, 40 and 80 m with the DBSCAN test. | One zone, one core and two borders in the synthetic chain. An isolated fourth point remains separate. |
| 2 | Open Explain in a rated zone and compare the four values. Run the numerical risk test. | Ratings 3, 4, 5 within 50 m of one another and four extra entries give 75. Unrated-only groups show insufficient information. |
| 3 | Choose Risk zones, tap a count, return, then fit visible hazards. | A colored approximate circle, count, selected border and textual risk label agree. Coincident reports can have zero radius and a marker only. |
| 4 | Select Density heatmap. Pan, zoom, rotate and move the opacity slider. | An isolated location has a soft peak. Nearby points add intensity. The map moves under the overlay, and its legend describes concentration. |
| 5 | Choose a type, add a second, then choose All. | Selected types combine and other types drop out before grouping. All restores every type. |
| 6 | Select 5, then add Unrated. Reset. | Other severities are excluded. Zero stays unrated. Original ratings are unchanged. |
| 7 | Open a zone by count or list. Scroll through its factors and members. Tap a member. | Counts, type totals, radius, observation time and individual data belong to that zone. A unique permitted ID can open existing Report details. |
| 8 | Try ε at 10, 50 and 200 m. Pause after each drag. | The selected distance updates. A pair 40 m apart with MinPts 2 separates at 10 and groups at 50. |
| 9 | Set MinPts to 2, then 10. Restore clustering defaults. | Two neighbors within ε group only at 2. Defaults return to 50 m and 3. Filters are retained. |
| 10 | With one or two eligible hazards use default settings, open a pin and toggle Show unclustered hazards. | Individual hazards remain accessible by default. Severity 5 shows a prominent warning. Hiding and restoring singles updates counts. |
| 11 | Open the flame list. Select its focus button. | Only high or critical zones appear, strongest score first. The chosen group is framed and highlighted. A valid empty list explains the absence of high zones. |
| 12 | Compare members against the displayed confirmation counts. | Core plus border and the type counts equal group size. Witness entries and total confirmations are separate. Repeated people can contribute more than once. |
| 13 | Run dbscan_test.dart and the integration tests. | The tests pass inclusive-distance, repeated-ID, boundary, noise reassignment, determinism and accounting checks. |
| 14 | Run risk_scoring_test.dart. | All 21 scoring tests pass including capped evidence, future time, unknown types and mixed severity. |

## 6 · Edge cases and regression checks

| Test | Expected result |
|---|---|
| Select a missing type or an impossible combination. Reset filters. | Filtered-empty message first, then the earlier data. With zero eligible reports the initial empty state and guide remain usable. |
| Keep risk set to Critical and switch modes. | Whole critical zones and critical singles stay in scope. Member scores can differ from the enclosing zone. Pan and zoom are retained. |
| Tap overlapping markers or browse their list. | The directory and member rows let you inspect every included report regardless of marker overlap. |
| Rapidly alternate both sliders and close the page. | Latest values win. No delayed error or old selection appears. |
| Use Settings to alternate English and Bangla, Bangla digits on/off, light/dark, increased font, portrait and landscape. | Labels and numbers follow settings. Actions remain reachable by scrolling. Check TalkBack, text wrapping and tap areas. |
| Compare a citizen and an officer with existing local data, then log out in an isolated session. | The citizen sees accepted active reports. The officer sees only the matching authority. Pending, repaired, demo and dashcam-only records are excluded. A new session must open a fresh analysis. |
| With local data already available, disable connectivity, open GIS and inspect all modes, ranking and filters. | Scores and lists remain usable. Basemap tiles may be absent. No background tile prefetch is required. Reconnect only where routine sync is authorized. |
| Return from GIS to each original map. Inspect existing route controls, markers, navigation and complaint tabs. | Original screens and controls still work. GIS settings have no effect on original views. |
| In an isolated environment exercise registration, login, session restoration, settings and logout. | The standard role destinations, onboarding and preferences remain intact. |
| Use existing regression tests for camera display, dashcam, AI, GPS, submission, duplicate handling, confirmations, nearby/My Reports, status transitions, repairs, reopen, Hive, sync and notifications. | Compare with the same tests on the original. Verify hardware and write-dependent behavior separately in an approved test environment. Do not post live records to test GIS. |
| Check routing, Ride mode, camera, permissions and GPS when stationary. | Existing workflows should behave like the baseline. Do not interact with a device while driving. |

## 7 · Review or roll back locally

Use exactly one distribution per working copy. The changes archive overlays the original project root. For the patch, extract the untouched uploaded ZIP into a different fresh directory. No Git repository or remote is required for the following local checks.

```powershell
$trial = Join-Path $HOME ('NogorPatch-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
Expand-Archive -LiteralPath (Join-Path $downloads 'NogorSheba--main (1).zip') -DestinationPath $trial
Set-Location (Join-Path $trial 'NogorSheba--main')
$patch = Join-Path $downloads 'NogorSheba_Phase01.patch'
git apply --check $patch
git apply $patch
git apply --reverse --check $patch
```

A clean check exits with code 0. If it fails, verify the original ZIP and paths before applying anything. For rollback return to your untouched original folder. On an otherwise untouched patch trial only, `git apply --reverse $patch` after the reverse check removes the included additions and restores the eight original files. Preserve subsequent edits in a separate backup first. This process leaves server data and on-device storage alone.
