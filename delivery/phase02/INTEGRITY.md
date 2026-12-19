# Phase 02 integrity and change control

The baseline is the 408-file Git tree from `fc33ab624763fa8b392fc8f0404442ff627d2c24`. It contains 402 application and project files plus six Phase 01 delivery files. The new tree has 420 project files, six previous delivery files and eight Phase 02 delivery files.

| Measure | Files |
|---|---:|
| Original tracked files | 408 |
| Original unchanged, verified with SHA-256 | 397 |
| Existing intentionally modified | 11 |
| Added production code | 12 |
| Added tests and fixtures | 6 |
| Added delivery files including patch | 8 |
| Deleted, renamed or unexpected | 0 |
| Final tracked files | 434 |

The baseline inventory in `BASELINE_SHA256.txt` contains the SHA-256 of every original file. Each was compared with the original Git blob. The changed-file list and before/after hashes are in `CHANGE_MANIFEST.json`. All unchanged entries retain their baseline digest. The file itself and the patch have no embedded self-dependent digest. Git records their object IDs in the branch tree.

## Why each existing file changed

| Path | Justification |
|---|---|
| `lib/main.dart` | Attach the account-security adapter after Firebase initialization and recover a pending Android profile selection before UI entry. |
| `lib/screens/settings_screen.dart` | Shared signed-in navigation entry for both roles. |
| `lib/screens/auth/auth_screen.dart` | Add recovery on both login tabs, signup guidance and header adaptation to keyboard space. |
| `lib/screens/privacy_screen.dart` | Capture the requesting account, pass a matching-session check and display partial local cleanup feedback. |
| `lib/services/account_deletion.dart` | Recheck session before remote deletion steps and invoke a scoped local callback only after successful auth deletion. |
| `lib/l10n/app_en.arb` | Add 68 English messages and placeholder metadata. |
| `lib/l10n/app_bn.arb` | Add 68 corresponding Bangla messages and placeholder metadata. |
| `lib/l10n/app_localizations.dart` | Generated interface for the new messages. |
| `lib/l10n/app_localizations_en.dart` | Generated English implementation. |
| `lib/l10n/app_localizations_bn.dart` | Generated Bangla implementation. |
| `lib/l10n/latin_digits.dart` | Regenerated digit wrapper, including localized cooldown. |

All previously defined ARB keys and values were compared as structured data. The established generation steps were `flutter gen-l10n` and `python3 tools/gen_latin_digits.py` in an isolated copy.

## Protected areas

- All 11 GIS source files and six GIS suite files were unchanged. All existing test files and golden images were retained.
- All three TFLite files, the full asset tree, inference, report screens, HazardStore, report model, sync, map, routing, Ride Mode, municipal dashboard, onboarding and existing authentication and user-profile contracts have their original hashes.
- Firebase platform files, `lib/firebase_options.dart`, `firebase.json`, `firestore.rules`, Android and Apple project files, signing settings, `pubspec.yaml` and `pubspec.lock` are unchanged. New Flutter dependencies, remote schemas and services added total zero.
- Only the named implementation, test and delivery paths enter the diff. Added material was checked for credential patterns, private keys, logging of secrets, caches, generated SDK files and unrelated binary changes. Existing application configuration remains at its original paths.

## Patch scope

`NogorSheba_Phase02.patch` targets the exact Phase 01 commit. It contains the 11 modifications and 25 additions other than the patch itself. Verification uses a clean baseline, `git apply --check --index`, actual indexed application and tree comparison with the pre-patch implementation and documentation. No patch application is necessary when using the feature branch.
