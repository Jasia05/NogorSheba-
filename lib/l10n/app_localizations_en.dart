// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'NogorSheba';

  @override
  String get typeSeverePothole => 'Severe Pothole';

  @override
  String get typeOpenManhole => 'Open Manhole';

  @override
  String get typeWaterlogging => 'Waterlogging';

  @override
  String get typeRoadCrack => 'Road Crack';

  @override
  String get typeUnknown => 'Unknown (manual review)';

  @override
  String get statusPendingOfficer => 'Pending / Under Review';

  @override
  String get statusInProgressOfficer =>
      'Work Order Assigned / Repair In Progress';

  @override
  String get statusRepairedOfficer => 'Repaired / Resolved';

  @override
  String get statusPendingShort => 'Pending';

  @override
  String get statusInProgressShort => 'In Progress';

  @override
  String get statusRepairedShort => 'Repaired';

  @override
  String get statusPendingCitizen => 'Waiting for review';

  @override
  String get statusInProgressCitizen => 'Repair In Progress';

  @override
  String get statusRepairedCitizen => 'Resolved';

  @override
  String get sevUnrated => 'Unrated';

  @override
  String get sevVeryLow => 'Very low';

  @override
  String get sevLow => 'Low';

  @override
  String get sevMedium => 'Medium';

  @override
  String get sevHigh => 'High';

  @override
  String get sevCritical => 'Critical';

  @override
  String get sevNotRated => 'Not rated — an officer will set it';

  @override
  String sevBase(String type, String base) {
    return '$type (base $base)';
  }

  @override
  String sevCovers(String pct, String pts) {
    return 'covers $pct% of the photo (+$pts)';
  }

  @override
  String sevClose(String pts) {
    return 'close to the camera (+$pts)';
  }

  @override
  String get sevFar => 'far from the camera (+0)';

  @override
  String get authorityDncc => 'Dhaka North City Corporation (DNCC)';

  @override
  String get authorityDscc => 'Dhaka South City Corporation (DSCC)';

  @override
  String get authorityCcc => 'Chittagong City Corporation (CCC)';

  @override
  String get authorityRhd => 'Roads and Highways Department (RHD)';

  @override
  String get integrityTakeOnSite => 'Take the photo with the camera on site.';

  @override
  String integrityPhotoOld(String age, String max) {
    return 'The photo is $age min old — reports need a photo taken in the last $max min. Retake it on site.';
  }

  @override
  String get integrityPhotoFuture =>
      'The photo time is in the future — check the phone\'s clock.';

  @override
  String get gpsUnknown => 'GPS accuracy unknown — wait for a GPS fix.';

  @override
  String gpsTooWeak(String acc, String max) {
    return 'GPS is ±$acc m — need ≤ $max m.';
  }

  @override
  String duplicatePhoto(String id) {
    return 'This photo was already used for report $id. Take a new photo of the hazard.';
  }

  @override
  String dailyLimit(String max) {
    return 'Daily limit reached: $max reports per 24 hours. Try again later.';
  }

  @override
  String get seeLoginFirst => 'Log in first.';

  @override
  String get seeOnlyOpen => 'Only open reports can be confirmed.';

  @override
  String get seeOwnReport => 'You reported this hazard yourself.';

  @override
  String get seeAlreadyConfirmed => 'You already confirmed this.';

  @override
  String get waitingForGps => 'Waiting for GPS…';

  @override
  String seeTooFar(String d, String max) {
    return 'You are $d m away — go within $max m to confirm.';
  }

  @override
  String get evSubmitted => 'Reported';

  @override
  String get evAccepted => 'Accepted by the city';

  @override
  String get evSentBack => 'Sent back to review';

  @override
  String get evRepaired => 'Marked repaired';

  @override
  String get evReopened => 'Reporter says not fixed — reopened';

  @override
  String get evFixConfirmed => 'Reporter confirmed the fix';

  @override
  String get proofTakePhoto => 'Take an after-repair photo on site.';

  @override
  String get proofNoGps => 'No GPS for the photo — wait for GPS and retake.';

  @override
  String proofTooFar(String d, String max) {
    return 'You are $d m from the reported spot — the proof photo must be taken within $max m.';
  }

  @override
  String get weakCracks =>
      'Road cracks are often missed — thin cracks are hard to see at 416 px.';

  @override
  String get weakCurtains =>
      'Curtains, dark cloth or shiny floors can look like water.';

  @override
  String get weakNight =>
      'Night, rain on the lens and motion blur lower accuracy.';

  @override
  String get weakTypes =>
      'Only 4 hazard types are known; anything else is “no hazard”.';

  @override
  String get weakTestSet =>
      'Our own small test set (39 photos, alert threshold 60%): 5 of 11 hazards found with the right type, 1 wrong type, 1 false alarm on 28 hazard-free photos.';

  @override
  String get syncTimeout => 'Server didn\'t respond — will retry';

  @override
  String get syncDenied => 'Server rejected the change (permission denied)';

  @override
  String get syncNoConnection => 'No connection to the server — will retry';

  @override
  String get syncNotMine => 'Report belongs to another account';

  @override
  String syncVerdictRefused(String id, String days) {
    return 'Server refused your answer for $id (the $days-day window ended or it was already answered).';
  }

  @override
  String syncWitnessRefused(String id) {
    return 'Server refused your “I see it too” for $id (already confirmed, too far away, or the report is closed).';
  }

  @override
  String syncDailyLimit(String max) {
    return 'Server refused the report: daily limit of $max reports per 24 h reached, or a required field is missing.';
  }

  @override
  String authInvalidAuthority(String value) {
    return 'Officer record has an invalid authority “$value”. Ask your administrator to fix it.';
  }

  @override
  String authOfficerDefaultName(String authority) {
    return '$authority Officer';
  }

  @override
  String get authInvalidCredentials =>
      'Invalid email or password. New here? Sign up first.';

  @override
  String get authEmailInUse => 'An account already exists. Please log in.';

  @override
  String get authWeakPassword =>
      'Password is too weak — use at least 6 characters.';

  @override
  String get authDisabled => 'This account has been disabled.';

  @override
  String get authTooMany => 'Too many attempts. Try again in a few minutes.';

  @override
  String get authNoInternet =>
      'No internet connection. Logging in the first time needs internet.';

  @override
  String authFailedCode(String code) {
    return 'Sign-in failed ($code).';
  }

  @override
  String authVerifyFailed(String code) {
    return 'Couldn\'t verify the account ($code).';
  }

  @override
  String get authUnavailable =>
      'Online services aren\'t available right now. Tap “Try again”.';

  @override
  String get vEnterEmail => 'Enter your email';

  @override
  String get vValidEmail => 'Enter a valid email';

  @override
  String get vOfficialEmail => 'Enter your official email';

  @override
  String get vGovEmail => 'Use your official .gov.bd email';

  @override
  String get vPasswordShort => 'Password must be at least 6 characters';

  @override
  String get authUseOfficerTab =>
      'This is an official account — use the Municipality Officer tab.';

  @override
  String get defaultCitizenName => 'Citizen';

  @override
  String get authNotOfficer =>
      'This account is not registered as a municipality officer.';

  @override
  String authNotAuthorised(String authority) {
    return 'This account is not authorised for $authority.';
  }

  @override
  String get modelCantRun => 'Model couldn\'t run on this device.';

  @override
  String modelLoadError(String error) {
    return 'Model load error: $error';
  }

  @override
  String get obSkipLanguage => 'Language';

  @override
  String get obPage1Title => 'Report road hazards';

  @override
  String get obPage1Body =>
      'Photograph potholes, open manholes, waterlogging and cracks. The report goes straight to your city corporation, and you can follow the repair until it is fixed.';

  @override
  String get obPage2Title => 'How reporting works';

  @override
  String get obPage2Body =>
      '1. Take a photo on site — camera only.\n2. The AI on your phone suggests the type and severity.\n3. Your GPS fills in the address and the right city corporation.\n4. An officer reviews it; accepted hazards appear on the map.\n5. When it is repaired, you confirm whether it is really fixed.';

  @override
  String get obPage3Title => 'The dashcam only warns';

  @override
  String get obPage3Body =>
      'While you drive, the dashcam and Ride mode warn you about hazards ahead. They never send a report on their own — you decide, by tapping “Report this” once you have stopped safely.';

  @override
  String get obPage4Title => 'Your privacy';

  @override
  String get obPage4Body =>
      'When you report, we collect the photo, its GPS location, your complaint text and your account email.\n\nCity corporation officers see your reports so they can fix them. Accepted hazards appear on the public map without your name.\n\nThe AI runs on your phone; photos are not used to train it unless you agree. You can delete your reports and your account at any time.';

  @override
  String get obConsent => 'I understand and agree';

  @override
  String get obNext => 'Next';

  @override
  String get obBack => 'Back';

  @override
  String get obStart => 'Get started';

  @override
  String get obConsentNeeded =>
      'Please tick “I understand and agree” to continue.';

  @override
  String obPageOf(String n, String total) {
    return 'Page $n of $total';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get langSystem => 'Phone language';

  @override
  String get langBangla => 'বাংলা';

  @override
  String get langEnglish => 'English';

  @override
  String get settingsLanguageNote =>
      'Voice warnings use the same language (English if no Bangla voice is installed).';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get notifyMine => 'My reports';

  @override
  String get notifyMineSub =>
      'When one of my reports is accepted, repaired or reopened';

  @override
  String get notifyNearby => 'Reports near me';

  @override
  String get notifyNearbySub =>
      'When a hazard near me is confirmed by others or repaired';

  @override
  String get notifyNote =>
      'Notifications appear when the app syncs (while it is open or next time you open it). No server is used.';

  @override
  String get settingsAbout => 'About';

  @override
  String get aboutAiTitle => 'About the AI';

  @override
  String get replayIntro => 'Show the introduction again';

  @override
  String get credits => 'About & credits';

  @override
  String get notifChannel => 'Report updates';

  @override
  String get notifChannelDesc =>
      'Status changes of your reports and hazards near you';

  @override
  String get notifAcceptedTitle => 'Your report was accepted';

  @override
  String notifAcceptedBody(String type, String place, String authority) {
    return '$type at $place — $authority will repair it.';
  }

  @override
  String get notifRepairedTitle => 'Marked repaired — is it really fixed?';

  @override
  String notifRepairedBody(String type, String place, String days) {
    return '$type at $place. Tap to answer within $days days.';
  }

  @override
  String get notifSentBackTitle => 'Your report was sent back for review';

  @override
  String notifReportBody(String type, String place) {
    return '$type at $place';
  }

  @override
  String get notifNearbyRepairedTitle => 'A hazard near you was repaired';

  @override
  String get notifNearbyConfirmedTitle => 'A hazard near you was confirmed';

  @override
  String notifNearbyConfirmedBody(String type, String place, String n) {
    return '$type at $place — now confirmed by $n people.';
  }

  @override
  String get syncUnavailable =>
      'Sync unavailable — reports are saved on this phone';

  @override
  String syncCounts(String pending, String synced) {
    return '$pending pending · $synced synced';
  }

  @override
  String syncFailedCount(String n) {
    return '$n failed';
  }

  @override
  String get syncOnline => 'Online';

  @override
  String get syncOffline => 'Offline';

  @override
  String syncLastSync(String time) {
    return 'Last sync $time';
  }

  @override
  String get syncNever => 'never';

  @override
  String get syncComplete => 'Sync complete';

  @override
  String get syncFailedRetry => 'Sync failed — will retry';

  @override
  String get syncNow => 'Sync now';

  @override
  String syncNowPending(String n) {
    return 'Sync now ($n pending)';
  }

  @override
  String syncOfflinePending(String n) {
    return 'Offline — $n pending';
  }

  @override
  String get syncStatusSynced => 'Synced';

  @override
  String get syncStatusWaiting => 'Waiting to sync';

  @override
  String bannerOffline(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Offline — $n reports waiting to send',
      one: 'Offline — 1 report waiting to send',
      zero: 'Offline — everything is saved on this phone',
    );
    return '$_temp0';
  }

  @override
  String bannerSending(String n) {
    return 'Sending $n reports…';
  }

  @override
  String bannerWaiting(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n reports waiting to send',
      one: '1 report waiting to send',
    );
    return '$_temp0';
  }

  @override
  String get navHome => 'Home';

  @override
  String get navDashcam => 'Dashcam';

  @override
  String get navMap => 'Map';

  @override
  String get navReport => 'Report';

  @override
  String get navMyReports => 'My Reports';

  @override
  String get logOut => 'Log out';

  @override
  String homeGreeting(String name) {
    return 'Hi, $name 👋';
  }

  @override
  String get homeAiTitle => 'On-device AI';

  @override
  String get homeAiReady => 'Ready — hazard detection works offline.';

  @override
  String get homeAiLoading => 'Loading the model…';

  @override
  String get homeAiFailed => 'The model didn\'t load — see About the AI.';

  @override
  String get homeDashcam => 'Start live dashcam';

  @override
  String get homeReport => 'Take photo & report to the city';

  @override
  String homeRecent(String n) {
    return 'Recent detections ($n)';
  }

  @override
  String get homeNearby => 'Reports near me';

  @override
  String get homeScorecard => 'City scorecard';

  @override
  String get homeStatsTitle => 'Your activity';

  @override
  String get homeStatMyReports => 'Reports you made';

  @override
  String get homeStatFixed => 'Of them repaired';

  @override
  String get homeStatInference => 'AI speed on this phone';

  @override
  String msValue(String ms) {
    return '$ms ms';
  }

  @override
  String get rideTitle => 'Ride mode';

  @override
  String get rideToggleSub =>
      'Voice warnings for hazards ahead — no camera needed, works offline.';

  @override
  String get authTagline => 'Safer roads, together.';

  @override
  String get authTabCitizen => 'Citizen / General User';

  @override
  String get authTabOfficer => 'Municipality Officer';

  @override
  String get authCreateCitizen => 'Create Citizen Account';

  @override
  String get authCitizenLogin => 'Citizen Login';

  @override
  String get fieldFullName => 'Full Name';

  @override
  String get fieldEmail => 'Email';

  @override
  String get fieldPassword => 'Password';

  @override
  String get signUp => 'SIGN UP';

  @override
  String get logIn => 'LOG IN';

  @override
  String get authHaveAccount => 'Already have an account? Log in';

  @override
  String get authNewUser => 'New user? Create an account';

  @override
  String get authSignupNeedsNet =>
      'Signing up needs internet. After that, detection and reporting work offline.';

  @override
  String get authLoginNeedsNet =>
      'Logging in needs internet the first time on this phone.';

  @override
  String get authOfficerLoginTitle => 'Municipality Authority Login';

  @override
  String get fieldAuthority => 'Municipality Authority';

  @override
  String get vSelectAuthority => 'Select your authority';

  @override
  String get fieldOfficialEmail => 'Official Email';

  @override
  String get officerLoginButton => 'LOG IN TO OFFICER DASHBOARD';

  @override
  String get officerAccountsNote =>
      'Officer accounts are created by your city corporation\'s administrator. Contact them if you can\'t log in.';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get myReportsTitle => 'My Submitted Reports';

  @override
  String myReportsSummary(int count, String resolved, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n reports',
      one: '1 report',
    );
    return '$_temp0 · $resolved resolved';
  }

  @override
  String get myReportsSearchHint =>
      'Search by report ID, hazard type, or location';

  @override
  String get myReportsFilterAll => 'All';

  @override
  String get myReportsNoResults =>
      'No reports match your search or status filter.';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get myReportsEmpty => 'You haven\'t reported any hazards yet.';

  @override
  String get justSubmitted => '✓ Just submitted';

  @override
  String reopenedYouSaid(String n) {
    return 'Reopened ×$n — you said it wasn\'t fixed';
  }

  @override
  String estimatedCompletion(String date) {
    return 'Estimated completion: $date';
  }

  @override
  String resolvedOnThanks(String date) {
    return 'Resolved on $date. Thank you for reporting!';
  }

  @override
  String get gettingGps => 'Getting your GPS…';

  @override
  String waitingForGpsAcc(String acc) {
    return 'Waiting for GPS (±$acc m)…';
  }

  @override
  String get locationUnavailable =>
      'Couldn\'t get your location — turn on Location.';

  @override
  String get seeSent => 'Thanks — your confirmation was sent.';

  @override
  String get seeSaved => 'Thanks — saved, it will be sent when you\'re online.';

  @override
  String get reportDetailsTitle => 'Report details';

  @override
  String get reportNotFound => 'Report not found';

  @override
  String get correctedByOfficer => 'Type/severity corrected by an officer';

  @override
  String reportedAt(String date) {
    return 'Reported $date';
  }

  @override
  String severityLine(String sev, String level) {
    return 'Severity $sev/5 · $level';
  }

  @override
  String get noOneConfirmed => 'No one else has confirmed yet';

  @override
  String seenByOthers(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Seen by $n other people',
      one: 'Seen by 1 other person',
    );
    return '$_temp0';
  }

  @override
  String get youConfirmed => 'You confirmed this';

  @override
  String get seeItTooButton => 'I see it too';

  @override
  String get thankYou => 'Thank you!';

  @override
  String seeHint(String m) {
    return 'Stand within $m m of the hazard. Your GPS is recorded.';
  }

  @override
  String get refreshLocation => 'Refresh location';

  @override
  String get nearbyNoLocation =>
      'Couldn\'t get your location. Turn on Location and tap ⌖.';

  @override
  String nearbyEmpty(String m) {
    return 'No open reports within $m m.';
  }

  @override
  String metersAway(String m) {
    return '$m m away';
  }

  @override
  String get youCanConfirm => 'You can confirm this';

  @override
  String get scorecardIntro =>
      'How each city corporation handles citizen reports, based on the reports synced to this phone.';

  @override
  String get mAvgDays => 'Avg days to repair';

  @override
  String get mReopened => 'Reopened';

  @override
  String get mFixesHeld => 'Fixes that held';

  @override
  String get mOpenRepaired => 'Open / Repaired';

  @override
  String get oldestOpen => 'Oldest open complaints';

  @override
  String get noneParty => 'None 🎉';

  @override
  String daysShort(String n) {
    return '$n d';
  }

  @override
  String get accountabilityTitle => 'Accountability';

  @override
  String get allCities => 'All cities';

  @override
  String fixedInDays(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Fixed in $n days',
      one: 'Fixed in 1 day',
    );
    return '$_temp0';
  }

  @override
  String openForDays(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Open for $n days',
      one: 'Open for 1 day',
    );
    return '$_temp0';
  }

  @override
  String reopenedTimes(String n) {
    return '🔁 Reopened ×$n';
  }

  @override
  String autoConfirmed(String days) {
    return 'No objection within $days days — counted as fixed.';
  }

  @override
  String get beforeLabel => 'Before';

  @override
  String get afterLabel => 'After';

  @override
  String get reopenedSnack => 'Reopened — the city will see it is not fixed.';

  @override
  String get fixQuestion => 'Is it really fixed?';

  @override
  String fixQuestionBody(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'The city marked this repaired. If you don\'t answer within $n days, it counts as fixed.',
      one:
          'The city marked this repaired. If you don\'t answer within 1 day, it counts as fixed.',
    );
    return '$_temp0';
  }

  @override
  String get thanksConfirming => 'Thanks for confirming!';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String cameraError(String error) {
    return 'Camera error: $error';
  }

  @override
  String get notFixedTitle => 'Not fixed?';

  @override
  String get notFixedHint => 'What is still wrong? (optional)';

  @override
  String get addPhotoOptional => 'Add a photo (optional)';

  @override
  String get retakePhoto => 'Retake photo';

  @override
  String get cancel => 'Cancel';

  @override
  String get reopen => 'Reopen';

  @override
  String get unknownModel => 'unknown model';

  @override
  String get aiNoHazard => 'AI: no hazard found';

  @override
  String aiConfidence(String pct) {
    return 'AI confidence $pct%';
  }

  @override
  String modelLabel(String v) {
    return 'model $v';
  }

  @override
  String aiVerified(String pct) {
    return 'AI Verified $pct%';
  }

  @override
  String get manualReview => 'Manual review';

  @override
  String severityOutOf(String n) {
    return '$n/5';
  }

  @override
  String get creditBoundaryTitle => 'City corporation boundaries';

  @override
  String get creditBoundaryText =>
      'Bangladesh – Subnational Administrative Boundaries (COD-AB v03, valid 2023-05-21) by OCHA and the Bangladesh Bureau of Statistics (BBS), via the Humanitarian Data Exchange. Licence: CC BY-IGO 3.0. Simplified (~20 m) for offline use in the app.';

  @override
  String get creditMapTitle => 'Map data and tiles';

  @override
  String get creditMapText =>
      '© OpenStreetMap contributors. Map data available under the Open Database Licence (ODbL).';

  @override
  String get creditModelTitle => 'Hazard detection model';

  @override
  String creditModelText(String version) {
    return 'Trained with Ultralytics YOLOv8 ($version). Ultralytics is licensed under AGPL-3.0.';
  }

  @override
  String get creditPhotoTitle => 'Self-test photo';

  @override
  String get creditPhotoText =>
      '“Potholes in Bengaluru road” by Mallikarjunasj, Wikimedia Commons, CC0 1.0.';

  @override
  String get modelNotLoaded => 'model not loaded';

  @override
  String get aiOfficerChecksTitle => 'An officer always checks';

  @override
  String get aiOfficerChecksBody =>
      'The AI only suggests the hazard type and severity. Every report is reviewed by a city officer, who can correct it, before it appears on the public map.';

  @override
  String get aiModelTitle => 'The model';

  @override
  String get aiRowType => 'Type';

  @override
  String get aiTypeValue => 'YOLOv8n object detector';

  @override
  String get aiRowPrecision => 'Precision';

  @override
  String get aiInt8 => 'int8 (quantized)';

  @override
  String get aiRowInput => 'Input size';

  @override
  String aiInputValue(String n) {
    return '$n × $n px';
  }

  @override
  String get aiRowVersion => 'Version';

  @override
  String get aiRowClasses => 'Classes';

  @override
  String get aiRowRunsOn => 'Runs on';

  @override
  String aiRunsOnValue(String delegate) {
    return 'This phone only ($delegate) — no photo is sent anywhere for AI';
  }

  @override
  String get aiRowVerified => 'Shown as “AI Verified”';

  @override
  String aiVerifiedValue(String pct) {
    return '≥ $pct% confidence';
  }

  @override
  String get aiRowDashcam => 'Dashcam alert';

  @override
  String aiDashcamValue(String pct, String hits, String frames) {
    return '≥ $pct% in $hits of $frames frames';
  }

  @override
  String get aiWeaknessesTitle => 'Known weaknesses';

  @override
  String get aiSpeedTitle => 'Speed on this phone';

  @override
  String get aiNotMeasured =>
      'Not measured yet in this session — tap Measure now, or use the dashcam.';

  @override
  String get aiAverage => 'Average';

  @override
  String get aiP95 => '95th percentile';

  @override
  String get aiFastSlow => 'Fastest / slowest';

  @override
  String get aiFps => '≈ frames per second';

  @override
  String get aiMeasuredOn => 'Measured on';

  @override
  String aiLastInferences(String n) {
    return 'last $n inferences';
  }

  @override
  String aiCouldntMeasure(String error) {
    return 'Couldn\'t measure: $error';
  }

  @override
  String get aiMeasuring => 'Measuring…';

  @override
  String aiMeasureNow(String n) {
    return 'Measure now ($n runs)';
  }

  @override
  String get aiAccuracyTitle => 'Accuracy in training';

  @override
  String get aiTrainingMissing =>
      'Training numbers not added yet. They will appear here after tools/metrics_to_json.py is run on the training metrics.';

  @override
  String get aiColClass => 'Class';

  @override
  String get aiColPrecision => 'Precision';

  @override
  String get aiColRecall => 'Recall';

  @override
  String get aiAllClasses => 'All classes';

  @override
  String get aiPrecisionExplain =>
      'Precision: of the hazards the AI reports, how many are real. Recall: of the real hazards, how many it finds. Measured on the validation photos, not on Dhaka streets.';

  @override
  String aiSource(String source) {
    return 'Source: $source';
  }

  @override
  String get locationOffNotAllowed => 'Location is off or not allowed.';

  @override
  String gpsError(String error) {
    return 'GPS error: $error';
  }

  @override
  String get unmute => 'Unmute';

  @override
  String get muteVoice => 'Mute voice';

  @override
  String get endRide => 'End ride';

  @override
  String get kmh => 'km/h';

  @override
  String get gpsMoving => 'GPS: moving (precise)';

  @override
  String get gpsStopped => 'GPS: stopped (saving battery)';

  @override
  String plusMinusMeters(String m) {
    return '±$m m';
  }

  @override
  String rideExplain(String m) {
    return 'Warns about accepted hazards ahead within $m m at this speed — once per hazard per ride. Works offline.';
  }

  @override
  String severityShort(String n) {
    return 'Severity $n/5';
  }

  @override
  String get hazardsAhead => 'Hazards ahead';

  @override
  String noHazardsAhead(String m) {
    return 'No accepted hazards within $m m ahead.';
  }

  @override
  String metersShort(String m) {
    return '$m m';
  }

  @override
  String rideSavedCount(String saved, String warned) {
    return '$saved accepted hazards saved on this phone · $warned warned this ride';
  }

  @override
  String get batteryUnavailable => 'Battery level unavailable on this device.';

  @override
  String batteryLine(String start, String now, String mins, String rate) {
    return 'Battery $start% → $now% in $mins min · $rate';
  }

  @override
  String get batteryEstimating => 'estimating (needs 5 min)…';

  @override
  String batteryRate(String rate) {
    return '≈ $rate%/hour';
  }

  @override
  String batteryNote(String n) {
    return 'Screen on + GPS; GPS slows down when you stop ($n switches).';
  }

  @override
  String get recentNoPhoto =>
      'This detection has no photo — use Report to take one.';

  @override
  String get recentClearTitle => 'Clear all recent detections?';

  @override
  String get recentClearBody =>
      'They are only reminders — no reports are deleted.';

  @override
  String get clearAll => 'Clear all';

  @override
  String get recentTitle => 'Recent detections';

  @override
  String recentExplain(String days) {
    return 'Hazards the dashcam warned you about. These are NOT reports — nothing is sent until you tap “Report this” and submit. Items are deleted after $days days.';
  }

  @override
  String get recentEmpty => 'No recent detections';

  @override
  String get noGpsThen => 'No GPS at the time';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get reportThis => 'Report this';

  @override
  String get mapDefaultStart => 'Dhaka, Bangladesh';

  @override
  String get mapDefaultDest => 'Chittagong, Bangladesh';

  @override
  String get mapTitle => 'Safe route planner';

  @override
  String mapGpsPoint(String lat, String lng) {
    return 'GPS ($lat, $lng)';
  }

  @override
  String get mapStartHint => 'Start place (search)…';

  @override
  String get mapDestHint => 'Destination (search)…';

  @override
  String mapRouteSummary(String km, String min) {
    return '$km km  •  $min min';
  }

  @override
  String mapSafety(String pct) {
    return '🛡️ Safety: $pct%';
  }

  @override
  String mapCaution(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Caution: $n hazards on this route!',
      one: 'Caution: 1 hazard on this route!',
    );
    return '$_temp0';
  }

  @override
  String get mapSafe => 'Safe route: no accepted road hazards reported ahead.';

  @override
  String get logOutQuestion => 'Log out?';

  @override
  String get officerOverview => 'Officer Overview';

  @override
  String get complaintFeed => 'Complaint Feed';

  @override
  String get hazardHeatmap => 'Hazard Heatmap';

  @override
  String get tabOverview => 'Overview';

  @override
  String get tabComplaints => 'Complaints';

  @override
  String get tabHeatmap => 'Heatmap';

  @override
  String welcomeName(String name) {
    return 'Welcome, $name';
  }

  @override
  String get statTotal => 'Total Reported';

  @override
  String get statPending => 'Pending Inspections';

  @override
  String get statInProgress => 'In-Progress Repairs';

  @override
  String get statResolved => 'Resolved Hazards';

  @override
  String get activeByType => 'Active Hazards by Type';

  @override
  String get urgentPending => 'Urgent: High-Severity Pending';

  @override
  String get viewAll => 'View all';

  @override
  String get noUrgent => 'No urgent pending complaints. 🎉';

  @override
  String get sevFilterAll => 'All Severity';

  @override
  String get sevFilterCritical => 'Critical (5)';

  @override
  String get sevFilterHigh => 'High (4+)';

  @override
  String get sevFilterModerate => 'Moderate (3)';

  @override
  String get sevFilterLow => 'Low (1-2)';

  @override
  String get searchComplaints => 'Search by ID, street, ward or hazard type';

  @override
  String get sortPriority => 'Sort: Priority';

  @override
  String get sortNewest => 'Sort: Newest';

  @override
  String get allWards => 'All Zones/Wards';

  @override
  String get allStatus => 'All Status';

  @override
  String get clear => 'Clear';

  @override
  String showingCount(String shown, String total) {
    return 'Showing $shown of $total complaints';
  }

  @override
  String get noFilterMatch => 'No complaints match the filters.';

  @override
  String peopleConfirmed(String n) {
    return '👥 $n confirmed';
  }

  @override
  String get reusedPhoto => '⚠️ Reused photo';

  @override
  String cameraOpenFailed(String error) {
    return 'Couldn\'t open the camera: $error';
  }

  @override
  String gpsAccProgress(String m) {
    return 'GPS ±$m m…';
  }

  @override
  String get setTypeSeverityFirst => 'Set the hazard type and severity first.';

  @override
  String get setEstimatedDate => 'Please set an estimated completion date.';

  @override
  String get stillGettingGps => 'Still getting GPS for the photo…';

  @override
  String resolvedSnack(String id) {
    return '$id resolved — removed from the driver hazard map; the reporter will be asked to confirm.';
  }

  @override
  String updatedSnack(String id, String status) {
    return '$id updated to “$status”.';
  }

  @override
  String inspectionTitle(String id) {
    return 'Complaint Inspection • $id';
  }

  @override
  String get rowLocation => 'Location';

  @override
  String get rowGps => 'GPS';

  @override
  String get rowReported => 'Reported';

  @override
  String get rowJurisdiction => 'Jurisdiction';

  @override
  String get rowComplaint => 'Complaint';

  @override
  String get updateRepairStatus => 'Update Repair Status';

  @override
  String get saveStatusUpdate => 'SAVE STATUS UPDATE';

  @override
  String get aiManualReviewNote =>
      'No AI detection — sent for manual review. Set the type and severity below.';

  @override
  String aiSummaryLine(String type, String pct, String sev) {
    return 'AI: $type $pct% · severity $sev/5';
  }

  @override
  String aiDetectionsCount(String n) {
    return '$n detections';
  }

  @override
  String modelLine(String v) {
    return 'Model: $v';
  }

  @override
  String photoTakenLine(String time, String min) {
    return 'Photo taken $time (submitted $min min later)';
  }

  @override
  String gpsAccLine(String m) {
    return 'GPS ±$m m';
  }

  @override
  String witnessesLine(String n) {
    return '👥 $n people confirmed on site';
  }

  @override
  String mergedLine(String n) {
    return '$n duplicate report(s) merged';
  }

  @override
  String samePhotoLine(String id) {
    return '⚠️ Same photo as report $id — possible fake';
  }

  @override
  String get offlineCheckLine => 'Duplicate-photo check was offline only';

  @override
  String get hazardType => 'Hazard Type';

  @override
  String get selectType => 'Select type';

  @override
  String get severityWord => 'Severity';

  @override
  String get correctionNote =>
      'Will be saved as an officer correction (AI result is kept).';

  @override
  String correctedOn(String date) {
    return 'Corrected by an officer on $date';
  }

  @override
  String reopenedByReporter(String n) {
    return '🔁 Reopened ×$n by the reporter';
  }

  @override
  String lastAt(String date) {
    return 'last $date';
  }

  @override
  String get estimatedDate => 'Estimated Completion Date';

  @override
  String get tapToSelect => 'Tap to select';

  @override
  String get contractorNote => 'Contractor / Work Order Note';

  @override
  String get contractorHint => 'e.g. M/s Rahman Builders, WO-2291';

  @override
  String repairedAtLine(String date) {
    return 'Repaired $date';
  }

  @override
  String proofGpsLine(String m) {
    return 'proof GPS ±$m m';
  }

  @override
  String get retake => 'Retake';

  @override
  String proofRequired(String m) {
    return 'Required: after-repair photo taken on site (camera only, within $m m of the report).';
  }

  @override
  String get takeProofPhoto => 'Take proof photo';

  @override
  String proofOk(String time, String acc, String dist) {
    return '✓ Proof OK: $time · GPS ±$acc m, $dist m from the report';
  }

  @override
  String get proofExplain =>
      'The repair time is the time of the proof photo. Saving as Repaired removes this hazard from drivers\' map warnings; the reporter is asked to confirm the fix.';

  @override
  String get authAuto => 'auto-detected from your location';

  @override
  String get authFromAddress =>
      'from the address (outside the bundled boundaries)';

  @override
  String get authOutside => 'outside the city corporations';

  @override
  String photoMissing(String error) {
    return 'The captured photo is missing: $error';
  }

  @override
  String cantReadPhoto(String error) {
    return 'Couldn\'t read the photo: $error';
  }

  @override
  String aiFailed(String error) {
    return 'AI analysis failed: $error';
  }

  @override
  String aiFailedModel(String error) {
    return 'AI analysis failed: the model couldn\'t load ($error).';
  }

  @override
  String get aiFailedDecode =>
      'AI analysis failed: the photo couldn\'t be decoded.';

  @override
  String get photoTooDark => 'The photo is too dark or blank.';

  @override
  String get locationOffSettings =>
      'Location is off or not allowed. Turn on Location for NogorSheba in Settings to report.';

  @override
  String get noGpsFix =>
      'Couldn\'t get a GPS fix — move outdoors and tap “Wait for better GPS”.';

  @override
  String gpsOnly(String acc, String max) {
    return 'GPS is only ±$acc m (need ≤ $max m).';
  }

  @override
  String get boundariesNotLoaded =>
      'Boundaries not loaded — using approximate areas';

  @override
  String authorityFailed(String error) {
    return 'Couldn\'t determine the city corporation ($error)';
  }

  @override
  String get addressFailed => 'Couldn\'t get address, using coordinates';

  @override
  String get blockTakePhoto => 'Take a photo of the hazard first.';

  @override
  String get blockCheckingPhoto => 'Checking the photo…';

  @override
  String get blockAnalysing => 'Wait — the photo is still being analysed.';

  @override
  String get blockNoAiResult =>
      'No AI result — retake the photo, or tick “Send for manual review”.';

  @override
  String get blockNotAnalysed => 'The photo wasn\'t analysed — retake it.';

  @override
  String get blockLocationNeeded => 'Location is needed to report.';

  @override
  String blockWaitingGpsNeed(String acc, String max) {
    return 'Waiting for GPS (±$acc m, need ≤ $max m)…';
  }

  @override
  String blockGpsWeak(String acc, String max) {
    return 'GPS is ±$acc m — wait for better GPS (≤ $max m).';
  }

  @override
  String get blockAuthority =>
      'Still determining the authority from your location…';

  @override
  String get confirmReport => 'Confirm your report';

  @override
  String get sumType => 'Type';

  @override
  String get sumSeverity => 'Severity';

  @override
  String get sumAddress => 'Address';

  @override
  String get sumAuthority => 'Authority';

  @override
  String get sumComplaint => 'Complaint';

  @override
  String get noneDash => '— (none)';

  @override
  String get edit => 'Edit';

  @override
  String get submit => 'Submit';

  @override
  String get notLoggedIn => 'You\'re not logged in — log in again to report.';

  @override
  String ownDuplicate(String id) {
    return 'You already reported this hazard ($id).';
  }

  @override
  String get saveFailedTitle => 'Couldn\'t save the report';

  @override
  String errorDetail(String error) {
    return 'Error: $error';
  }

  @override
  String get savedNoSync => 'Saved on phone. (Online sync is not available.)';

  @override
  String get savedOffline =>
      'Saved on phone — will upload when you\'re online.';

  @override
  String uploadedTo(String authority) {
    return 'Uploaded to $authority.';
  }

  @override
  String uploadFailed(String error) {
    return 'Saved on phone, upload failed: $error (it will retry automatically).';
  }

  @override
  String get uploadFailedUnknown => 'not signed in to the server, or timed out';

  @override
  String mergedBody(String id, String n) {
    return 'This hazard was already reported nearby ($id). Your report was added as a confirmation — now confirmed by $n reports.';
  }

  @override
  String manualSentBody(String authority) {
    return 'Sent to $authority for manual review. An officer will set the hazard type and severity.';
  }

  @override
  String sentBody(String authority) {
    return 'Sent to $authority. Status: Waiting for review. It appears on the hazard map once an officer accepts it.';
  }

  @override
  String get notPersisted =>
      '⚠️ Couldn\'t confirm it was written to phone storage — keep the app open until it uploads.';

  @override
  String get reportSubmitted => 'Report submitted';

  @override
  String get viewInMyReports => 'View in My Reports';

  @override
  String get ok => 'OK';

  @override
  String get unknownManual => 'Unknown — manual review';

  @override
  String lookingUpAddress(String coords) {
    return '$coords (looking up address…)';
  }

  @override
  String get reportTitle => 'Report Road Hazard';

  @override
  String get reportIntro =>
      'Take a clear photo of the hazard on site — camera only, not from the gallery. The AI decides the type and severity; your location is added automatically.';

  @override
  String get takePhoto => 'Take photo';

  @override
  String photoValidFor(String time, String min) {
    return '📷 $time · valid for $min min';
  }

  @override
  String get analyzingPhoto => 'Analyzing photo…';

  @override
  String get hazardCategoryAi => 'Hazard Category (AI)';

  @override
  String hazardsFoundMostSevere(String n) {
    return '$n hazards found — the most severe is used.';
  }

  @override
  String get severityAi => 'Severity (AI)';

  @override
  String why(String text) {
    return 'Why: $text';
  }

  @override
  String get aiFailedTitle => 'AI analysis failed';

  @override
  String get noHazardDetected => 'No hazard detected';

  @override
  String get retakeOrManual =>
      'Retake the photo, or send it for manual review.';

  @override
  String get retakeCloser => 'Retake the photo closer and in good light.';

  @override
  String get sendManualReview => 'Send for manual review';

  @override
  String get manualReviewSub =>
      'An officer will check the photo and set the type and severity.';

  @override
  String get locationWord => 'Location';

  @override
  String get whereSeen => 'Where the hazard was seen';

  @override
  String yourLocationAcc(String acc) {
    return 'Your location · ±$acc m';
  }

  @override
  String get useCurrentLocation =>
      'GPS was weak then — use my current location';

  @override
  String waitBetterGps(String max) {
    return 'Wait for better GPS (need ≤ $max m)';
  }

  @override
  String get authorityWord => 'Authority';

  @override
  String get detectedFromLocation => 'Detected from your location…';

  @override
  String get complaintLabel => 'Complaint (optional, but it helps the officer)';

  @override
  String get complaintHint =>
      'Describe the problem — how long, who is affected…';

  @override
  String get submitting => 'Submitting…';

  @override
  String get reviewAndSubmit => 'REVIEW & SUBMIT';

  @override
  String savedToRecent(String type) {
    return '$type saved to Recent detections';
  }

  @override
  String get stopVehicleFirst =>
      'Stop the vehicle first — then report from Recent detections';

  @override
  String get couldntCapture => 'Couldn\'t capture a photo';

  @override
  String get reportSubmittedTick => '✓ Report submitted';

  @override
  String voiceAlertsLang(String lang) {
    return 'Voice alerts: $lang (this session)';
  }

  @override
  String get banglaVoiceMissing =>
      'Bangla voice isn\'t installed on this phone — using English. Install it in Settings › Text-to-speech.';

  @override
  String get modelFailedDetectionOff =>
      'AI model failed to load — detection is off';

  @override
  String get retry => 'Retry';

  @override
  String modelFailedShort(String error) {
    return 'Model failed: $error';
  }

  @override
  String get loadingModel => 'Loading model…';

  @override
  String get startingDashcam => 'Starting the dashcam…';

  @override
  String sensitivity(String pct) {
    return 'Sens $pct%';
  }

  @override
  String get stopToReport => 'Stop to report';

  @override
  String warningAhead(String type) {
    return 'WARNING: $type ahead!';
  }

  @override
  String dashcamCardDetail(String sev, String pct, String model) {
    return 'Severity $sev/5 • AI $pct% • model $model • Keep a safe distance';
  }

  @override
  String get savedReportWhenStop =>
      'Saved to Recent detections — report it when you stop';

  @override
  String get frameTooDark => 'Too dark / camera covered';

  @override
  String get frameUniform => 'View too uniform / camera covered';

  @override
  String get blurTitle => 'Blur faces & number plates';

  @override
  String get blurUndo => 'Undo';

  @override
  String get blurHint =>
      'Drag over a number plate or anything private to blur it, or tap to add a box. Faces found by the phone are blurred automatically.';

  @override
  String get blurFaceLocked => 'Face — always blurred';

  @override
  String get blurRemove => 'Remove this blur';

  @override
  String blurCounts(String faces, String areas) {
    return '$faces faces · $areas areas blurred';
  }

  @override
  String get blurDone => 'Done';

  @override
  String get blurAreasButton => 'Blur faces / number plates';

  @override
  String facesBlurredNote(String n) {
    return '$n face(s) blurred automatically';
  }

  @override
  String get noFacesFound =>
      'No faces found — blur number plates yourself if visible';

  @override
  String get faceCheckFailed =>
      'Couldn\'t check for faces — if people are visible, blur them yourself';

  @override
  String get privacyOnlyBlurredUploaded =>
      'Only the blurred photo is uploaded. The original stays on this phone and is deleted after sending.';

  @override
  String get officerBlurButton => 'Blur an area';

  @override
  String get officerBlurSaved =>
      'Blurred photo saved — the old photo is deleted from the server after upload.';

  @override
  String get photoNotAvailable =>
      'The photo isn\'t available on this phone yet.';

  @override
  String get privacyTitle => 'Privacy';

  @override
  String get privCollectTitle => 'What we collect';

  @override
  String get privCollectBody =>
      '• A photo of the hazard — faces are blurred on your phone, and you can blur number plates.\n• The GPS location of the hazard, its accuracy and the time.\n• Your complaint text, if you write one.\n• The AI\'s result for the photo.\n• Your account email and name.\n• When you tap “I see it too”: your GPS position at that moment.';

  @override
  String get privWhyTitle => 'Why';

  @override
  String get privWhyBody =>
      'To send each complaint to the right city corporation, to let officers find and fix the hazard, to stop fake or duplicate reports, and to warn other road users about accepted hazards.';

  @override
  String get privWhoTitle => 'Who can see it';

  @override
  String get privWhoBody =>
      '• Officers of the responsible city corporation: the full report.\n• Other NogorSheba users: the hazard, its blurred photo, address and status — never your name or email.\n• Nobody else. Your data is not sold or shared with advertisers.\nData is stored in Google Firebase (Firestore).';

  @override
  String get privHowLongTitle => 'How long it is kept';

  @override
  String privHowLongBody(String days) {
    return '• Original, unblurred photos: only on your phone, deleted as soon as the report is sent.\n• Dashcam “Recent detections”: on your phone only, deleted after $days days.\n• Reports on the server: until you delete them or your account. Deleting your account removes your pending reports; reports the city already accepted stay as a public record of the hazard, with your name and complaint text removed.';
  }

  @override
  String get privAiTitle => 'Improving the AI';

  @override
  String get privAiToggle => 'Use my report photos to improve the AI';

  @override
  String get privAiToggleSub =>
      'Off by default. Applies to reports you send from now on; only the blurred photos are used.';

  @override
  String get privDeleteTitle => 'Delete my account and data';

  @override
  String get privDeleteBody =>
      'Removes your account, your pending reports and their photos, your “I see it too” confirmations and everything stored on this phone. Accepted reports stay as public hazard records without your name or text. This cannot be undone.';

  @override
  String get privDeleteButton => 'Delete my account and data';

  @override
  String get privDeleteConfirmTitle => 'Delete everything?';

  @override
  String get privDeleteConfirmBody =>
      'Enter your password to confirm. You need to be online.';

  @override
  String get privDeleteGo => 'Delete permanently';

  @override
  String get privDeleting => 'Deleting…';

  @override
  String get privDeleted => 'Your account and data were deleted.';

  @override
  String privDeleteFailed(String error) {
    return 'Couldn\'t delete: $error';
  }

  @override
  String get privDeleteOffline =>
      'You\'re offline — connect to the internet to delete your account.';

  @override
  String get privOfficerNote =>
      'Officer accounts are managed by your city corporation\'s administrator.';

  @override
  String get aiConsentLine =>
      'Reporter allowed this photo to be used to improve the AI';

  @override
  String blurredLine(String faces, String areas) {
    return '$faces face(s) and $areas area(s) blurred';
  }

  @override
  String get deletedUser => 'Deleted user';

  @override
  String get appVersionRow => 'Version';

  @override
  String get evalUnlockedSnack => 'Evaluation tools unlocked';

  @override
  String evalTapsLeft(String n) {
    return '$n more taps for evaluation tools';
  }

  @override
  String get evalToolsTitle => 'Evaluation tools';

  @override
  String get evalToolsSub =>
      'For the project report: field test, benchmark, usability survey';

  @override
  String get evalToolsNote =>
      'Everything here stays on this phone until you export it as CSV.';

  @override
  String get exportCsv => 'Export CSV';

  @override
  String get nothingToExport => 'Nothing recorded yet.';

  @override
  String get fieldTestTitle => 'Field test';

  @override
  String get fieldTestSub =>
      'Photograph real streets and mark what is really there';

  @override
  String get fieldTestIntro =>
      'Take a photo, then tap what is really in it. The app records the AI\'s answer, its confidence and speed, GPS and lighting. Photos stay on this phone.';

  @override
  String get ftTakePhoto => 'Take test photo';

  @override
  String ftAiSays(String answer) {
    return 'AI says: $answer';
  }

  @override
  String get ftNone => 'No hazard';

  @override
  String get ftWhatIsThere => 'What is really in the photo?';

  @override
  String get ftLighting => 'Lighting';

  @override
  String get ftDay => 'Day';

  @override
  String get ftNight => 'Night';

  @override
  String ftSaved(String n) {
    return 'Saved ($n photos so far)';
  }

  @override
  String ftSummary(String n, String pct, String ms) {
    return '$n photos · $pct% correct · avg $ms ms';
  }

  @override
  String get ftCorrect => 'correct';

  @override
  String get ftWrong => 'wrong';

  @override
  String get ftDelete => 'Delete this test photo';

  @override
  String get ftAnalyzing => 'Running the AI…';

  @override
  String get benchTitle => 'Performance benchmark';

  @override
  String get benchSub => 'Model speed on 100 frames, battery use while driving';

  @override
  String benchFramesTitle(String n) {
    return 'Speed: $n frames';
  }

  @override
  String benchFramesBody(String n, String w) {
    return 'Runs the model on the bundled pothole photo $n times (after $w warm-up runs) and measures each inference.';
  }

  @override
  String get benchRun => 'Run';

  @override
  String benchRunning(String done, String total) {
    return 'Running… $done/$total';
  }

  @override
  String benchResult(String avg, String min, String max, String p95, String fps,
      String delegate) {
    return 'avg $avg ms · min $min · max $max · p95 $p95 · ≈$fps FPS · $delegate';
  }

  @override
  String benchBatteryTitle(String min) {
    return 'Battery: $min-minute dashcam session';
  }

  @override
  String benchBatteryBody(String min) {
    return 'Opens the dashcam with detection running for $min minutes and measures the battery drop. Unplug the charger first. iPhones report battery in 1% steps, so a short session is a rough estimate.';
  }

  @override
  String get benchStart => 'Start';

  @override
  String benchBatteryResult(String start, String end, String min, String rate,
      String avg, String fps) {
    return 'Battery $start% → $end% in $min min (≈$rate%/hour) · avg $avg ms · $fps FPS';
  }

  @override
  String get benchCharging => 'Unplug the charger for a fair battery test.';

  @override
  String get benchHistory => 'Previous runs';

  @override
  String benchSessionBanner(String left) {
    return 'Battery test: $left left';
  }

  @override
  String benchSessionStopped(String min) {
    return 'Battery test stopped early — saved $min minutes.';
  }

  @override
  String get susTitle => 'Usability survey (SUS)';

  @override
  String get susSub => '10 questions · hand the phone to the participant';

  @override
  String get susIntro =>
      'Please answer after using NogorSheba. There are no right or wrong answers.';

  @override
  String susParticipant(String id) {
    return 'Participant $id';
  }

  @override
  String get susQ1 => 'I think that I would like to use this app frequently.';

  @override
  String get susQ2 => 'I found the app unnecessarily complex.';

  @override
  String get susQ3 => 'I thought the app was easy to use.';

  @override
  String get susQ4 =>
      'I think that I would need the support of a technical person to be able to use this app.';

  @override
  String get susQ5 =>
      'I found the various functions in this app were well integrated.';

  @override
  String get susQ6 => 'I thought there was too much inconsistency in this app.';

  @override
  String get susQ7 =>
      'I would imagine that most people would learn to use this app very quickly.';

  @override
  String get susQ8 => 'I found the app very cumbersome to use.';

  @override
  String get susQ9 => 'I felt very confident using the app.';

  @override
  String get susQ10 =>
      'I needed to learn a lot of things before I could get going with this app.';

  @override
  String get susScale1 => 'Strongly disagree';

  @override
  String get susScale2 => 'Disagree';

  @override
  String get susScale3 => 'Neutral';

  @override
  String get susScale4 => 'Agree';

  @override
  String get susScale5 => 'Strongly agree';

  @override
  String get susSubmit => 'Submit answers';

  @override
  String susAnswerAll(String n) {
    return 'Please answer all 10 questions ($n left).';
  }

  @override
  String susThanks(String score, String adjective) {
    return 'Thank you! Score: $score ($adjective)';
  }

  @override
  String get susNext => 'Next participant';

  @override
  String susResults(String n, String mean, String sd) {
    return '$n responses · mean SUS $mean (SD $sd)';
  }

  @override
  String get susStart => 'Start survey';

  @override
  String susQuestionOf(String n) {
    return 'Question $n of 10';
  }

  @override
  String get appearance => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeNote =>
      '“System” follows your phone\'s light or dark mode. Camera screens always stay dark.';

  @override
  String get banglaDigits => 'Bangla digits (১২৩)';

  @override
  String get banglaDigitsSub =>
      'Show numbers, dates and times in Bangla digits when the language is Bangla';

  @override
  String get switchLanguage => 'Switch language';

  @override
  String get stNoFrame => 'No frame processed yet';

  @override
  String stSaveFailed(String error) {
    return 'Save failed: $error';
  }

  @override
  String get stRunning => 'Running self-test on the pothole photo…';

  @override
  String get stTitle => 'Model self-test';

  @override
  String get stShareInput => 'Share input PNG';

  @override
  String get close => 'Close';

  @override
  String stFailed(String error) {
    return 'Self-test failed: $error';
  }

  @override
  String get chooseLanguageTitle => 'ভাষা বেছে নিন\nChoose your language';

  @override
  String get chooseLanguageSub =>
      'আপনি পরে সেটিংসে বদলাতে পারবেন।\nYou can change it later in Settings.';

  @override
  String get changeLanguageLink => 'ভাষা বদলান / Change language';

  @override
  String get loadingProfile => 'Loading your profile…';

  @override
  String get viewInstructionsAgain => 'View instructions again';

  @override
  String get done => 'Done';

  @override
  String get offPage1Title => 'Your city\'s complaints';

  @override
  String get offPage1Body =>
      'Citizens\' reports for your city corporation arrive in the Complaints tab, sorted by priority: severity, how many people confirmed it, and how long it has been open.\n\nThe Overview shows urgent reports and your accountability numbers.';

  @override
  String get offPage2Title => 'Review and accept';

  @override
  String get offPage2Body =>
      'Open a report to see the photo (faces already blurred), the AI\'s suggestion and confidence, the GPS location and the citizen\'s complaint.\n\nIf the AI got the type or severity wrong, correct it — your correction is recorded. To accept, choose “In Progress” and set an expected completion date.';

  @override
  String get offPage3Title => 'Repair with proof';

  @override
  String offPage3Body(String m) {
    return 'When the work is done, choose “Repaired” and take a photo on site — within $m m of the report. Gallery photos are not accepted.\n\nThe citizen is then asked whether it is really fixed. If not, it reopens and counts on your scorecard.';
  }

  @override
  String get offPage4Title => 'Not a real hazard?';

  @override
  String get offPage4Body =>
      'If a report is wrong, correct its type, or send it back to “Pending” with a note — there is no separate “Rejected” status. Reports whose photo was used before are marked ⚠️.\n\nPhotos and locations are for repair work only. Faces are blurred automatically; use “Blur an area” for number plates.';

  @override
  String get offConsent => 'I understand';

  @override
  String get rideLocServiceOff =>
      'Location Services are off. Turn them on in Settings › Privacy & Security › Location Services.';

  @override
  String get rideLocDenied =>
      'NogorSheba needs your location for Ride mode. Tap “Allow location”.';

  @override
  String get rideLocDeniedForever =>
      'Location is not allowed for NogorSheba. Open Settings › NogorSheba › Location and choose “While Using the App”.';

  @override
  String get openSettings => 'Open Settings';

  @override
  String get allowLocation => 'Allow location';

  @override
  String get rideCheckingLocation => 'Checking location permission…';

  @override
  String get rideNoFixYet =>
      'No GPS fix yet — go outdoors or near a window. Ride mode keeps trying.';

  @override
  String rideGpsWeak(String m) {
    return 'GPS is weak (±$m m) — warnings may come late.';
  }

  @override
  String get rideActive => 'Ride mode is on';

  @override
  String get rideNoCached =>
      'No accepted hazards in the cache yet — Ride mode will still warn when new ones sync.';

  @override
  String rideNearbyCount(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n hazards nearby',
      one: '1 hazard nearby',
      zero: '0 hazards nearby',
    );
    return '$_temp0';
  }

  @override
  String rideOpenFailed(String error) {
    return 'Couldn\'t start Ride mode: $error';
  }

  @override
  String get toneUrgent => 'Urgent';

  @override
  String get statusRejected => 'Rejected';

  @override
  String get statusReopened => 'Reopened';

  @override
  String severityBadge(String level, String n) {
    return '$level · $n/5';
  }

  @override
  String severityA11y(String level, String n) {
    return 'Severity: $level, $n out of 5';
  }

  @override
  String statusA11y(String status) {
    return 'Status: $status';
  }

  @override
  String get stepDone => 'Done';

  @override
  String get stepCurrent => 'Current step';

  @override
  String get stepUpcoming => 'Not yet';

  @override
  String get loadingLabel => 'Loading…';

  @override
  String get errorTitle => 'Something went wrong';

  @override
  String get errorBodyNetwork =>
      'Check your internet connection and try again.';

  @override
  String get emptyComplaintsTitle => 'No complaints yet';

  @override
  String get emptyComplaintsBody =>
      'Tap + Report to send your first one. It takes about a minute.';

  @override
  String get dsTitle => 'Design system';

  @override
  String get dsTypography => 'Text sizes';

  @override
  String get dsColors => 'Status colours';

  @override
  String get dsButtons => 'Buttons';

  @override
  String get dsStatus => 'Status and severity';

  @override
  String get dsCards => 'Report card';

  @override
  String get dsTimeline => 'Step timeline';

  @override
  String get dsStates => 'Empty, error and loading';

  @override
  String get dsSampleTitle => 'Open manhole on the road';

  @override
  String get dsSampleBody =>
      'Report road hazards in a few seconds. The city corporation sees your report and fixes it.';

  @override
  String get dsSampleCaption => 'Mirpur 10, Dhaka · 2 hours ago';

  @override
  String get dsSampleAddress => 'Mirpur 10 roundabout, Dhaka';

  @override
  String get backendNoInternet =>
      'No internet connection. Check your Wi-Fi or mobile data, then tap “Try again”.';

  @override
  String backendNotConfigured(String platform) {
    return 'This version of the app isn\'t set up to connect to the NogorSheba server on this device ($platform). Your internet is not the problem — please use the phone app, or tell the app\'s developer.';
  }

  @override
  String get backendServer =>
      'The NogorSheba server isn\'t responding. Your internet is working — please try again in a moment.';

  @override
  String get backendConnecting => 'Connecting to the server…';

  @override
  String get tryAgain => 'Try again';

  @override
  String get technicalDetails => 'Technical details';

  @override
  String get phoneOnlyTitle => 'Available in the phone app';

  @override
  String get phoneOnlyDashcam =>
      'The dashcam uses your phone\'s camera and on-device AI to spot hazards while you travel. Open NogorSheba on your phone to use it.';

  @override
  String get phoneOnlyReport =>
      'A report needs a photo taken on the spot with your phone\'s camera and GPS. Open NogorSheba on your phone to report a hazard.';

  @override
  String get phoneOnlyRide => 'Ride mode works on your phone while you travel.';

  @override
  String get phoneOnlyWhatWorks =>
      'On this computer you can sign in, see the map, follow your complaints and use the officer dashboard.';

  @override
  String get phoneOnlyProof =>
      'Marking a complaint repaired needs a proof photo taken on site with the phone app. Everything else works here.';

  @override
  String get gisTitle => 'Hazard Intelligence';

  @override
  String get gisZones => 'Risk zones';

  @override
  String get gisHeat => 'Density heatmap';

  @override
  String get gisPoints => 'Individual hazards';

  @override
  String get gisLegend => 'Map guide';

  @override
  String get gisList => 'Browse hazards';

  @override
  String get gisTop => 'High-risk zones';

  @override
  String gisCount(String n) {
    return '$n hazards';
  }

  @override
  String gisZoneCount(String n) {
    return '$n zones';
  }

  @override
  String gisSingleCount(String n) {
    return '$n unclustered';
  }

  @override
  String gisHighCount(String n) {
    return '$n high or critical';
  }

  @override
  String gisZone(String n) {
    return 'Zone $n';
  }

  @override
  String get gisFocus => 'Show on map';

  @override
  String get gisFit => 'Fit visible hazards';

  @override
  String get gisCenter => 'Recenter map';

  @override
  String get gisPlus => 'Zoom in';

  @override
  String get gisMinus => 'Zoom out';

  @override
  String get gisLow => 'Low';

  @override
  String get gisModerate => 'Moderate';

  @override
  String get gisHigh => 'High';

  @override
  String get gisCritical => 'Critical';

  @override
  String get gisUnknown => 'Insufficient information';

  @override
  String get gisUnrated => 'Unrated';

  @override
  String get gisRisk => 'Risk level';

  @override
  String gisScore(String n) {
    return '$n/100';
  }

  @override
  String get gisPeakAlert => 'Includes a severity 5 hazard';

  @override
  String get gisScale =>
      'Approximate zones only. Scores are estimates and cannot guarantee safety.';

  @override
  String get gisEligibility =>
      'Accepted, unresolved reports only. Pending, repaired, demo and dashcam-only entries are excluded.';

  @override
  String get gisShapes =>
      'Numbers show zone size in reports. Pins mark individual hazards. A red alert flags severity 5. Use the list to reach overlapping locations.';

  @override
  String get gisOffline => 'Local data · Map tiles may be unavailable';

  @override
  String get gisTiles =>
      'If the base map is unavailable, browse the local list.';

  @override
  String get gisAttribution => '© OpenStreetMap contributors';

  @override
  String get gisEmpty => 'No eligible hazards on this device';

  @override
  String get gisFiltered => 'No hazards match these filters';

  @override
  String get gisNoHigh => 'No visible high or critical zones';

  @override
  String gisExcluded(String n) {
    return 'Skipped $n invalid or duplicate records';
  }

  @override
  String get gisAccess =>
      'Session or permission changed. Reopen the map from your account.';

  @override
  String get gisStale => 'Data changed. Reopen the list for current results.';

  @override
  String get gisFailure => 'Local analysis could not finish.';

  @override
  String get gisRetry => 'Try again';

  @override
  String get gisLoading => 'Analyzing local reports';

  @override
  String get gisCore => 'Core points';

  @override
  String get gisBorder => 'Border points';

  @override
  String get gisEvidence => 'Additional confirmations';

  @override
  String get gisBase => 'Total confirmations including submissions';

  @override
  String get gisWitness => 'Witness entries';

  @override
  String get gisEvidenceNote =>
      'Counts can overlap across reports. They do not measure unique people.';

  @override
  String get gisAverage => 'Mean rated severity';

  @override
  String get gisMaximum => 'Maximum severity';

  @override
  String get gisDensity => 'Local density';

  @override
  String get gisLatest => 'Last observed';

  @override
  String get gisFuture => 'Future observation time capped at analysis time';

  @override
  String get gisRadius => 'Approximate radius';

  @override
  String gisMeters(String n) {
    return '$n m';
  }

  @override
  String get gisLocation => 'Coordinates';

  @override
  String get gisMembers => 'Hazards in this zone';

  @override
  String get gisExplain => 'How the score was calculated';

  @override
  String gisDriver(String factor) {
    return 'Largest contribution from $factor';
  }

  @override
  String gisFactor(String name, String value, String points) {
    return '$name · $value% → $points points';
  }

  @override
  String get gisPartial =>
      'Only rated hazards contribute to severity. Some ratings are missing.';

  @override
  String get gisSingleNote =>
      'Individual scores use the reported severity and additional confirmations. Density contributes zero.';

  @override
  String get gisFilters => 'Filters & clustering';

  @override
  String get gisAll => 'All';

  @override
  String get gisReset => 'Reset filters';

  @override
  String get gisDefaults => 'Restore clustering defaults';

  @override
  String get gisSingles => 'Show unclustered hazards';

  @override
  String get gisEpsilon => 'Search radius (ε)';

  @override
  String get gisMinPts => 'Minimum points';

  @override
  String get gisDistanceHint =>
      'A larger radius connects hazards farther apart.';

  @override
  String get gisPointsHint =>
      'A higher minimum requires more nearby reports, counting the point itself.';

  @override
  String get gisFilterHint =>
      'Type and severity apply first. Risk filters keep whole zones and individual unclustered hazards in every view.';

  @override
  String get gisSparse => 'Sparse';

  @override
  String get gisDense => 'Dense';

  @override
  String get gisOpacity => 'Heatmap opacity';

  @override
  String get gisHeatHint =>
      'Greater intensity means more nearby reports at this zoom. It does not measure risk.';

  @override
  String get gisHidden => 'Unclustered hidden';

  @override
  String get gisDone => 'Done';

  @override
  String get prTitle => 'Personal profile';

  @override
  String get prLocal =>
      'Your name, phone, address and photo are saved on this device only. They do not sync to other devices.';

  @override
  String get prEdit => 'Edit profile';

  @override
  String get prSave => 'Save on this device';

  @override
  String get prSaved => 'Profile saved on this device.';

  @override
  String get prUnavailable =>
      'This account is unavailable. Return to the sign-in screen and try again.';

  @override
  String get prMissing => 'Unavailable';

  @override
  String get prEmpty => 'Not added';

  @override
  String get prLoadError =>
      'Could not load this device’s profile. Please retry.';

  @override
  String get prWriteError =>
      'Could not save your changes. Check the device storage and retry.';

  @override
  String get prCleanup =>
      'Some old photo files could not be removed. Reopen the profile to retry.';

  @override
  String get prDeleteWarning =>
      'Account deleted. Some local profile data may remain. Check this device’s app storage.';

  @override
  String get prIdentity => 'Account details';

  @override
  String get prRole => 'Account role';

  @override
  String get prJoined => 'Joined';

  @override
  String get prContact => 'Local contact details';

  @override
  String get prPhone => 'Phone number';

  @override
  String get prAddress => 'Address';

  @override
  String get prNameError => 'Enter your full name.';

  @override
  String get prPhoneError => 'Use 7 to 15 digits, with an optional leading +.';

  @override
  String get prAvatar => 'Profile picture';

  @override
  String get prCamera => 'Take photo';

  @override
  String get prGallery => 'Choose from gallery';

  @override
  String get prRemove => 'Remove photo';

  @override
  String get prPhotoError =>
      'This photo cannot be opened. Choose a smaller JPEG or PNG.';

  @override
  String get prPhotoMissing =>
      'Saved photo unavailable. Choose a new photo or remove it.';

  @override
  String get prPermission =>
      'Permission denied. Check camera or photo access in device settings.';

  @override
  String get prSecurity => 'Account security';

  @override
  String get prForgot => 'Forgot password?';

  @override
  String get prResetHelp =>
      'Enter your registered email to request a password reset link.';

  @override
  String get prReset => 'Send reset link';

  @override
  String get prResetDone =>
      'If this address is eligible, check your inbox and spam folder for a reset link.';

  @override
  String get prReturn => 'Back to login';

  @override
  String get prChange => 'Change password';

  @override
  String get prCurrent => 'Current password';

  @override
  String get prNew => 'New password';

  @override
  String get prConfirm => 'Confirm new password';

  @override
  String get prRequired => 'Enter your current password.';

  @override
  String get prMismatch => 'Passwords do not match.';

  @override
  String get prChanged => 'Password changed.';

  @override
  String get prWeak => 'Weak password';

  @override
  String get prModerate => 'Moderate password';

  @override
  String get prStrong => 'Strong password';

  @override
  String get prAdvice =>
      'Try 12 or more characters with letters, numbers and symbols. This estimate is guidance. Firebase applies the account policy.';

  @override
  String get prOffline =>
      'Could not connect. Check your internet and try again.';

  @override
  String get prWrong =>
      'Could not confirm your current password. Please retry.';

  @override
  String get prExpired => 'Your session has expired. Please log in again.';

  @override
  String get prPolicy =>
      'The account policy rejected this request. Check the password requirements or contact support.';

  @override
  String get prFailed =>
      'Could not complete this request. Please try again later.';

  @override
  String get prVerified => 'Email verified';

  @override
  String get prOptional =>
      'Email unverified. Verification is optional and does not affect access.';

  @override
  String get prVerify => 'Send verification email';

  @override
  String get prResend => 'Resend verification email';

  @override
  String prSeconds(String seconds) {
    return 'Resend in $seconds seconds';
  }

  @override
  String get prRefresh => 'Refresh verification status';

  @override
  String get prSent =>
      'Check your inbox or spam folder. Open the verification link, then refresh here.';

  @override
  String get prActivity => 'My activity';

  @override
  String get prScope =>
      'Based on reports available on this device. Counts may change after sync.';

  @override
  String get prNone => 'No activity found on this device yet.';

  @override
  String get prAuthored => 'My unique reports';

  @override
  String get prSupported => 'Other reports I supported';

  @override
  String get prWitnessed => 'Reports I witnessed';

  @override
  String get prPending => 'Waiting to sync';

  @override
  String get prFailedSync => 'Sync failed';

  @override
  String get prAccepted => 'Acceptance recorded';

  @override
  String get prAI => 'AI assessment recorded';

  @override
  String get prConfirmed => 'Repairs I confirmed';

  @override
  String get prContribution => 'Other contributions';

  @override
  String get anTitle => 'Analytics & Reports';

  @override
  String get anOverview => 'Overview';

  @override
  String get anMine => 'My submitted reports';

  @override
  String get anAssigned => 'Assigned authority only';

  @override
  String get anScope => 'Data scope';

  @override
  String get anNoSession =>
      'Analytics unavailable for this session. Return and sign in again.';

  @override
  String get anLoadError => 'Could not analyze local records. Please retry.';

  @override
  String get anLoading => 'Loading local analytics';

  @override
  String get anCoverage =>
      'This device only. History may be incomplete. All dates use Bangladesh time (UTC+6).';

  @override
  String get anLast => 'Last successful device sync';

  @override
  String get anOffline => 'Offline · cached data';

  @override
  String get anCached => 'Local snapshot';

  @override
  String get anGenerated => 'Generated';

  @override
  String get anResults => 'Matching reports';

  @override
  String get anEmpty => 'No available reports match this selection.';

  @override
  String get anUndated => 'Missing valid submission dates';

  @override
  String get anUnknown => 'Unavailable';

  @override
  String get anOfficial => 'Synchronized reports';

  @override
  String get anLocal => 'My unsynced submissions';

  @override
  String get anFailed => 'Upload failed';

  @override
  String get anLocalNote =>
      'Charts include matching submissions. Performance and repair events use synchronized records only.';

  @override
  String get anSearch => 'Search & filters';

  @override
  String get anQuery => 'Search reports';

  @override
  String get anHint =>
      'Use a report ID, type, status, severity or authority area.';

  @override
  String get anClear => 'Clear search';

  @override
  String get anQueryActive => 'Search applied';

  @override
  String get anAll => 'All';

  @override
  String get anFilters => 'Applied filters';

  @override
  String get anPeriod => 'Submission dates';

  @override
  String get anAllDates => 'All available dates';

  @override
  String get anChoose => 'Choose date range';

  @override
  String get anClearDates => 'Clear date range';

  @override
  String get anType => 'Hazard type';

  @override
  String get anStatus => 'Complaint status';

  @override
  String get anAuthority => 'Authority';

  @override
  String get anApply => 'Apply filters';

  @override
  String get anDueOnly => 'Overdue only';

  @override
  String get anHistory => 'Historical trends';

  @override
  String get anSeries =>
      'Submissions, repairs and reopenings use their own dates. Filters select by submission date. Weeks start Monday. Only recorded periods are shown.';

  @override
  String get anDay => 'Day';

  @override
  String get anWeek => 'Week';

  @override
  String get anMonth => 'Month';

  @override
  String get anFiled => 'Submitted';

  @override
  String get anRepairEvents => 'Repair events';

  @override
  String get anReopenEvents => 'Reopen events';

  @override
  String get anDistribution => 'Distribution';

  @override
  String get anPerf => 'Complaint performance';

  @override
  String get anSample => 'Valid samples';

  @override
  String get anHours => 'hours';

  @override
  String get anAverage => 'Mean submission to resolution';

  @override
  String get anWork => 'Mean acceptance to repair';

  @override
  String get anPendingAge => 'Pending age';

  @override
  String get anMeanAge => 'Mean pending age';

  @override
  String get anOldest => 'Longest pending age';

  @override
  String get anAges => 'Pending by age';

  @override
  String get anBuckets => 'Under 1 day · 1–6 days · 7–29 days · 30+ days';

  @override
  String get anDeadline => 'Estimated completion';

  @override
  String get anOverdue => 'Overdue';

  @override
  String get anDeadlines => 'Unresolved with valid deadlines';

  @override
  String get anRepairRate => 'Currently repaired / synchronized';

  @override
  String get anReopened => 'Unique reopened complaints';

  @override
  String get anReopenRate => 'Reopened / ever repaired';

  @override
  String get anDefinition =>
      'Eligible complaints are repaired now or have repair or reopen evidence. The rate counts each complaint once, including repeat reopenings.';

  @override
  String get anMissingRepairs => 'Repaired without a valid resolution date';

  @override
  String get anMissingReopens => 'Reopen events without dates';

  @override
  String get anCompare => 'Authority comparison';

  @override
  String get anOnlyOne =>
      'Only one authority is available. Cross-authority comparison is unavailable.';

  @override
  String get anNoOfficial => 'No synchronized records in this selection.';

  @override
  String get anCompareNote =>
      'Available synchronized samples only. Coverage varies. No ranking.';

  @override
  String get anMonthly => 'Monthly repairs';

  @override
  String get anMonthNote =>
      'Distinct reports repaired that month / synchronized reports submitted by month end. The mean uses each report’s last dated repair that month. Later reopenings retain historical repairs.';

  @override
  String get anUnique => 'Distinct repaired reports';

  @override
  String get anRate => 'Monthly repair rate';

  @override
  String get anExport => 'Export reports';

  @override
  String get anPdf => 'Share PDF';

  @override
  String get anCsv => 'Share CSV';

  @override
  String get anExportNote =>
      'PDF summarizes the selection. CSV lists matching records. Only share with authorized recipients.';

  @override
  String get anExportError =>
      'Could not prepare or share the file. Check the selection and try again.';

  @override
  String get anExporting => 'Preparing report';

  @override
  String get anId => 'Report ID';

  @override
  String get anSubmitted => 'Submitted on';

  @override
  String get anResolved => 'Resolved on';

  @override
  String get anSource => 'Sync state';

  @override
  String get anMore => 'Show more';

  @override
  String get anRefresh => 'Refresh local calculations';

  @override
  String get anMonthStart => 'Period starting';

  @override
  String get anNoDates => 'No valid dated observations in this selection.';

  @override
  String get srTitle => 'Smart routes';

  @override
  String get srStart => 'Start';

  @override
  String get srEnd => 'Destination';

  @override
  String get srSession => 'Sign in again to plan a route.';

  @override
  String get srFind => 'Find routes';

  @override
  String get srLoading => 'Getting driving routes…';

  @override
  String get srPick => 'Select an endpoint, then tap the map.';

  @override
  String get srLocation => 'Map point';

  @override
  String get srPrivate =>
      'OSRM receives both points and may log them. Use public locations only.';

  @override
  String get srSearch => 'Place search';

  @override
  String get srPublic => 'Public landmark or city';

  @override
  String get srSubmit => 'Search';

  @override
  String get srNotice =>
      'Search sends the place name to public Nominatim. Never enter personal details or a private address.';

  @override
  String get srDisabled => 'Public search is off. Choose points on the map.';

  @override
  String get srSearchError =>
      'Enter only a public name in English or Bangla, without numbers or contact details.';

  @override
  String get srSearching => 'Searching places…';

  @override
  String get srEmpty => 'No matching public places.';

  @override
  String get srBack => 'Back to map';

  @override
  String get srOffline =>
      'Offline. New routes and place searches require internet. Map tiles may be missing.';

  @override
  String get srOld =>
      'Previously retrieved route. Hazard estimates use current local reports.';

  @override
  String get srTimeout => 'Request timed out. Try again later.';

  @override
  String get srBusy => 'Service rate limit. Wait before trying again.';

  @override
  String get srProvider => 'Service unavailable. Check your connection.';

  @override
  String get srInvalid => 'The provider returned unusable data.';

  @override
  String get srNoRoute => 'No driving route found. Try different points.';

  @override
  String get srUnsupported =>
      'Alternatives unavailable. Retry for a single route.';

  @override
  String get srAnalysis => 'Local risk analysis failed. Retry the calculation.';

  @override
  String get srSame => 'Choose two different points.';

  @override
  String get srCompare => 'Compare routes';

  @override
  String get srDetails => 'Route details';

  @override
  String get srOnly => 'One route returned. No alternative available.';

  @override
  String get srRoutes => 'Available routes';

  @override
  String get srRoute => 'Route';

  @override
  String get srFast => 'Fastest';

  @override
  String get srShort => 'Shortest';

  @override
  String get srLeast => 'Lowest estimated risk';

  @override
  String get srBalance => 'Balanced choice';

  @override
  String get srReason =>
      'Balances known exposure (60%), extra time (25%) and extra distance (15%).';

  @override
  String get srSimilar => 'No meaningful difference in estimated risk.';

  @override
  String get srTrade =>
      'Large detour. Review the extra travel before choosing.';

  @override
  String get srNone => 'Insufficient hazard data';

  @override
  String get srLow => 'Lower known risk';

  @override
  String get srMedium => 'Moderate known risk';

  @override
  String get srHigh => 'Higher known risk';

  @override
  String get srCoverage =>
      'Based on available synced map reports only. Coverage may be incomplete. No route is guaranteed safe.';

  @override
  String get srScore => 'Exposure score';

  @override
  String get srCount => 'Known hazards';

  @override
  String get srSevere => 'High severity';

  @override
  String get srNear => 'Nearest to route';

  @override
  String get srNoHits => 'No known matches in this corridor.';

  @override
  String get srWithin => 'Distance from route';

  @override
  String get srCorridor =>
      'Analysis corridor on either side. Nearby reports may be on parallel roads.';

  @override
  String get srExtraKm => 'Beyond shortest';

  @override
  String get srExtraTime => 'Beyond fastest';

  @override
  String get srKm => 'km';

  @override
  String get srMin => 'min';

  @override
  String get srWarnings => 'Planning warnings';

  @override
  String get srDrive =>
      'Plan while stopped. These are not live driving instructions.';

  @override
  String get srSelected => 'Selected';

  @override
  String get srUse => 'Select route';

  @override
  String get srLegend => 'Bold line · selected route';

  @override
  String get srOthers => 'Show dotted alternatives';

  @override
  String get srFit => 'Fit route on map';

  @override
  String get srRefresh => 'Refresh routes';

  @override
  String get srCredits => 'Data sources and map corrections';

  @override
  String get srUnavailable =>
      'Comparison needs rated hazard data for all routes.';

  @override
  String get srDelta => 'Exposure points vs fastest';

  @override
  String get srStopSearch => 'Turn off public search for this session';

  @override
  String get srMapOnly => 'Map selection works without sending a place name.';

  @override
  String get srAttribution => '© OpenStreetMap contributors · ODbL · OSRM';

  @override
  String get srSources =>
      'OSRM · FOSSGIS\nhttps://project-osrm.org/\nhttps://routing.openstreetmap.de/about.html\n\n© OpenStreetMap contributors · ODbL\nhttps://www.openstreetmap.org/copyright\nReport a map error\nhttps://www.openstreetmap.org/fixthemap\n\nNominatim\nhttps://operations.osmfoundation.org/policies/nominatim/';

  @override
  String get offLink => 'Network connected · internet not verified';

  @override
  String get offBack => 'Connection restored';

  @override
  String get offDisabled => 'Network disabled in app';

  @override
  String get offWaiting => 'Sync pending';

  @override
  String get offRunning => 'Syncing…';

  @override
  String get offRemote => 'Sync service unreachable';

  @override
  String get offFailed => 'Sync incomplete · showing local data';

  @override
  String get offNever => 'No successful sync recorded';

  @override
  String get offOld => 'Data may be stale';

  @override
  String get offJust => 'Just now';

  @override
  String get offMin => 'minutes ago';

  @override
  String get offHour => 'hours ago';

  @override
  String get offDays => 'days ago';

  @override
  String get offGIS =>
      'Saved shared hazards only. Private drafts and demos excluded. Conditions may have changed.';

  @override
  String get offMap => 'Basemap incomplete. Blank areas have no tiles.';

  @override
  String get offClear => 'Clear map cache';

  @override
  String get offCache =>
      'Only recently viewed map tiles, up to 32 MiB. Reports and photos are kept.';

  @override
  String get offDone => 'Map cache cleared';

  @override
  String get offError => 'Could not clear map cache';

  @override
  String get offPermission =>
      'Notifications not allowed. Check system settings.';

  @override
  String get offAllow => 'Allow notifications';

  @override
  String get offNotice => 'Open the app to review the update.';

  @override
  String get offReopen => 'Report reopened';

  @override
  String get offNearby => 'High risk nearby';

  @override
  String get offCaution =>
      'May be on another road. Stay alert. Stop before using the phone.';

  @override
  String get offHint =>
      'Also warn about saved high-risk hazards within 100 m with a recent GPS fix while the app is open. Refresh Reports near me while stopped. Ride mode uses its own alerts.';
}
