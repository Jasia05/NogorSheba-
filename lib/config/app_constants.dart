import '../models/hazard_model.dart';

// NogorSheba-র সব tunable threshold, cooldown ও distance এক জায়গায়।
// মান বদলালে পুরো অ্যাপে প্রভাব পড়বে।

// ─────────────── Detection ───────────────

// float32 মডেল: স্কোর মসৃণ (ধাপ নেই)। থ্রেশহোল্ড ৩৯টি ছবির ছোট টেস্ট সেটে বাছাই করা।
// float32 model: smooth scores. Thresholds chosen on a small 39-image test set.

/// লাইভ ড্যাশক্যামে একটি বক্স দেখানোর ন্যূনতম confidence (দুর্বল ডিটেকশন ম্লান বক্সে দেখায়)।
const double kDefaultConfidenceThreshold = 0.40;

/// ড্যাশক্যামের "Sensitivity" বাটন এই মানগুলোর মধ্যে ঘোরে।
const List<double> kSensitivityLevels = [0.30, 0.40, 0.50];

/// সিটিজেন রিপোর্টের ছবিতে "AI Verified" দেখানোর ন্যূনতম confidence।
const double kPhotoConfidenceThreshold = 0.40;

/// Non-Maximum Suppression-এ একই হ্যাজার্ডের ওভারল্যাপিং বক্স বাদ দেওয়ার IoU সীমা।
const double kNmsIouThreshold = 0.45;

/// প্রতি ফ্রেমে সর্বোচ্চ কয়টি বক্স দেখানো হবে।
const int kMaxDetectionsPerFrame = 5;

/// Letterbox padding-এর রং (YOLO ডিফল্ট ধূসর 114)।
const double kLetterboxPadValue = 114 / 255;

/// GPU/NNAPI কাজ না করলে CPU-তে কয়টি thread।
const int kCpuThreads = 4;

// ─────────────── Performance HUD ───────────────

/// প্রতি ফ্রেম inference-এর লক্ষ্য (ms)। ডিবাগ ওভারলেতে সবুজ/লাল দেখায়।
const int kTargetInferenceMs = 40;

/// FPS ও latency smoothing (exponential moving average-এর alpha)।
const double kHudSmoothing = 0.2;

/// ডিবাগ ওভারলের গড় latency কত ফ্রেমের উপর।
const int kLatencyAverageWindow = 30;

// ─────────────── Severity (দেখুন services/severity.dart) ───────────────

/// প্রতিটি হ্যাজার্ড টাইপের ভিত্তি স্কোর (1–5 স্কেলে)।
const Map<HazardType, double> kSeverityBaseScore = {
  HazardType.openManhole: 4.0,
  HazardType.severePothole: 3.5,
  HazardType.waterloggedRoad: 3.0,
  HazardType.roadCrack: 2.0,
};

/// বক্স ফ্রেমের এই অংশ (area) বা তার বেশি জুড়ে থাকলে size factor পূর্ণ (1.0)।
const double kSeverityFullSizeArea = 0.15;

/// বড় বক্স সর্বোচ্চ কত পয়েন্ট যোগ করে।
const double kSeveritySizeWeight = 1.0;

/// ফ্রেমের নিচে (গাড়ির কাছে) থাকা বক্স সর্বোচ্চ কত পয়েন্ট যোগ করে।
const double kSeverityProximityWeight = 0.5;

/// ছোট ও দূরের হ্যাজার্ডের জন্য ভিত্তি থেকে বাদ।
const double kSeverityDistantPenalty = 0.5;

// ─────────────── Confirmation & alerts ───────────────

/// শেষ এতগুলো প্রসেস করা ফ্রেমের মধ্যে…
const int kConfirmWindowFrames = 6;

/// …অন্তত এতগুলোতে একই টাইপ পাওয়া গেলে হ্যাজার্ড "confirmed"।
const int kConfirmMinHits = 4;

/// অ্যালার্ট ও রিপোর্ট সেভের জন্য ন্যূনতম confidence। এর নিচের ডিটেকশনের বক্স
/// (Sensitivity স্লাইডারের মান পর্যন্ত) শুধু দেখানো হয়, confirm/অ্যালার্ট/সেভ হয় না।
/// টেস্ট সেটে: 0.60-এ ঠিক ক্লাসের ৫/১১ ধরা, ভুল ক্লাস ১, ভুল অ্যালার্ম ১/২৮
/// (0.50-এ ভুল ক্লাস ৩ ও ভুল অ্যালার্ম ২; 0.65-এ 0.61-এর বন্যা হারায়)।
const double kAlertConfidenceThreshold = 0.60;

/// ড্যাশক্যাম sanity filter: বক্সের কেন্দ্র ফ্রেমের উপরের এই অংশে হলে (আকাশ/ভবন) বাদ।
const double kIgnoreTopFraction = 0.30;

/// ড্যাশক্যাম sanity filter: ফ্রেমের এই অংশের বেশি জুড়ে থাকা বক্স বাদ।
const double kMaxBoxAreaFraction = 0.70;

/// এই severity বা বেশি হলে (অথবা Open Manhole হলে) শব্দ + কম্পন + ভয়েস অ্যালার্ট।
const int kHighRiskSeverity = 4;

/// একই টাইপের অডিও অ্যালার্ট আবার বাজার আগে ন্যূনতম বিরতি।
const Duration kAlertCooldown = Duration(seconds: 8);

/// ভয়েস সতর্কতা ("Open manhole ahead") চালু/বন্ধ।
const bool kSpokenAlertsEnabled = true;

/// ভয়েস সতর্কতার locale। বাংলা ভয়েস ফোনে ইনস্টল না থাকলে ইংরেজিতে ফিরে যায়।
const String kBanglaVoiceLocale = "bn-BD";
const String kEnglishVoiceLocale = "en-US";

/// ভয়েসের গতি (0.0–1.0)।
const double kSpeechRate = 0.5;

/// কম্পন প্যাটার্ন (ms): বিরতি, কম্পন, বিরতি, কম্পন…
const List<int> kAlertVibrationPattern = [0, 400, 150, 400];

// ─────────────── Saving & duplicate prevention ───────────────

/// একই টাইপের রিপোর্ট এই দূরত্বের মধ্যে থাকলে নতুন রিপোর্ট না করে merge।
const double kDuplicateRadiusMeters = 20;

/// …এবং আগের রিপোর্টটি শেষ এই সময়ের মধ্যে দেখা গেলে।
const Duration kDuplicateWindow = Duration(hours: 24);

/// ড্যাশক্যাম: একই টাইপ আবার "Recent detections"-এ রাখার আগে ন্যূনতম বিরতি।
/// (ড্যাশক্যাম কখনো নিজে রিপোর্ট বানায় না।)
const Duration kRecentDetectionCooldown = Duration(seconds: 30);

/// "Recent detections" কতদিন রাখা হবে।
const Duration kRecentDetectionRetention = Duration(days: 7);

/// এর বেশি গতিতে (km/h) "Report this" লুকানো — চালক যেন গাড়ি চালানোর সময় স্ক্রিন না ছোঁন।
const double kDrivingSpeedKmh = 10;

/// এর চেয়ে পুরোনো GPS fix দিয়ে ড্যাশক্যাম রিপোর্ট সেভ হবে না।
const Duration kMaxGpsFixAge = Duration(seconds: 10);

/// এর চেয়ে কম নির্ভুল (মিটার) GPS fix দিয়ে ড্যাশক্যাম রিপোর্ট সেভ হবে না।
const double kMaxGpsAccuracyMeters = 50;

/// সংরক্ষিত সব হ্যাজার্ড ছবির (ড্যাশক্যাম, সিটিজেন, মেরামতের প্রমাণ)
/// সর্বোচ্চ লম্বা দিক (px) ও JPEG quality।
const int kPhotoMaxSide = 1280;
const int kPhotoJpegQuality = 80;

/// "Saved/Merged" নোটিশ কতক্ষণ দেখাবে।
const Duration kSaveNoticeDuration = Duration(seconds: 3);

// ─────────────── Sync ───────────────

/// নতুন রিপোর্ট/পরিবর্তনের কতক্ষণ পরে স্বয়ংক্রিয় sync (একসাথে কয়েকটা পাঠাতে)।
const Duration kSyncDebounce = Duration(seconds: 3);

/// প্রতিটি সার্ভার অনুরোধের সর্বোচ্চ অপেক্ষা।
const Duration kSyncRequestTimeout = Duration(seconds: 20);

/// ব্যর্থ হলে আবার চেষ্টা: base, 2×base, 4×base… সর্বোচ্চ max পর্যন্ত।
const Duration kSyncRetryBase = Duration(seconds: 30);
const Duration kSyncRetryMax = Duration(minutes: 15);

/// সার্ভার থেকে এক পাতায় কয়টি রিপোর্ট নামানো হবে।
const int kSyncPullPageSize = 500;

// ─────────────── Model runtime ───────────────

/// মডেলটি int8 quantized কি না। এখন float32 মডেল, তাই false: iOS-এ আগে Metal (GPU),
/// ব্যর্থ হলে CPU ×4 + XNNPACK, তারপর সাধারণ CPU। int8 মডেলে ফিরলে true করুন।
const bool kModelIsInt8Quantized = false;

/// একটি ফ্রেমের ডিটেকশনের সর্বোচ্চ অপেক্ষা; এর বেশি হলে ফ্রেমটি বাদ দিয়ে পরেরটা।
const Duration kDetectTimeout = Duration(seconds: 5);

// ─────────────── Model debugging ───────────────

/// Self-test-এর জন্য বান্ডেল করা পরিচিত গর্তের ছবি (CC0, assets/test/ATTRIBUTION.txt)।
const String kSelfTestImageAsset = 'assets/test/pothole_test.jpg';

/// Self-test ও tools/compare_inference.py-র ডিফল্ট threshold (একই রাখুন)।
const double kSelfTestThreshold = 0.25;

// ─────────────── Unusable-frame gate ───────────────
// পুরোনো মডেল কালো/সাদা ফ্রেমে ভুল "Severe Pothole" দিত; নতুন মডেল দেয় না (0.00)।
// এখন এই গেট মূলত লেন্স ঢাকা থাকলে inference বন্ধ রেখে ব্যাটারি বাঁচায়।

/// গড় উজ্জ্বলতা (luma, 0..1) এর নিচে হলে "Too dark / camera covered"।
/// নতুন মডেল কালো/সাদা/ধূসর ফ্রেমে 0.00 দেয়, তাই এখন এটা মূলত ব্যাটারি বাঁচাতে;
/// কম আলোর রাতের রাস্তা যেন বাদ না পড়ে তাই 0.10 → 0.05।
const double kMinFrameBrightness = 0.05;

/// উজ্জ্বলতার standard deviation (0..1) এর নিচে হলে ফ্রেম প্রায় একরঙা (0.03 → 0.02)।
const double kMinFrameStdDev = 0.02;

// ─────────────── Detection display ───────────────

/// এর মধ্যে নতুন inference ফলাফল না এলে স্ক্রিনের বক্স মুছে যায়।
const Duration kStaleResultTimeout = Duration(seconds: 1);

/// হ্যাজার্ড আর confirmed না থাকলে সতর্কতা কার্ড এতক্ষণ পরে লুকায়।
const Duration kAlertCardHold = Duration(seconds: 3);

// ─────────────── Citizen report ───────────────

/// রিপোর্টে সংরক্ষিত মডেল সংস্করণ — মডেল বদলালে এটাও বদলান (রিট্রেনিংয়ের হিসাবের জন্য)।
const String kModelVersion = 'road_hazard_v2 · YOLOv8n float32 · 2026-10-19';

/// স্ক্রিনে দেখানোর ছোট নাম (kModelVersion বদলালে এটাও)।
const String kModelShortVersion = 'v2 · 2026-10-19';

/// রিপোর্ট জমা দিতে GPS অন্তত এতটা নির্ভুল (মিটার) হতে হবে।
const double kReportMaxGpsAccuracyMeters = 50;

/// "Wait for better GPS" সর্বোচ্চ কতক্ষণ চেষ্টা করবে।
const Duration kGpsImproveTimeout = Duration(seconds: 30);

/// অভিযোগের সর্বোচ্চ অক্ষর।
const int kComplaintMaxLength = 500;

/// Reverse-geocoding: অনুরোধের মাঝে ন্যূনতম বিরতি ও সর্বোচ্চ অপেক্ষা।
const Duration kGeocodeMinInterval = Duration(seconds: 1);
const Duration kGeocodeTimeout = Duration(seconds: 10);

// ─────────────── Anti-fake reports ───────────────

/// ছবি তোলার এতক্ষণ পরে আর জমা দেওয়া যাবে না (ঘটনাস্থলেই তোলা ছবি)।
const Duration kReportMaxPhotoAge = Duration(minutes: 10);

/// দুটি ছবির dHash-এ এত বা কম বিট আলাদা হলে "একই ছবি" ধরা হয়।
const int kDuplicatePhotoMaxBits = 6;

/// "আমিও দেখেছি / I see it too": ব্যবহারকারী রিপোর্টের এত মিটারের মধ্যে থাকতে হবে।
const double kSeeItTooRadiusMeters = 100;

/// "কাছের রিপোর্ট" তালিকায় কত মিটারের মধ্যের রিপোর্ট দেখানো হবে।
const double kNearbyReportsRadiusMeters = 1000;

/// একজন ব্যবহারকারী ২৪ ঘণ্টায় সর্বোচ্চ কয়টি রিপোর্ট জমা দিতে পারবেন
/// (firestore.rules-এও একই সংখ্যা — বদলালে দুই জায়গায় বদলান)।
const int kMaxReportsPerDay = 10;

/// Firestore-এ ছবি blob হিসেবে থাকে (ডকুমেন্ট সীমা 1 MiB)। এর বড় হলে আবার ছোট করা হয়।
/// (firestore.rules-এও একই সীমা।)
const int kPhotoBlobMaxBytes = 900 * 1024;

/// Firestore-এ রাখা ছবির "URL": "fsphoto:{photos ডকুমেন্টের id}"।
const String kFirestorePhotoScheme = 'fsphoto:';

// ─────────────── Accountability ───────────────

/// মেরামতের প্রমাণের ছবি রিপোর্টের এত মিটারের মধ্যে তুলতে হবে।
const double kRepairProofMaxDistanceMeters = 50;

/// রিপোর্টকারী এতদিনের মধ্যে "সত্যিই ঠিক হয়েছে?" উত্তর না দিলে "ঠিক হয়েছে" ধরা হয়
/// (firestore.rules-এও ৭ দিন)।
const Duration kFixVerdictWindow = Duration(days: 7);

/// স্কোরকার্ডে কয়টি সবচেয়ে পুরোনো খোলা অভিযোগ দেখানো হবে।
const int kOldestOpenShown = 5;

// ─────────────── AI transparency ───────────────

/// ট্রেনিংয়ের মেট্রিক্স (tools/metrics_to_json.py দিয়ে তৈরি)।
const String kModelMetricsAsset = 'assets/models/model_metrics.json';

/// "About the AI" স্ক্রিনে "Measure now" কতবার মডেল চালাবে।
const int kQuickBenchmarkRuns = 20;

// ─────────────── Ride mode ("Hazard ahead" GPS alerts) ───────────────

/// সতর্ক করার দূরত্ব = গতি × এত সেকেন্ড (গতি বাড়লে আগে সতর্ক), নিচের সীমার মধ্যে।
const double kRideAlertLeadSeconds = 12;
const double kRideAlertMinMeters = 100;
const double kRideAlertMaxMeters = 250;

/// চলার দিকের ± এত ডিগ্রির মধ্যে থাকলে হ্যাজার্ড "সামনে"।
const double kRideAheadHalfAngle = 35;

/// দিক জানা না থাকলে (থেমে আছেন) শুধু এত কাছের হ্যাজার্ডে সতর্কতা।
const double kRideNearMeters = 30;

/// "সামনের হ্যাজার্ড" তালিকা: কত দূর পর্যন্ত, দিকের ± কত ডিগ্রি, কয়টি।
const double kRideUpcomingMeters = 1000;
const double kRideUpcomingHalfAngle = 60;
const int kRideUpcomingShown = 5;

/// এর কম গতিতে (m/s) GPS-এর দিক অবিশ্বস্ত; নিজের সরে যাওয়া থেকে দিক হিসাব।
const double kRideMinSpeedForCourse = 2;

/// দিক হিসাবের জন্য অন্তত এতটা সরতে হবে (মিটার)।
const double kRideHeadingMinMove = 8;

/// এতক্ষণ এর কম গতিতে (m/s) থাকলে "থেমে আছেন" — GPS কম ঘন ঘন (ব্যাটারি বাঁচাতে)।
const double kRideStationarySpeed = 1;
const Duration kRideStationaryAfter = Duration(seconds: 20);

/// GPS: চলার সময় ও থামা অবস্থায় কত মিটার সরলে নতুন আপডেট।
const int kRideMovingDistanceFilter = 5;
const int kRideStationaryDistanceFilter = 20;

// ─────────────── Notifications ───────────────

/// "আমার কাছের রিপোর্ট" নোটিফিকেশন: শেষ জানা অবস্থান থেকে এত মিটারের মধ্যে।
const double kNearbyNotifyMeters = 500;

/// অ্যাপ খোলা থাকলে এতক্ষণ পরপর sync (অন্যদের পরিবর্তন জানতে)।
const Duration kSyncPeriodic = Duration(minutes: 10);

// ─────────────── Privacy ───────────────

/// মুখ/নম্বর প্লেটের বক্স চারদিকে এতটা (বক্সের অনুপাতে) বাড়িয়ে ঝাপসা করা হয়।
const double kBlurPadding = 0.2;

/// মোজাইক: ঝাপসা জায়গার লম্বা দিক এতগুলো ব্লকে ভাগ (কম = বেশি ঝাপসা)।
const int kBlurBlocks = 8;

/// ছবির ছোট দিকের এই অংশের চেয়ে ছোট মুখও খোঁজা হয় (দূরের পথচারী)।
const double kMinFaceSize = 0.04;

/// হাতে একবার ট্যাপ করলে কত বড় বক্স (ছবির অনুপাতে)।
const double kTapBlurSize = 0.15;
