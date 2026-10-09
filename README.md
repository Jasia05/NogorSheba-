# NogorSheba

NogorSheba is a Flutter app for reporting and exploring road hazards in
Bangladesh. It combines on-device hazard detection, GPS-tagged citizen reports,
an offline-first report queue, and map-based hazard views.

## What is in this project

- On-device TensorFlow Lite detection for potholes, open manholes, waterlogging,
  and road cracks.
- Camera-based citizen reporting with GPS, photo privacy checks, and severity
  assessment.
- Local report persistence and queued synchronization when a connection is
  available.
- Search submitted reports by ID, hazard type, or location and filter by status.
- OpenStreetMap views, hazard analysis, and route-risk tools.
- English and Bangla interfaces.

## Run locally

Install Flutter and the platform SDKs required by Flutter, then run these
commands from the folder containing `pubspec.yaml`:

```powershell
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub
flutter run
```

Camera, GPS, native inference, and live synchronization should be verified on a
configured mobile device. Widget and service tests use local fakes and do not
require a live Firebase account.

## Project layout

- `lib/screens/` — citizen, municipal, map, and evaluation screens.
- `lib/services/` — detection, reporting, location, privacy, and synchronization.
- `lib/state/` — local report persistence and app state.
- `lib/features/` — GIS, offline map, analytics, profile, and routing modules.
- `assets/models/` — bundled TFLite model and labels.
- `test/` — unit and widget tests.

See [docs/architecture.md](docs/architecture.md) for the application flow and
the system's current boundaries.
