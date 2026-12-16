# Windows and Android acceptance guide

## Retrieve a separate copy

Run the following in Windows PowerShell from the root of your existing **testing** checkout. This uses a new sibling folder. It does not switch branches in the existing checkout. Stop if the destination already exists. Use another unused folder name in that case.

```powershell
$old = (Get-Location).Path
$dest = Join-Path (Split-Path -Parent $old) 'NogorSheba-Phase02-Review'
if (Test-Path -LiteralPath $dest) { throw 'Choose an unused destination.' }
git clone --single-branch --branch feature/phase02-profile-auth https://github.com/rifa4026/NogorSheba-Phase01-Testing.git "$dest"
if ($LASTEXITCODE -ne 0) { throw 'Clone failed.' }
Set-Location -LiteralPath $dest
git branch --show-current
git rev-parse HEAD
git status --short
git merge-base --is-ancestor fc33ab624763fa8b392fc8f0404442ff627d2c24 HEAD
if ($LASTEXITCODE -ne 0) { throw 'Unexpected baseline.' }
```

Compare HEAD with the handover commit. A private repository requires your authorized GitHub sign-in. No credentials belong in the command line. The complete Flutter tree is already on the branch. **Do not apply the included patch on top of it.**

## Retain the working Windows toolchain

The branch retains AGP 9.1.0, Kotlin 2.4.0, Gradle 9.3.1 and the committed lockfile. The owner reported AGP 9.1.1, Kotlin 2.4.10, Gradle 9.3.1 and local lockfile resolution. The actual Windows files were unavailable for comparison. The following optional commands copy those tracked compatibility files into the new checkout only. Review their differences first and leave out any file containing unrelated edits. Do not copy signing files, local SDK paths or generated directories.

```powershell
$compat = @('android/settings.gradle.kts','android/gradle/wrapper/gradle-wrapper.properties','pubspec.lock')
foreach ($f in $compat) {
    git diff --no-index -- "$f" (Join-Path $old $f)
}
# Exit code 1 from git diff means the files differ.
foreach ($f in $compat) {
    Copy-Item -LiteralPath (Join-Path $old $f) -Destination (Join-Path $dest $f)
}
git diff --stat
flutter --version
flutter doctor -v
flutter pub get --enforce-lockfile
if ($LASTEXITCODE -ne 0) { throw 'Check the local Flutter version and lockfile before testing.' }
flutter analyze
flutter test --no-pub test/features/profile
flutter test --no-pub test/features/gis
flutter test --no-pub
git status --short
```

Keep these local compatibility edits separate from feature changes. If the lockfile check fails, use the same SDK that created the Windows lockfile. If regeneration is necessary, first preserve the local file and use a disposable copy. The existing full suite invokes `python3` for the Latin-digit check. Verify that command is available in the test shell. Platform-specific rendering and analyzer results may differ from Linux. Do not update goldens to suppress failures.

## Android device

Enable developer options and USB debugging, unlock the test phone and authorize the computer. Use a test device or separate Android user if existing app data must remain isolated. The application ID is unchanged, so installation can replace a matching signed application and reuse its local data. A signing mismatch needs a compatible development setup. Do not uninstall a valuable installation to bypass the mismatch.

```powershell
flutter devices
$device = Read-Host 'Android device ID from flutter devices'
flutter build apk --debug --no-pub
if ($LASTEXITCODE -ne 0) { throw 'Review the Android build failure.' }
flutter run --no-pub -d "$device"
```

1. Exercise citizen and authorized officer login separately. Confirm both Settings links. Verify email, role, municipality and real joining date. Check the fallback for missing metadata with automated fixtures.
2. Edit name, phone and address. Try optional blanks, invalid entries, Bangla digits, long text, keyboard, scrolling, TalkBack, enlarged text and both themes and languages. Verify the official identity stays unchanged.
3. With a restored session, disable connectivity, save edits, restart and confirm local persistence. Check the contact fields are absent on a different installation without restoration.
4. Try camera denial, cancel, portrait capture, gallery selection and replacement. Confirm the original gallery image remains. Remove the avatar and relaunch. On a test device simulate picker process loss and verify that only a recent selection from the same account can return.
5. Switch between two authorized test accounts. Check the phone, address and avatar before and after switching back. Check the same flow after signing out during a pending operation. No previous user's information should appear.
6. Compare counts with known test records. Distinguish authorship from support and witnesses. Reopening changes the current status. Verify offline pending and failed sync separately.
7. Recheck onboarding, camera-only reporting, submission/dialog, AI detection, offline sync, navigation, Ride Mode and officer dashboard. Exercise GIS filters, maps and clustering with suitable authorized records. Record the existing report-dialog concern separately.
8. Account deletion is destructive. The offline tests cover ordering and cleanup. Do not use a production account for acceptance. A real deletion requires separate authorization and an expendable account.

## Live Firebase checklist for the owner

Use only a dedicated authorized email/password account with an inbox you control. A debug-only .test domain cannot establish real delivery. Do not share passwords, reset links, verification codes or tokens.

- [ ] Start unverified. Confirm normal login and feature access. Request verification, confirm cooldown and wait for the inbox. Test a single resend after expiry, then use the latest link and refresh the status.
- [ ] Sign out and request a reset from the login screen. Check neutral feedback, inbox and spam, Firebase-hosted action URL, completion, and login with the new password.
- [ ] In the signed-in change form, check mismatched confirmation and wrong current password. Then use the correct credential and a policy-compliant new password. Confirm a new login succeeds. Avoid repeatedly triggering lockouts.
- [ ] Test an offline request and retry after reconnecting. Verify localized errors and continued access by unverified users. No verification gate should appear.
- [ ] If email delivery fails, the project owner can inspect Email/Password provider settings, action templates, handler/domain restrictions, project throttling and account policy. No administrator secrets are needed for normal client testing.

## Alternative patch check

Only on a clean, disposable copy at the exact Phase 01 commit, use `git apply --check --index <path-to-patch>` followed by `git apply --index <path-to-patch>` with the real patch path. The patch includes all changed files except its own container. Never use it in the Windows checkout holding local compatibility work.
