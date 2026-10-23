# NogorSheba — Architecture

NogorSheba is a Flutter app (iOS and Android) for reporting road hazards in Dhaka and
Chattogram. Detection runs **on the phone**; reports are stored **on the phone first**
and synced to Firebase when there is a connection. There is no custom server: the
free Firebase Spark plan (Authentication + Cloud Firestore) is the only backend, and
Firestore security rules enforce the business rules.

## 1. System overview

```mermaid
flowchart LR
  subgraph Phone["Phone (works offline)"]
    direction TB
    subgraph UI["Screens"]
      Citizen["Citizen: Home · Dashcam · Ride mode · Report ·<br/>My Reports · Map · Report details · Scorecard"]
      Officer["Officer: dashboard · complaint feed ·<br/>inspection sheet · heatmap"]
      Settings["Settings · Privacy · About the AI ·<br/>Evaluation tools (hidden)"]
    end

    subgraph AI["On-device AI"]
      Worker["Detector worker isolate<br/>(letterbox 416 px, NMS)"]
      Model[("YOLOv8n TFLite<br/>float32 · Metal / CPU+XNNPACK")]
      Severity["Severity 1–5<br/>(type + box size + position)"]
      Faces["ML Kit face detection<br/>+ irreversible blur"]
    end

    subgraph Logic["Services"]
      Alerts["Alerts: sound · vibration ·<br/>Bangla/English voice"]
      Ride["Ride mode: GPS heading ·<br/>hazards ahead"]
      Integrity["Anti-fake: photo age · GPS ·<br/>dHash duplicates · daily limit"]
      Account["Accountability: timeline ·<br/>repair proof · scorecard"]
      Notify["Local notifications"]
    end

    subgraph Local["Local storage"]
      Hive[("Hive: reports")]
      Recent[("Recent dashcam detections<br/>(7 days, never uploaded)")]
      Photos[("Photos: blurred copy +<br/>original until upload")]
      Prefs[("Settings · evaluation data")]
    end

    Sync["SyncService<br/>queue · retry with backoff ·<br/>connectivity · live listener"]
  end

  subgraph Firebase["Firebase (Spark plan)"]
    Auth["Authentication<br/>(email + password)"]
    FS[("Cloud Firestore<br/>reports · witnesses · photos ·<br/>userStats · officers")]
    Rules{{"firestore.rules<br/>(tested in emulator)"}}
  end

  OSM["OpenStreetMap tiles ·<br/>OSRM routes · geocoding"]
  Bounds[("OCHA/BBS city-corporation<br/>boundaries (bundled)")]

  Citizen --> Worker --> Model
  Worker --> Severity --> Alerts
  Citizen --> Faces
  Citizen --> Integrity
  Ride --> Alerts
  Citizen --> Hive
  Officer --> Hive
  Officer --> Account
  Hive <--> Sync
  Photos --> Sync
  Sync <--> FS
  FS --- Rules
  Citizen --> Auth
  Officer --> Auth
  Sync --> Notify
  Citizen --> OSM
  Citizen --> Bounds
```

| Layer | Main files |
|---|---|
| Screens | `lib/screens/` (`citizen_report_screen.dart`, `live_dashcam_screen.dart`, `ride_mode_screen.dart`, `municipal/`) |
| On-device AI | `lib/services/tflite_service.dart`, `detector_worker.dart`, `severity.dart`, `report_assessment.dart`, `photo_privacy.dart` |
| Rules for reports | `report_integrity.dart` (anti-fake), `accountability.dart` (repair lifecycle), `ride_alerts.dart` |
| Storage and sync | `lib/state/hazard_store.dart`, `hazard_persistence.dart` (Hive), `lib/services/sync_service.dart`, `firebase_sync_backend.dart` |
| Server rules | `firestore.rules`, tests in `tools/firestore_rules_test/` |
| Settings and text | `lib/config/app_constants.dart` (every threshold), `lib/l10n/app_en.arb`, `app_bn.arb` |

**Key design decisions**

- **Offline first.** Detection, alerts, saving a report, the map's accepted hazards and
  Ride mode all work without internet. The `HazardStore` is the single source of truth
  on the phone; `SyncService` uploads in the background and retries.
- **The dashcam only warns.** It never files a report. Detections go to "Recent
  detections" on the phone; the user decides to report after stopping.
- **No server code.** Every server-side rule (who may change what, the daily limit,
  one "I see it too" per person, repair proof within 50 m, the 7-day fix check) is a
  Firestore security rule, tested with the emulator (62 tests).
- **Privacy by default.** Faces are blurred before anything leaves the phone; the
  unblurred original never leaves the phone and is deleted after upload.

## 2. Complaint lifecycle

```mermaid
stateDiagram-v2
  [*] --> Pending: citizen submits<br/>(fresh camera photo, GPS ≤ 50 m,<br/>faces blurred, not a reused photo)
  Pending --> Pending: others tap "I see it too"<br/>(≤ 100 m, once each)
  Pending --> Accepted: officer accepts<br/>(shown as In Progress)
  Accepted --> Pending: officer sends back
  Accepted --> Repaired: officer marks repaired<br/>(proof photo on site, ≤ 50 m)
  Repaired --> FixConfirmed: reporter says "Yes, fixed"
  Repaired --> Accepted: reporter says "Not fixed"<br/>(reopened, count + 1)
  Repaired --> FixConfirmed: no answer within 7 days
  FixConfirmed --> [*]
```

Only **Accepted** (In Progress) hazards appear on the public map and trigger Ride-mode
warnings. Every transition is appended to the report's `history`, which drives the
public timeline and the city scorecard (average days from accepted to repaired,
reopened count, fixes that held).

## 3. Data flow: submitting a report

```mermaid
sequenceDiagram
  actor C as Citizen
  participant R as Report screen
  participant AI as Detector isolate
  participant P as Photo privacy
  participant S as HazardStore (Hive)
  participant Y as SyncService
  participant F as Firestore
  actor O as Officer

  C->>R: take photo (camera only)
  par analyse
    R->>AI: detect (416 px)
    AI-->>R: boxes → type + severity
  and protect
    R->>P: find faces (ML Kit)
    P-->>R: blurred copy
  and locate
    R->>R: GPS fix ≤ 50 m → address,<br/>city corporation (bundled boundaries)
  end
  R->>R: checks: photo ≤ 10 min, not a duplicate (dHash),<br/>≤ 10 reports / 24 h
  C->>R: confirm (optionally blur number plates)
  R->>S: save report (blurred photo + local original)
  S-->>C: shown in My Reports immediately
  Y->>F: create report + userStats (one write, rules check limit)
  Y->>F: upload blurred photo (Firestore blob)
  Y->>S: delete local original
  F-->>O: report appears in the officer feed (priority order)
  O->>F: accept / repair with proof
  F-->>Y: live listener → pull
  Y-->>C: local notification "accepted" / "is it really fixed?"
```

## 4. Firestore collections

| Collection | Contents | Who may write |
|---|---|---|
| `reports/{id}` | hazard, AI result, GPS, status, history, repair proof, confirmations | reporter (create, verdict, anonymise), officers of that authority (status, correction), anyone nearby (`witnessUids` +1 for themselves) |
| `reports/{id}/witnesses/{uid}` | "I see it too": time and GPS | that user, once |
| `photos/{id}` | blurred JPEG (≤ 900 KB) | owner; deletable by owner or the authority's officer |
| `userStats/{uid}` | reports in the current 24-hour window | that user, +1 per report, max 10 |
| `officers/{uid}` | officer's authority and name | admin only (Console/CLI) |
