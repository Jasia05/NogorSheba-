# Phase 02 automated verification

## Reproducibility

The baseline came from a clean archive of `fc33ab624763fa8b392fc8f0404442ff627d2c24`. The implementation ran in a separate copy under the same Linux Flutter 3.47.1 stable and Dart 3.13.1 toolchain. Both copies resolved from the local cache using `flutter pub get --offline --enforce-lockfile`. The delivered lockfile remained byte-identical. No platform configuration or dependency workarounds were applied. The resolver flags the existing tflite_flutter package as discontinued. It was retained.

| Check | Baseline | Phase 02 |
|---|---|---|
| Flutter analyzer | No issues | No issues |
| Full suite | 307 passed, 4 failed | 401 passed, 4 failed |
| Isolated profile suite | Absent | 94 passed, 0 failed |
| Isolated GIS regression | Included in baseline full run | 63 passed, 0 failed |
| Android-targeted bundle | Outside baseline comparison | Blocked by missing Android SDK |
| Linux x64 debug Flutter asset bundle | Outside baseline comparison | Passed, bundled model matches source bytes |

Both full runs returned failure status. The increase of 94 passes matches the added profile tests. No existing test, expected image or failure was suppressed or changed. The four failing design-system cases and their pixel differences match exactly.

| Existing gallery case | Differing pixels on each run | Percent |
|---|---:|---:|
| light_en | 47,972 | 3.88% |
| light_bn | 52,920 | 4.28% |
| dark_en | 47,634 | 3.85% |
| dark_bn | 52,527 | 4.25% |

All 16 generated image comparison files match byte-for-byte between runs. The prior delivery report listed a fifth SUS form failure. It did not recur in either matching run. The owner's previous Windows tests and Android build applied to Phase 01 only.

## Test evidence

| File under `test/features/profile/` | Cases | Coverage |
|---|---:|---|
| `session_security_test.dart` | 32 | Session ownership, delayed loads, invalidation, input strength, duplicate operations, reauthentication order, cooldown and errors |
| `firebase_adapter_test.dart` | 5 | Real adapter with fake FirebaseAuth, User and credential result objects, neutral recovery, refresh and wrong UID |
| `profile_store_test.dart` | 30 | Local model, temporary Hive files, image staging and replacement, GPS stripping, cancellation, path safety, picker recovery and deletion safety |
| `personal_activity_test.dart` | 9 | Exact authorship, unique IDs, support, witnesses, reopening, sync outcomes and aggregate boundaries |
| `profile_widget_test.dart` | 18 | English and Bangla, both themes, keyboard, enlarged text, labels, taps, contrast, recovery and password forms |
| `fixtures.dart` | Helper | In-memory accounts, security doubles, controlled asynchronous completion and local records |

No Firebase project connection, real account creation, password update or action email was performed. Flutter tests use the existing network guard and injected doubles. The profile text contrast was corrected during widget testing and the final accessibility assertions passed. App-wide golden failures remain separate from this screen.

## Commands run in isolated copies

```text
flutter --no-version-check pub get --offline --enforce-lockfile
flutter --no-version-check analyze --no-pub
flutter --no-version-check test --no-pub --reporter expanded --concurrency=3
flutter --no-version-check test --no-pub --reporter expanded --concurrency=3 test/features/profile
flutter --no-version-check test --no-pub --reporter expanded --concurrency=3 test/features/gis
flutter --no-version-check build bundle --debug --no-pub
flutter --no-version-check build bundle --debug --no-pub --target-platform=linux-x64
```

The default bundle target stopped at Android build hooks because the Android SDK is absent. The Linux bundle check validates Dart compilation and assets. It provides no APK, Android installation, native camera or live Firebase evidence. Use [the Windows and Android guide](TESTING_GUIDE.md) for those checks.
