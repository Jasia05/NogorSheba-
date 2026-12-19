# Phase 00 · Protected baseline

The input was the uploaded NogorSheba--main Flutter project, release 1.0.0+1, with 376 files. The archive SHA-256 is `9023230c2ab680c915293f48aa036158bd37f6ac89dca355721e3d91b0a228cd`. Every extracted file matched the archive. The original archive and extraction remain separate from the working tree and disposable test copies. The delivered integrity report lists the original hashes. Local change checkpoints replace repository operations. Device testing and Git operations belong to the project owner.

## Architecture and boundaries

The Material app boots settings, camera discovery, municipality boundaries, Hive reports and recent detections, notifications and Firebase. ChangeNotifier controllers drive authentication, onboarding and role-specific navigation. Citizen tabs include Home, Dashcam, Map, Report and My Reports. The officer dashboard uses an authority-scoped overview, feed and status map. A local YOLOv8n TFLite worker performs inference. The dashcam records local reminders. Explicit submissions enter the existing integrity and duplicate checks. Hive and the sync queue reconcile with Firestore. Ride mode and the public map consume accepted active reports. Pending and repaired complaints have different visibility in other screens.

The baseline contains 100 Dart files in lib, 29 direct and six development dependencies. The locked 181 packages include flutter_map 7.0.2, latlong2 0.9.1, cloud_firestore 7.0.0, firebase_auth 7.0.0, hive_ce 2.22.0 and tflite_flutter 0.12.1. The lock requires Flutter 3.44.0 or later and Dart 3.12.0 to below 4.0. Both ARB files had 695 matching message keys. All declared assets and local imports were present.

## Protection method

Keep all models, state stores, authentication, sync, reporting, duplicate handling, camera, AI, assets, Firebase configuration, rules, platform files, existing tests and dependency versions byte-identical. Allow only two existing map entry points and six localization files to change. Use clean disposable copies for tooling because Flutter creates project metadata and the theme/language test regenerates the digit wrapper. Compare inventory and SHA-256 after each stage. Reapply the final patch to a fresh extraction and compare all resulting files. No remote Git or live Firebase operations are part of verification.

## Existing issues outside this change

These are source-review risks for later investigation unless marked reproduced.

- In hazard_store.dart, remote duplicate reconciliation can remove a local entry from memory without deleting the original persisted ID. Timestamp-only sync pagination can skip updates tied at a page boundary. A photo reference may be assigned before its remote update succeeds.
- The role cache can become stale, and the device report queue is shared across logins. The new analysis must discard its own results on session changes and restrict itself to the map-eligible subset. It cannot independently refresh a server role while offline.
- The supplied rules allow broad authenticated report and witness reads. General confirmation and severity updates, counter ownership, and photo associations need a separate security review. Face processing errors merit separate privacy testing.
- Existing route scoring can initially look safe before routing succeeds. The officer polygon display is approximate. Ride mode can mark several hazards warned but announce only the first.
- The model metrics asset is a placeholder. Synthetic conversion reproduced a skipped Damaged_Road row because the importer expects Road_Crack. Classification indices in the app are unchanged.
- The ZIP omits Android Gradle wrapper scripts and JAR per the platform ignore file. Verify Flutter wrapper provisioning locally. Release signing uses debug keys. Production signing and deployment are outside this phase.

## Test inventory

19 original Flutter test files cover role and first-run behavior, reporting, AI display, offline logic, privacy, accountability, Ride mode, localization, accessibility, design and evaluation. Four golden images are supplied. There are 70 separate emulator rule checks. Firestore deployment, emulator execution and physical camera/GPS testing were excluded from this local GIS review. The supplied rules are a snapshot and their deployed state was not queried.

## Recorded baseline execution

Flutter 3.47.1 stable (6655482ec0), Dart 3.13.1, Linux x64. The enforced lock resolved without changes. Pub flags the existing tflite_flutter 0.12.1 as discontinued. The baseline analyzer found no issues. Flutter tests recorded 243 passes and five failures, including four design gallery image comparisons (light and dark, English and Bangla) and the survey score expectation at evaluation_test.dart line 258. These occurred before integration. No golden or existing assertion was changed. The Android toolchain and hardware were unavailable.
