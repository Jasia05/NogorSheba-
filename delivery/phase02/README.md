# NogorSheba Phase 02 • Personal Profile and Authentication

This delivery extends the Phase 01 project at `fc33ab624763fa8b392fc8f0404442ff627d2c24`. Use the `feature/phase02-profile-auth` branch of the testing repository. The entire Flutter project is at the repository root.

Citizens and municipal officers can open **Settings → Personal profile**. Both login tabs have **Forgot password?**. Local edits affect the personal profile on this installation. Official identity and existing home screen greetings retain their current sources.

## Acceptance record

**Automated** means implemented and verified with offline tests. **Phone** means implemented with automated coverage and physical Android acceptance pending. **Live** means implemented with local doubles and authorized Firebase acceptance pending. Platform and email checks are described in [the test guide](TESTING_GUIDE.md).

| # | Feature | State | Evidence or outstanding check |
|---|---|---|---|
| 01 | Personal profile | Phone | Narrow English and Bangla layouts, both themes and accessibility checked. Exercise both Settings routes on device. |
| 02 | Edit full name | Automated | Local edit preserves official name and role. |
| 03 | Registered email | Automated | Read-only authenticated identity shown only for a matching session. |
| 04 | Account role | Automated | Citizen and municipal role tests include municipality. |
| 05 | Joining date | Automated | Nullable creation metadata, local date and unavailable state. |
| 06 | Local phone | Automated | Optional, 7–15 digits, Latin or Bangla, optional leading plus and common separators. |
| 07 | Local address | Automated | Form edit and Hive reopen with no geocoding. |
| 08 | Camera photo | Phone | Image processing, permission failure and recovery tested with doubles. Test real permission and capture. |
| 09 | Gallery photo | Phone | Selection, cancellation and isolated file management tested. Verify Android picker and provider formats. |
| 10 | Remove photo | Automated | Managed files removed for one UID, other account preserved. |
| 11 | Forgot password | Live | Reset request, neutral response, offline and quota behavior tested. Check actual link and inbox. |
| 12 | Change password | Live | Reauthenticate, recheck UID, update, invalidate old operations. Check provider policy and sign-in. |
| 13 | Strength indicator | Automated | Signup and change forms, advisory guidance and unchanged login minimum. |
| 14 | Optional verification | Live | Verified and unverified UI, send and refresh tested. No access gate added. |
| 15 | Resend | Live | In-process 60-second cooldown keyed by UID and concurrent request exclusion. |
| 16 | My activity | Automated | Exact owners, unique IDs, statuses, contributions and local sync state. |
| 17 | UID-specific persistence | Automated | Real temporary Hive box and filesystem, account switches, cleanup and stale reads. |
| 18 | Profile and authentication tests | Automated | See [test results](TEST_REPORT.md). Device and provider acceptance remain open. |

## Architecture and changelog

The new `lib/features/profile/` module owns these responsibilities.

| Module | Responsibility |
|---|---|
| `models/personal_profile.dart` | Local field whitelist, edits, optional telephone validation and loaded snapshot |
| `controllers/profile_controller.dart` | Single-session listener, identity checks, load, edit, image operations and disposal |
| `services/profile_store.dart` | Serializes mutations, stages replacements and persists one record per UID |
| `services/profile_images.dart` | Picker adapter, validation, background pixel processing and managed file operations |
| `services/account_security.dart` | Account identity, abstract backend, concurrency and resend timing |
| `services/firebase_account_security_backend.dart` | Email/password client operations and error classification |
| `services/password_strength.dart` | Local length, diversity and character group heuristic |
| `services/personal_activity.dart` | One-pass aggregation over the cached HazardStore snapshot |
| `screens/personal_profile_screen.dart` | Guarded profile, avatar controls and internal page navigation |
| `screens/password_forms.dart` | Password recovery and authenticated password change forms |
| `widgets/profile_sections.dart` | Local editor, contact information, read-only fields and activity |
| `widgets/security_widgets.dart` | Strength feedback, verification panel, cooldown and localized errors |

Existing screens keep their bottom navigation. The sign-in header adapts to available keyboard space. The account deletion flow checks for a changed owner and reports incomplete cleanup. Existing login, role, onboarding, synchronization and GIS implementations remain separate. [Integrity and change reasons](INTEGRITY.md) covers every existing integration file. The [manifest](CHANGE_MANIFEST.json) inventories every file in the change.

## Local data and session boundaries

The Hive box `personal_profiles_v1` uses the exact authenticated UID as a string key. The stored map contains name, phone, address and a relative avatar basename. A temporary integer key stores the pending Android picker owner and time. Firebase email, creation time and verification status come from the authenticated user. Role and municipality come from the existing app session. Local name edits never update the authoritative officer name.

The controller captures the current app session and checks its identity against Firebase. Either session changing invalidates the route and clears the snapshot. Returning to the same UID needs a fresh route. Late async results cannot populate a newer session. Signing out hides the profile and retains its local record for a later matching login.

Images use the app support directory under `profile_images/` with hex-encoded UID segments and a random JPEG basename. Processing accepts at most 16 MiB and 20 million pixels at the application decoder, orients the first frame, limits the long edge to 512 pixels and re-encodes RGB pixels at quality 86. EXIF and GPS data are dropped. Managed paths reject directory links and arbitrary basenames. A staged image is verified before the Hive reference is changed. The old file is kept until that write succeeds. The picker source and hazard photos are outside cleanup. Android startup consumes a marked lost selection once and only applies it to the matching current UID within 30 minutes.

The existing deletion workflow still requires successful reauthentication and remote deletion. Only then does the new callback erase that UID's local record, pending selection and managed images. Incomplete cleanup displays a warning. The older device-wide hazard and settings cleanup remains as delivered in Phase 01. Local deletion is logical removal, with no guarantee of forensic erasure.

## Authentication and privacy

Password reset uses standard hosted Firebase actions. Missing and disabled accounts receive the same generic UI response as an accepted request. Connectivity and throttling have separate feedback. The security backend constructs a current-email credential, reauthenticates and checks the active session again before updating the password. No new password storage, logging or analytics are used. The meter is advisory. The live password policy, email delivery, action links and provider quotas remain unverified.

Verification is voluntary. Sending, resending and reloading are explicit actions. Refresh reads the current Firebase user again. A local cooldown reduces repeat requests across page visits in one process. Firebase can impose longer limits.

## What the counts mean

Only locally available, unique, non-demo citizen report IDs are counted. Exact reporter UID determines authorship. Support through merging and witness membership are separate contributions on other reports. Each metric counts distinct reports. Categories may overlap. Current status determines pending, in-progress and repaired counts, so reopening removes a report from repaired. Sync failures are separate from pending changes. Municipal acceptance evidence, positive AI confidence and current confirmed repairs have separate labels. There is no invented verified complaint status or lifetime total.

## Open limitations

- No cloud sync for local contact details, edits or avatars. Clearing app data or reinstalling can lose them. OS backup or device transfer may restore files. No Android backup exclusion or application-managed encryption was added or verified.
- Android SDK build, installation, camera and gallery behavior, actual email flow, password policy and real-account metadata still need acceptance. No member of the development team needs to share private credentials.
- The previously observed Report Road Hazard submission/dialog problem is still open. Its cause is unverified. Data-dependent GIS checks and wider manual regressions remain pending.
- Existing golden comparisons are documented in the test report. No expected image was changed.
- See [viva preparation](VIVA.md) for concise design questions.
