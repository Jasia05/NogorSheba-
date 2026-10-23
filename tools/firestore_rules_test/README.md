# Firestore rules tests

Runs `firestore.rules` in the local emulator (no real project data is touched) and
checks the anti-fake rules: daily limit, photo blobs, one "I see it too" per user,
plus the existing officer/merge/address flows.

Needs Java (Android Studio's bundled one works) and the Firebase CLI.

```sh
cd tools/firestore_rules_test && npm install && cd ../..
export JAVA_HOME="/Applications/Android Studio.app/Contents/jbr/Contents/Home"
firebase emulators:exec --only firestore --project demo-nogorsheba \
  "node tools/firestore_rules_test/test.mjs firestore.rules"
```
