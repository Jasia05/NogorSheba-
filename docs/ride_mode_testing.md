# Testing Ride mode (যাত্রা মোড)

Ride mode warns about **accepted** hazards ahead while you travel. It only runs
while the app is open (foreground), and it keeps the screen awake. It does not
use background location.

## 1. On the iPhone, without going anywhere (debug or profile build)

1. Home → turn on **Ride mode**.
2. The coloured banner at the top always says what is happening:
   - *Location Services are off* → **Open Settings**
   - *needs your location* → **Allow location**
   - *Allow "While Using the App"…* → **Open Settings**
   - *Waiting for GPS…* (after 20 s: a hint to go outdoors)
   - *GPS is weak (±X m)*
   - *Ride mode is on*
3. "Hazards ahead" shows **0 hazards nearby** when nothing is cached. Ride mode
   still runs, and it warns once new accepted hazards sync.
4. The **DEBUG** panel (debug/profile builds only; it is not compiled into
   release) shows: permission, service, state, fix and accuracy, speed, heading,
   warn distance, cached hazards, nearest hazard, the warned count, GPS mode,
   voice and the last error.
5. Tap **Create a test hazard 150 m ahead**. This places a local-only demo open
   manhole 150 m along your current heading; it is never uploaded. The list
   shows "1 hazard nearby". Walk or drive towards it to hear and see the
   warning. Tap **Remove test hazards** afterwards.

## 2. Simulated drive with a GPX file (Xcode, debug build on the phone)

`ios/RideTest.gpx` drives north about 770 m at about 40 km/h (one point per second),
starting at 23.7790, 90.4150 (Dhaka).

1. Open `ios/Runner.xcworkspace` in Xcode.
2. Drag `ios/RideTest.gpx` into the Runner project (uncheck "Copy items" and
   don't add it to any target).
3. Product › Scheme › Edit Scheme… › **Run** › **Options**: tick
   **Allow Location Simulation** and set **Default Location** to `RideTest`.
4. Select the iPhone and press Run (debug). While the app is running you can
   also switch routes under **Debug › Simulate Location**.
5. In the app: turn on Ride mode. Speed rises to about 40 km/h and the heading
   becomes 0° (north). Tap **Create a test hazard 150 m ahead**; a warning
   appears and is spoken about 100 m before the hazard.
6. When you are done, choose **Debug › Simulate Location › Don't Simulate
   Location** (or stop the run). The phone then returns to real GPS.

## 3. Automated tests

`flutter test test/ride_mode_screen_test.dart` uses a fake GPS
(`GeolocatorPlatform`). It covers: location services off, permission refused
and refused forever, starting with 0 hazards, weak GPS, foreground-only iOS
settings, and the debug test hazard, which triggers a warning on approach.
`test/ride_mode_test.dart` covers the warning engine itself.
