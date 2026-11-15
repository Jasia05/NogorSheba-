// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bengali Bangla (`bn`).
class AppLocalizationsBn extends AppLocalizations {
  AppLocalizationsBn([String locale = 'bn']) : super(locale);

  @override
  String get appTitle => 'নগরসেবা';

  @override
  String get typeSeverePothole => 'বড় গর্ত';

  @override
  String get typeOpenManhole => 'খোলা ম্যানহোল';

  @override
  String get typeWaterlogging => 'জলাবদ্ধতা';

  @override
  String get typeRoadCrack => 'রাস্তায় ফাটল';

  @override
  String get typeUnknown => 'অজানা (হাতে যাচাই)';

  @override
  String get statusPendingOfficer => 'অপেক্ষমাণ / পর্যালোচনাধীন';

  @override
  String get statusInProgressOfficer => 'কার্যাদেশ দেওয়া হয়েছে / মেরামত চলছে';

  @override
  String get statusRepairedOfficer => 'মেরামত সম্পন্ন / সমাধান হয়েছে';

  @override
  String get statusPendingShort => 'অপেক্ষমাণ';

  @override
  String get statusInProgressShort => 'চলমান';

  @override
  String get statusRepairedShort => 'মেরামত হয়েছে';

  @override
  String get statusPendingCitizen => 'পর্যালোচনার অপেক্ষায়';

  @override
  String get statusInProgressCitizen => 'মেরামত চলছে';

  @override
  String get statusRepairedCitizen => 'সমাধান হয়েছে';

  @override
  String get sevUnrated => 'রেটিং নেই';

  @override
  String get sevVeryLow => 'খুব কম';

  @override
  String get sevLow => 'কম';

  @override
  String get sevMedium => 'মাঝারি';

  @override
  String get sevHigh => 'বেশি';

  @override
  String get sevCritical => 'অতি গুরুতর';

  @override
  String get sevNotRated => 'রেটিং নেই — কর্মকর্তা ঠিক করবেন';

  @override
  String sevBase(String type, String base) {
    return '$type (ভিত্তি $base)';
  }

  @override
  String sevCovers(String pct, String pts) {
    return 'ছবির $pct% জুড়ে (+$pts)';
  }

  @override
  String sevClose(String pts) {
    return 'ক্যামেরার কাছে (+$pts)';
  }

  @override
  String get sevFar => 'ক্যামেরা থেকে দূরে (+০)';

  @override
  String get authorityDncc => 'ঢাকা উত্তর সিটি কর্পোরেশন (DNCC)';

  @override
  String get authorityDscc => 'ঢাকা দক্ষিণ সিটি কর্পোরেশন (DSCC)';

  @override
  String get authorityCcc => 'চট্টগ্রাম সিটি কর্পোরেশন (CCC)';

  @override
  String get authorityRhd => 'সড়ক ও জনপথ অধিদপ্তর (RHD)';

  @override
  String get integrityTakeOnSite => 'ঘটনাস্থলে ক্যামেরা দিয়ে ছবি তুলুন।';

  @override
  String integrityPhotoOld(String age, String max) {
    return 'ছবিটি $age মিনিট পুরোনো — রিপোর্টের জন্য গত $max মিনিটের মধ্যে তোলা ছবি লাগবে। ঘটনাস্থলে আবার তুলুন।';
  }

  @override
  String get integrityPhotoFuture =>
      'ছবির সময় ভবিষ্যতের — ফোনের ঘড়ি ঠিক করুন।';

  @override
  String get gpsUnknown =>
      'GPS-এর নির্ভুলতা জানা নেই — GPS পাওয়া পর্যন্ত অপেক্ষা করুন।';

  @override
  String gpsTooWeak(String acc, String max) {
    return 'GPS ±$acc মিটার — দরকার ≤ $max মিটার।';
  }

  @override
  String duplicatePhoto(String id) {
    return 'এই ছবি দিয়ে আগেই রিপোর্ট $id করা হয়েছে। হ্যাজার্ডের নতুন ছবি তুলুন।';
  }

  @override
  String dailyLimit(String max) {
    return 'দৈনিক সীমা শেষ: ২৪ ঘণ্টায় সর্বোচ্চ $maxটি রিপোর্ট। পরে আবার চেষ্টা করুন।';
  }

  @override
  String get seeLoginFirst => 'আগে লগইন করুন।';

  @override
  String get seeOnlyOpen => 'শুধু খোলা রিপোর্ট নিশ্চিত করা যায়।';

  @override
  String get seeOwnReport => 'এই হ্যাজার্ড আপনি নিজেই রিপোর্ট করেছেন।';

  @override
  String get seeAlreadyConfirmed => 'আপনি আগেই নিশ্চিত করেছেন।';

  @override
  String get waitingForGps => 'GPS-এর অপেক্ষা…';

  @override
  String seeTooFar(String d, String max) {
    return 'আপনি $d মিটার দূরে — নিশ্চিত করতে $max মিটারের মধ্যে যান।';
  }

  @override
  String get evSubmitted => 'রিপোর্ট করা হয়েছে';

  @override
  String get evAccepted => 'কর্তৃপক্ষ গ্রহণ করেছে';

  @override
  String get evSentBack => 'আবার পর্যালোচনায় পাঠানো হয়েছে';

  @override
  String get evRepaired => 'মেরামত সম্পন্ন ঘোষণা';

  @override
  String get evReopened => 'রিপোর্টকারী বলেছেন ঠিক হয়নি — আবার খোলা';

  @override
  String get evFixConfirmed => 'রিপোর্টকারী মেরামত নিশ্চিত করেছেন';

  @override
  String get proofTakePhoto => 'ঘটনাস্থলে মেরামতের পরের ছবি তুলুন।';

  @override
  String get proofNoGps => 'ছবির GPS নেই — GPS-এর অপেক্ষা করে আবার তুলুন।';

  @override
  String proofTooFar(String d, String max) {
    return 'আপনি রিপোর্টের জায়গা থেকে $d মিটার দূরে — প্রমাণের ছবি $max মিটারের মধ্যে তুলতে হবে।';
  }

  @override
  String get weakCracks =>
      'রাস্তার ফাটল প্রায়ই ধরা পড়ে না — ৪১৬ পিক্সেলে সরু ফাটল দেখা কঠিন।';

  @override
  String get weakCurtains =>
      'পর্দা, গাঢ় কাপড় বা চকচকে মেঝে পানির মতো দেখাতে পারে।';

  @override
  String get weakNight =>
      'রাত, লেন্সে বৃষ্টির পানি ও ঝাঁকুনিতে নির্ভুলতা কমে যায়।';

  @override
  String get weakTypes =>
      'শুধু ৪ ধরনের হ্যাজার্ড চেনে; অন্য কিছু হলে “হ্যাজার্ড নেই”।';

  @override
  String get weakTestSet =>
      'আমাদের ছোট টেস্ট সেটে (৩৯টি ছবি, সতর্কতার সীমা ৬০%): ১১টির মধ্যে ৫টি হ্যাজার্ড সঠিক ধরনসহ ধরা পড়েছে, ১টি ভুল ধরন, হ্যাজার্ডহীন ২৮টি ছবিতে ১টি ভুল সতর্কতা।';

  @override
  String get syncTimeout => 'সার্ভার সাড়া দেয়নি — আবার চেষ্টা হবে';

  @override
  String get syncDenied => 'সার্ভার পরিবর্তনটি গ্রহণ করেনি (অনুমতি নেই)';

  @override
  String get syncNoConnection => 'সার্ভারের সাথে সংযোগ নেই — আবার চেষ্টা হবে';

  @override
  String get syncNotMine => 'রিপোর্টটি অন্য অ্যাকাউন্টের';

  @override
  String syncVerdictRefused(String id, String days) {
    return '$id-এর জন্য আপনার উত্তর সার্ভার গ্রহণ করেনি ($days দিনের সময় শেষ, অথবা আগেই উত্তর দেওয়া হয়েছে)।';
  }

  @override
  String syncWitnessRefused(String id) {
    return '$id-এর জন্য আপনার “আমিও দেখেছি” সার্ভার গ্রহণ করেনি (আগেই নিশ্চিত করা, অনেক দূরে, অথবা রিপোর্ট বন্ধ)।';
  }

  @override
  String syncDailyLimit(String max) {
    return 'সার্ভার রিপোর্টটি নেয়নি: ২৪ ঘণ্টায় $maxটির দৈনিক সীমা শেষ, অথবা কোনো দরকারি তথ্য নেই।';
  }

  @override
  String authInvalidAuthority(String value) {
    return 'কর্মকর্তার রেকর্ডে ভুল কর্তৃপক্ষ “$value”। প্রশাসককে ঠিক করতে বলুন।';
  }

  @override
  String authOfficerDefaultName(String authority) {
    return '$authority কর্মকর্তা';
  }

  @override
  String get authInvalidCredentials =>
      'ইমেইল বা পাসওয়ার্ড ভুল। নতুন? আগে সাইন আপ করুন।';

  @override
  String get authEmailInUse => 'এই ইমেইলে আগেই অ্যাকাউন্ট আছে। লগইন করুন।';

  @override
  String get authWeakPassword => 'পাসওয়ার্ড দুর্বল — অন্তত ৬ অক্ষর দিন।';

  @override
  String get authDisabled => 'এই অ্যাকাউন্ট বন্ধ করা হয়েছে।';

  @override
  String get authTooMany =>
      'অনেকবার চেষ্টা হয়েছে। কয়েক মিনিট পরে আবার চেষ্টা করুন।';

  @override
  String get authNoInternet =>
      'ইন্টারনেট সংযোগ নেই। প্রথমবার লগইনে ইন্টারনেট লাগে।';

  @override
  String authFailedCode(String code) {
    return 'সাইন-ইন ব্যর্থ ($code)।';
  }

  @override
  String authVerifyFailed(String code) {
    return 'অ্যাকাউন্ট যাচাই করা যায়নি ($code)।';
  }

  @override
  String get authUnavailable =>
      'অনলাইন সেবা এখন পাওয়া যাচ্ছে না। “আবার চেষ্টা করুন” চাপুন।';

  @override
  String get vEnterEmail => 'আপনার ইমেইল দিন';

  @override
  String get vValidEmail => 'সঠিক ইমেইল দিন';

  @override
  String get vOfficialEmail => 'আপনার অফিসিয়াল ইমেইল দিন';

  @override
  String get vGovEmail => 'আপনার অফিসিয়াল .gov.bd ইমেইল ব্যবহার করুন';

  @override
  String get vPasswordShort => 'পাসওয়ার্ড অন্তত ৬ অক্ষরের হতে হবে';

  @override
  String get authUseOfficerTab =>
      'এটি অফিসিয়াল অ্যাকাউন্ট — “পৌর কর্মকর্তা” ট্যাব ব্যবহার করুন।';

  @override
  String get defaultCitizenName => 'নাগরিক';

  @override
  String get authNotOfficer =>
      'এই অ্যাকাউন্ট পৌর কর্মকর্তা হিসেবে নিবন্ধিত নয়।';

  @override
  String authNotAuthorised(String authority) {
    return 'এই অ্যাকাউন্টের $authority-এর অনুমতি নেই।';
  }

  @override
  String get modelCantRun => 'এই ফোনে মডেল চালানো যায়নি।';

  @override
  String modelLoadError(String error) {
    return 'মডেল লোডে সমস্যা: $error';
  }

  @override
  String get obSkipLanguage => 'ভাষা';

  @override
  String get obPage1Title => 'রাস্তার বিপদ জানান';

  @override
  String get obPage1Body =>
      'গর্ত, খোলা ম্যানহোল, জলাবদ্ধতা ও ফাটলের ছবি তুলুন। রিপোর্ট সরাসরি আপনার সিটি কর্পোরেশনে যায়, আর মেরামত শেষ হওয়া পর্যন্ত আপনি খোঁজ রাখতে পারেন।';

  @override
  String get obPage2Title => 'রিপোর্ট যেভাবে হয়';

  @override
  String get obPage2Body =>
      '১. ঘটনাস্থলে ছবি তুলুন — শুধু ক্যামেরা।\n২. ফোনের AI ধরন ও গুরুত্ব প্রস্তাব করে।\n৩. GPS থেকে ঠিকানা ও সঠিক সিটি কর্পোরেশন আসে।\n৪. একজন কর্মকর্তা যাচাই করেন; গৃহীত হ্যাজার্ড ম্যাপে ওঠে।\n৫. মেরামতের পর আপনি জানান সত্যিই ঠিক হয়েছে কি না।';

  @override
  String get obPage3Title => 'ড্যাশক্যাম শুধু সতর্ক করে';

  @override
  String get obPage3Body =>
      'গাড়ি চালানোর সময় ড্যাশক্যাম ও যাত্রা মোড সামনের হ্যাজার্ডে সতর্ক করে। এগুলো নিজে থেকে কখনো রিপোর্ট পাঠায় না — নিরাপদে থামার পর “রিপোর্ট করুন” চেপে আপনিই ঠিক করেন।';

  @override
  String get obPage4Title => 'আপনার গোপনীয়তা';

  @override
  String get obPage4Body =>
      'রিপোর্ট করলে আমরা ছবি, তার GPS অবস্থান, আপনার অভিযোগের লেখা ও অ্যাকাউন্টের ইমেইল সংগ্রহ করি।\n\nমেরামতের জন্য সিটি কর্পোরেশনের কর্মকর্তারা আপনার রিপোর্ট দেখেন। গৃহীত হ্যাজার্ড আপনার নাম ছাড়া পাবলিক ম্যাপে দেখায়।\n\nAI আপনার ফোনেই চলে; আপনি রাজি না হলে ছবি দিয়ে AI শেখানো হয় না। যেকোনো সময় আপনার রিপোর্ট ও অ্যাকাউন্ট মুছে ফেলতে পারেন।';

  @override
  String get obConsent => 'আমি বুঝেছি ও রাজি';

  @override
  String get obNext => 'পরের ধাপ';

  @override
  String get obBack => 'আগের ধাপ';

  @override
  String get obStart => 'শুরু করুন';

  @override
  String get obConsentNeeded => 'এগিয়ে যেতে “আমি বুঝেছি ও রাজি” টিক দিন।';

  @override
  String obPageOf(String n, String total) {
    return '$totalটির মধ্যে $n নম্বর পাতা';
  }

  @override
  String get settingsTitle => 'সেটিংস';

  @override
  String get settingsLanguage => 'ভাষা';

  @override
  String get langSystem => 'ফোনের ভাষা';

  @override
  String get langBangla => 'বাংলা';

  @override
  String get langEnglish => 'English';

  @override
  String get settingsLanguageNote =>
      'ভয়েস সতর্কতাও একই ভাষায় (বাংলা ভয়েস না থাকলে ইংরেজিতে)।';

  @override
  String get settingsNotifications => 'নোটিফিকেশন';

  @override
  String get notifyMine => 'আমার রিপোর্ট';

  @override
  String get notifyMineSub =>
      'আমার কোনো রিপোর্ট গৃহীত, মেরামত বা আবার খোলা হলে';

  @override
  String get notifyNearby => 'আমার কাছের রিপোর্ট';

  @override
  String get notifyNearbySub =>
      'আমার কাছের কোনো হ্যাজার্ড অন্যরা নিশ্চিত করলে বা মেরামত হলে';

  @override
  String get notifyNote =>
      'অ্যাপ sync করলে নোটিফিকেশন আসে (খোলা থাকলে বা পরের বার খুললে)। কোনো সার্ভার ব্যবহার হয় না।';

  @override
  String get settingsAbout => 'পরিচিতি';

  @override
  String get aboutAiTitle => 'AI সম্পর্কে';

  @override
  String get replayIntro => 'পরিচিতি আবার দেখুন';

  @override
  String get credits => 'পরিচিতি ও কৃতজ্ঞতা';

  @override
  String get notifChannel => 'রিপোর্টের খবর';

  @override
  String get notifChannelDesc =>
      'আপনার রিপোর্ট ও কাছের হ্যাজার্ডের অবস্থার পরিবর্তন';

  @override
  String get notifAcceptedTitle => 'আপনার রিপোর্ট গৃহীত হয়েছে';

  @override
  String notifAcceptedBody(String type, String place, String authority) {
    return '$place-এ $type — $authority মেরামত করবে।';
  }

  @override
  String get notifRepairedTitle =>
      'মেরামত হয়েছে বলা হচ্ছে — সত্যিই ঠিক হয়েছে?';

  @override
  String notifRepairedBody(String type, String place, String days) {
    return '$place-এ $type। $days দিনের মধ্যে উত্তর দিন।';
  }

  @override
  String get notifSentBackTitle => 'আপনার রিপোর্ট আবার পর্যালোচনায়';

  @override
  String notifReportBody(String type, String place) {
    return '$place-এ $type';
  }

  @override
  String get notifNearbyRepairedTitle =>
      'আপনার কাছের একটি হ্যাজার্ড মেরামত হয়েছে';

  @override
  String get notifNearbyConfirmedTitle =>
      'আপনার কাছের একটি হ্যাজার্ড নিশ্চিত হয়েছে';

  @override
  String notifNearbyConfirmedBody(String type, String place, String n) {
    return '$place-এ $type — এখন $n জন নিশ্চিত করেছেন।';
  }

  @override
  String get syncUnavailable => 'Sync চালু নেই — রিপোর্ট এই ফোনে সংরক্ষিত';

  @override
  String syncCounts(String pending, String synced) {
    return '$pendingটি বাকি · $syncedটি পাঠানো হয়েছে';
  }

  @override
  String syncFailedCount(String n) {
    return '$nটি ব্যর্থ';
  }

  @override
  String get syncOnline => 'অনলাইন';

  @override
  String get syncOffline => 'অফলাইন';

  @override
  String syncLastSync(String time) {
    return 'শেষ sync $time';
  }

  @override
  String get syncNever => 'কখনো হয়নি';

  @override
  String get syncComplete => 'Sync সম্পন্ন';

  @override
  String get syncFailedRetry => 'Sync ব্যর্থ — আবার চেষ্টা হবে';

  @override
  String get syncNow => 'এখন sync করুন';

  @override
  String syncNowPending(String n) {
    return 'এখন sync করুন ($nটি বাকি)';
  }

  @override
  String syncOfflinePending(String n) {
    return 'অফলাইন — $nটি বাকি';
  }

  @override
  String get syncStatusSynced => 'পাঠানো হয়েছে';

  @override
  String get syncStatusWaiting => 'পাঠানোর অপেক্ষায়';

  @override
  String bannerOffline(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'অফলাইন — $nটি রিপোর্ট পাঠানোর অপেক্ষায়',
      zero: 'অফলাইন — সব কিছু এই ফোনে সংরক্ষিত',
    );
    return '$_temp0';
  }

  @override
  String bannerSending(String n) {
    return '$nটি রিপোর্ট পাঠানো হচ্ছে…';
  }

  @override
  String bannerWaiting(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$nটি রিপোর্ট পাঠানোর অপেক্ষায়',
    );
    return '$_temp0';
  }

  @override
  String get navHome => 'হোম';

  @override
  String get navDashcam => 'ড্যাশক্যাম';

  @override
  String get navMap => 'ম্যাপ';

  @override
  String get navReport => 'রিপোর্ট';

  @override
  String get navMyReports => 'আমার রিপোর্ট';

  @override
  String get logOut => 'লগ আউট';

  @override
  String homeGreeting(String name) {
    return 'হ্যালো, $name 👋';
  }

  @override
  String get homeAiTitle => 'ফোনেই AI';

  @override
  String get homeAiReady => 'প্রস্তুত — হ্যাজার্ড শনাক্তকরণ অফলাইনেও চলে।';

  @override
  String get homeAiLoading => 'মডেল লোড হচ্ছে…';

  @override
  String get homeAiFailed => 'মডেল লোড হয়নি — “AI সম্পর্কে” দেখুন।';

  @override
  String get homeDashcam => 'লাইভ ড্যাশক্যাম চালু করুন';

  @override
  String get homeReport => 'ছবি তুলে সিটি কর্পোরেশনে রিপোর্ট করুন';

  @override
  String homeRecent(String n) {
    return 'সাম্প্রতিক ডিটেকশন ($n)';
  }

  @override
  String get homeNearby => 'কাছের রিপোর্ট';

  @override
  String get homeScorecard => 'সিটি স্কোরকার্ড';

  @override
  String get homeStatsTitle => 'আপনার কার্যক্রম';

  @override
  String get homeStatMyReports => 'আপনার রিপোর্ট';

  @override
  String get homeStatFixed => 'এর মধ্যে মেরামত হয়েছে';

  @override
  String get homeStatInference => 'এই ফোনে AI-র গতি';

  @override
  String msValue(String ms) {
    return '$ms মি.সে.';
  }

  @override
  String get rideTitle => 'যাত্রা মোড';

  @override
  String get rideToggleSub =>
      'ক্যামেরা ছাড়াই সামনের হ্যাজার্ডে ভয়েস সতর্কতা — অফলাইনেও চলে।';

  @override
  String get authTagline => 'সবাই মিলে নিরাপদ রাস্তা।';

  @override
  String get authTabCitizen => 'নাগরিক / সাধারণ ব্যবহারকারী';

  @override
  String get authTabOfficer => 'পৌর কর্মকর্তা';

  @override
  String get authCreateCitizen => 'নাগরিক অ্যাকাউন্ট খুলুন';

  @override
  String get authCitizenLogin => 'নাগরিক লগইন';

  @override
  String get fieldFullName => 'পুরো নাম';

  @override
  String get fieldEmail => 'ইমেইল';

  @override
  String get fieldPassword => 'পাসওয়ার্ড';

  @override
  String get signUp => 'সাইন আপ';

  @override
  String get logIn => 'লগ ইন';

  @override
  String get authHaveAccount => 'আগেই অ্যাকাউন্ট আছে? লগ ইন করুন';

  @override
  String get authNewUser => 'নতুন? অ্যাকাউন্ট খুলুন';

  @override
  String get authSignupNeedsNet =>
      'সাইন আপে ইন্টারনেট লাগে। এরপর শনাক্তকরণ ও রিপোর্ট অফলাইনেও চলে।';

  @override
  String get authLoginNeedsNet => 'এই ফোনে প্রথমবার লগইনে ইন্টারনেট লাগে।';

  @override
  String get authOfficerLoginTitle => 'পৌর কর্তৃপক্ষ লগইন';

  @override
  String get fieldAuthority => 'পৌর কর্তৃপক্ষ';

  @override
  String get vSelectAuthority => 'আপনার কর্তৃপক্ষ বাছুন';

  @override
  String get fieldOfficialEmail => 'অফিসিয়াল ইমেইল';

  @override
  String get officerLoginButton => 'কর্মকর্তা ড্যাশবোর্ডে লগ ইন';

  @override
  String get officerAccountsNote =>
      'কর্মকর্তার অ্যাকাউন্ট আপনার সিটি কর্পোরেশনের প্রশাসক তৈরি করেন। লগইন করতে না পারলে তাঁর সাথে যোগাযোগ করুন।';

  @override
  String get showPassword => 'পাসওয়ার্ড দেখান';

  @override
  String get hidePassword => 'পাসওয়ার্ড লুকান';

  @override
  String get myReportsTitle => 'আমার জমা দেওয়া রিপোর্ট';

  @override
  String myReportsSummary(int count, String resolved, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$nটি রিপোর্ট',
    );
    return '$_temp0 · $resolvedটি সমাধান হয়েছে';
  }

  @override
  String get myReportsSearchHint =>
      'রিপোর্ট আইডি, হ্যাজার্ডের ধরন বা জায়গা দিয়ে খুঁজুন';

  @override
  String get myReportsFilterAll => 'সব';

  @override
  String get myReportsNoResults =>
      'আপনার খোঁজ বা বাছাইয়ের সঙ্গে মেলে এমন রিপোর্ট নেই।';

  @override
  String get clearSearch => 'খোঁজা মুছুন';

  @override
  String get myReportsEmpty => 'আপনি এখনও কোনো হ্যাজার্ড রিপোর্ট করেননি।';

  @override
  String get justSubmitted => '✓ এইমাত্র জমা দেওয়া হয়েছে';

  @override
  String reopenedYouSaid(String n) {
    return '$n বার আবার খোলা — আপনি বলেছেন ঠিক হয়নি';
  }

  @override
  String estimatedCompletion(String date) {
    return 'সম্ভাব্য শেষের তারিখ: $date';
  }

  @override
  String resolvedOnThanks(String date) {
    return '$date-এ সমাধান হয়েছে। রিপোর্ট করার জন্য ধন্যবাদ!';
  }

  @override
  String get gettingGps => 'আপনার GPS নেওয়া হচ্ছে…';

  @override
  String waitingForGpsAcc(String acc) {
    return 'GPS-এর অপেক্ষা (±$acc মিটার)…';
  }

  @override
  String get locationUnavailable =>
      'আপনার অবস্থান পাওয়া যায়নি — লোকেশন চালু করুন।';

  @override
  String get seeSent => 'ধন্যবাদ — আপনার নিশ্চিতকরণ পাঠানো হয়েছে।';

  @override
  String get seeSaved => 'ধন্যবাদ — সংরক্ষিত, অনলাইনে এলে পাঠানো হবে।';

  @override
  String get reportDetailsTitle => 'রিপোর্টের বিবরণ';

  @override
  String get reportNotFound => 'রিপোর্ট পাওয়া যায়নি';

  @override
  String get correctedByOfficer => 'ধরন/গুরুত্ব কর্মকর্তা সংশোধন করেছেন';

  @override
  String reportedAt(String date) {
    return 'রিপোর্ট করা হয়েছে $date';
  }

  @override
  String severityLine(String sev, String level) {
    return 'গুরুত্ব $sev/৫ · $level';
  }

  @override
  String get noOneConfirmed => 'এখনও আর কেউ নিশ্চিত করেননি';

  @override
  String seenByOthers(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'আরও $n জন দেখেছেন',
    );
    return '$_temp0';
  }

  @override
  String get youConfirmed => 'আপনি নিশ্চিত করেছেন';

  @override
  String get seeItTooButton => 'আমিও দেখেছি';

  @override
  String get thankYou => 'ধন্যবাদ!';

  @override
  String seeHint(String m) {
    return 'হ্যাজার্ডের $m মিটারের মধ্যে দাঁড়ান। আপনার GPS সংরক্ষিত হবে।';
  }

  @override
  String get refreshLocation => 'অবস্থান আবার নিন';

  @override
  String get nearbyNoLocation =>
      'আপনার অবস্থান পাওয়া যায়নি। লোকেশন চালু করে ⌖ চাপুন।';

  @override
  String nearbyEmpty(String m) {
    return '$m মিটারের মধ্যে কোনো খোলা রিপোর্ট নেই।';
  }

  @override
  String metersAway(String m) {
    return '$m মিটার দূরে';
  }

  @override
  String get youCanConfirm => 'আপনি নিশ্চিত করতে পারেন';

  @override
  String get scorecardIntro =>
      'প্রতিটি সিটি কর্পোরেশন নাগরিকের অভিযোগ কীভাবে সমাধান করে — এই ফোনে sync হওয়া রিপোর্টের ভিত্তিতে।';

  @override
  String get mAvgDays => 'গড় মেরামতের দিন';

  @override
  String get mReopened => 'আবার খোলা';

  @override
  String get mFixesHeld => 'টেকসই মেরামত';

  @override
  String get mOpenRepaired => 'খোলা / মেরামত';

  @override
  String get oldestOpen => 'সবচেয়ে পুরোনো খোলা অভিযোগ';

  @override
  String get noneParty => 'নেই 🎉';

  @override
  String daysShort(String n) {
    return '$n দিন';
  }

  @override
  String get accountabilityTitle => 'জবাবদিহি';

  @override
  String get allCities => 'সব সিটি';

  @override
  String fixedInDays(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n দিনে মেরামত',
    );
    return '$_temp0';
  }

  @override
  String openForDays(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$n দিন ধরে খোলা',
    );
    return '$_temp0';
  }

  @override
  String reopenedTimes(String n) {
    return '🔁 $n বার আবার খোলা';
  }

  @override
  String autoConfirmed(String days) {
    return '$days দিনে কোনো আপত্তি নেই — মেরামত হয়েছে ধরা হয়েছে।';
  }

  @override
  String get beforeLabel => 'আগে';

  @override
  String get afterLabel => 'পরে';

  @override
  String get reopenedSnack =>
      'আবার খোলা হয়েছে — কর্তৃপক্ষ দেখবে যে এটি ঠিক হয়নি।';

  @override
  String get fixQuestion => 'সত্যিই ঠিক হয়েছে?';

  @override
  String fixQuestionBody(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'কর্তৃপক্ষ এটি মেরামত হয়েছে বলেছে। $n দিনের মধ্যে উত্তর না দিলে ঠিক হয়েছে ধরা হবে।',
    );
    return '$_temp0';
  }

  @override
  String get thanksConfirming => 'নিশ্চিত করার জন্য ধন্যবাদ!';

  @override
  String get yes => 'হ্যাঁ';

  @override
  String get no => 'না';

  @override
  String cameraError(String error) {
    return 'ক্যামেরায় সমস্যা: $error';
  }

  @override
  String get notFixedTitle => 'ঠিক হয়নি?';

  @override
  String get notFixedHint => 'কী সমস্যা রয়ে গেছে? (ঐচ্ছিক)';

  @override
  String get addPhotoOptional => 'ছবি যোগ করুন (ঐচ্ছিক)';

  @override
  String get retakePhoto => 'আবার ছবি তুলুন';

  @override
  String get cancel => 'বাতিল';

  @override
  String get reopen => 'আবার খুলুন';

  @override
  String get unknownModel => 'অজানা মডেল';

  @override
  String get aiNoHazard => 'AI: কোনো হ্যাজার্ড পায়নি';

  @override
  String aiConfidence(String pct) {
    return 'AI-র নিশ্চয়তা $pct%';
  }

  @override
  String modelLabel(String v) {
    return 'মডেল $v';
  }

  @override
  String aiVerified(String pct) {
    return 'AI যাচাইকৃত $pct%';
  }

  @override
  String get manualReview => 'হাতে যাচাই';

  @override
  String severityOutOf(String n) {
    return '$n/৫';
  }

  @override
  String get creditBoundaryTitle => 'সিটি কর্পোরেশনের সীমানা';

  @override
  String get creditBoundaryText =>
      'বাংলাদেশের প্রশাসনিক সীমানা (COD-AB v03, ২১ মে ২০২৩ থেকে বৈধ) — OCHA ও বাংলাদেশ পরিসংখ্যান ব্যুরো (BBS), Humanitarian Data Exchange-এর মাধ্যমে। লাইসেন্স: CC BY-IGO 3.0। অ্যাপে অফলাইনে ব্যবহারের জন্য সরল করা (~২০ মিটার)।';

  @override
  String get creditMapTitle => 'ম্যাপের ডেটা ও টাইল';

  @override
  String get creditMapText =>
      '© OpenStreetMap অবদানকারীরা। ম্যাপের ডেটা Open Database Licence (ODbL)-এর অধীনে।';

  @override
  String get creditModelTitle => 'হ্যাজার্ড শনাক্তকরণ মডেল';

  @override
  String creditModelText(String version) {
    return 'Ultralytics YOLOv8 দিয়ে প্রশিক্ষিত ($version)। Ultralytics-এর লাইসেন্স AGPL-3.0।';
  }

  @override
  String get creditPhotoTitle => 'সেলফ-টেস্টের ছবি';

  @override
  String get creditPhotoText =>
      '“Potholes in Bengaluru road” — Mallikarjunasj, Wikimedia Commons, CC0 1.0।';

  @override
  String get modelNotLoaded => 'মডেল লোড হয়নি';

  @override
  String get aiOfficerChecksTitle => 'একজন কর্মকর্তা সবসময় যাচাই করেন';

  @override
  String get aiOfficerChecksBody =>
      'AI শুধু হ্যাজার্ডের ধরন ও গুরুত্ব প্রস্তাব করে। পাবলিক ম্যাপে ওঠার আগে সিটি কর্পোরেশনের একজন কর্মকর্তা প্রতিটি রিপোর্ট যাচাই করেন ও দরকার হলে সংশোধন করেন।';

  @override
  String get aiModelTitle => 'মডেল';

  @override
  String get aiRowType => 'ধরন';

  @override
  String get aiTypeValue => 'YOLOv8n অবজেক্ট ডিটেক্টর';

  @override
  String get aiRowPrecision => 'সংখ্যার ধরন';

  @override
  String get aiInt8 => 'int8 (কোয়ান্টাইজড)';

  @override
  String get aiRowInput => 'ইনপুটের মাপ';

  @override
  String aiInputValue(String n) {
    return '$n × $n পিক্সেল';
  }

  @override
  String get aiRowVersion => 'সংস্করণ';

  @override
  String get aiRowClasses => 'শ্রেণি';

  @override
  String get aiRowRunsOn => 'কোথায় চলে';

  @override
  String aiRunsOnValue(String delegate) {
    return 'শুধু এই ফোনে ($delegate) — AI-র জন্য কোনো ছবি কোথাও পাঠানো হয় না';
  }

  @override
  String get aiRowVerified => '“AI যাচাইকৃত” দেখায়';

  @override
  String aiVerifiedValue(String pct) {
    return '≥ $pct% নিশ্চয়তায়';
  }

  @override
  String get aiRowDashcam => 'ড্যাশক্যাম সতর্কতা';

  @override
  String aiDashcamValue(String pct, String hits, String frames) {
    return '$framesটি ফ্রেমের $hitsটিতে ≥ $pct%';
  }

  @override
  String get aiWeaknessesTitle => 'জানা দুর্বলতা';

  @override
  String get aiSpeedTitle => 'এই ফোনে গতি';

  @override
  String get aiNotMeasured =>
      'এই সেশনে এখনও মাপা হয়নি — “এখন মাপুন” চাপুন, অথবা ড্যাশক্যাম ব্যবহার করুন।';

  @override
  String get aiAverage => 'গড়';

  @override
  String get aiP95 => '৯৫তম পার্সেন্টাইল';

  @override
  String get aiFastSlow => 'দ্রুততম / ধীরতম';

  @override
  String get aiFps => '≈ প্রতি সেকেন্ডে ফ্রেম';

  @override
  String get aiMeasuredOn => 'যার ভিত্তিতে';

  @override
  String aiLastInferences(String n) {
    return 'শেষ $nটি inference';
  }

  @override
  String aiCouldntMeasure(String error) {
    return 'মাপা যায়নি: $error';
  }

  @override
  String get aiMeasuring => 'মাপা হচ্ছে…';

  @override
  String aiMeasureNow(String n) {
    return 'এখন মাপুন ($n বার)';
  }

  @override
  String get aiAccuracyTitle => 'ট্রেনিংয়ে নির্ভুলতা';

  @override
  String get aiTrainingMissing =>
      'ট্রেনিংয়ের ফলাফল এখনও যোগ করা হয়নি। tools/metrics_to_json.py চালালে এখানে দেখা যাবে।';

  @override
  String get aiColClass => 'শ্রেণি';

  @override
  String get aiColPrecision => 'Precision';

  @override
  String get aiColRecall => 'Recall';

  @override
  String get aiAllClasses => 'সব শ্রেণি';

  @override
  String get aiPrecisionExplain =>
      'Precision: AI যতগুলো হ্যাজার্ড বলে, তার কতগুলো আসল। Recall: আসল হ্যাজার্ডের কতগুলো AI খুঁজে পায়। ভ্যালিডেশন ছবিতে মাপা, ঢাকার রাস্তায় নয়।';

  @override
  String aiSource(String source) {
    return 'উৎস: $source';
  }

  @override
  String get locationOffNotAllowed => 'লোকেশন বন্ধ বা অনুমতি নেই।';

  @override
  String gpsError(String error) {
    return 'GPS-এ সমস্যা: $error';
  }

  @override
  String get unmute => 'শব্দ চালু করুন';

  @override
  String get muteVoice => 'ভয়েস বন্ধ করুন';

  @override
  String get endRide => 'যাত্রা শেষ';

  @override
  String get kmh => 'কিমি/ঘণ্টা';

  @override
  String get gpsMoving => 'GPS: চলমান (নির্ভুল)';

  @override
  String get gpsStopped => 'GPS: থেমে আছেন (ব্যাটারি বাঁচছে)';

  @override
  String plusMinusMeters(String m) {
    return '±$m মিটার';
  }

  @override
  String rideExplain(String m) {
    return 'এই গতিতে সামনে $m মিটারের মধ্যে গৃহীত হ্যাজার্ডে সতর্ক করে — প্রতি যাত্রায় প্রতিটি একবার। অফলাইনেও চলে।';
  }

  @override
  String severityShort(String n) {
    return 'গুরুত্ব $n/৫';
  }

  @override
  String get hazardsAhead => 'সামনের হ্যাজার্ড';

  @override
  String noHazardsAhead(String m) {
    return 'সামনে $m মিটারের মধ্যে কোনো গৃহীত হ্যাজার্ড নেই।';
  }

  @override
  String metersShort(String m) {
    return '$m মিটার';
  }

  @override
  String rideSavedCount(String saved, String warned) {
    return 'এই ফোনে $savedটি গৃহীত হ্যাজার্ড · এই যাত্রায় $warnedটিতে সতর্ক করা হয়েছে';
  }

  @override
  String get batteryUnavailable => 'এই ফোনে ব্যাটারির মাত্রা পাওয়া যাচ্ছে না।';

  @override
  String batteryLine(String start, String now, String mins, String rate) {
    return 'ব্যাটারি $start% → $now%, $mins মিনিটে · $rate';
  }

  @override
  String get batteryEstimating => 'হিসাব হচ্ছে (৫ মিনিট লাগে)…';

  @override
  String batteryRate(String rate) {
    return '≈ ঘণ্টায় $rate%';
  }

  @override
  String batteryNote(String n) {
    return 'স্ক্রিন চালু + GPS; থামলে GPS ধীর হয় ($n বার বদলেছে)।';
  }

  @override
  String get recentNoPhoto =>
      'এই ডিটেকশনের ছবি নেই — “রিপোর্ট” থেকে ছবি তুলুন।';

  @override
  String get recentClearTitle => 'সব সাম্প্রতিক ডিটেকশন মুছবেন?';

  @override
  String get recentClearBody =>
      'এগুলো শুধু মনে করিয়ে দেওয়া — কোনো রিপোর্ট মুছবে না।';

  @override
  String get clearAll => 'সব মুছুন';

  @override
  String get recentTitle => 'সাম্প্রতিক ডিটেকশন';

  @override
  String recentExplain(String days) {
    return 'ড্যাশক্যাম যেসব হ্যাজার্ডে সতর্ক করেছে। এগুলো রিপোর্ট নয় — “রিপোর্ট করুন” চেপে জমা না দেওয়া পর্যন্ত কিছু পাঠানো হয় না। $days দিন পরে মুছে যায়।';
  }

  @override
  String get recentEmpty => 'কোনো সাম্প্রতিক ডিটেকশন নেই';

  @override
  String get noGpsThen => 'তখন GPS ছিল না';

  @override
  String get dismiss => 'বাদ দিন';

  @override
  String get reportThis => 'রিপোর্ট করুন';

  @override
  String get mapDefaultStart => 'ঢাকা, বাংলাদেশ';

  @override
  String get mapDefaultDest => 'চট্টগ্রাম, বাংলাদেশ';

  @override
  String get mapTitle => 'নিরাপদ রুট পরিকল্পনা';

  @override
  String mapGpsPoint(String lat, String lng) {
    return 'GPS ($lat, $lng)';
  }

  @override
  String get mapStartHint => 'শুরুর জায়গা (খুঁজুন)…';

  @override
  String get mapDestHint => 'গন্তব্য (খুঁজুন)…';

  @override
  String mapRouteSummary(String km, String min) {
    return '$km কিমি  •  $min মিনিট';
  }

  @override
  String mapSafety(String pct) {
    return '🛡️ নিরাপত্তা: $pct%';
  }

  @override
  String mapCaution(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'সাবধান: এই রুটে $nটি হ্যাজার্ড!',
    );
    return '$_temp0';
  }

  @override
  String get mapSafe => 'নিরাপদ রুট: সামনে কোনো গৃহীত হ্যাজার্ড নেই।';

  @override
  String get logOutQuestion => 'লগ আউট করবেন?';

  @override
  String get officerOverview => 'কর্মকর্তার সারসংক্ষেপ';

  @override
  String get complaintFeed => 'অভিযোগের তালিকা';

  @override
  String get hazardHeatmap => 'হ্যাজার্ড হিটম্যাপ';

  @override
  String get tabOverview => 'সারসংক্ষেপ';

  @override
  String get tabComplaints => 'অভিযোগ';

  @override
  String get tabHeatmap => 'হিটম্যাপ';

  @override
  String welcomeName(String name) {
    return 'স্বাগতম, $name';
  }

  @override
  String get statTotal => 'মোট রিপোর্ট';

  @override
  String get statPending => 'যাচাই বাকি';

  @override
  String get statInProgress => 'মেরামত চলছে';

  @override
  String get statResolved => 'সমাধান হয়েছে';

  @override
  String get activeByType => 'ধরন অনুযায়ী সক্রিয় হ্যাজার্ড';

  @override
  String get urgentPending => 'জরুরি: বেশি গুরুতর, যাচাই বাকি';

  @override
  String get viewAll => 'সব দেখুন';

  @override
  String get noUrgent => 'কোনো জরুরি অভিযোগ বাকি নেই। 🎉';

  @override
  String get sevFilterAll => 'সব গুরুত্ব';

  @override
  String get sevFilterCritical => 'অতি গুরুতর (৫)';

  @override
  String get sevFilterHigh => 'বেশি (৪+)';

  @override
  String get sevFilterModerate => 'মাঝারি (৩)';

  @override
  String get sevFilterLow => 'কম (১-২)';

  @override
  String get searchComplaints => 'আইডি, রাস্তা, ওয়ার্ড বা ধরন দিয়ে খুঁজুন';

  @override
  String get sortPriority => 'সাজান: অগ্রাধিকার';

  @override
  String get sortNewest => 'সাজান: নতুন আগে';

  @override
  String get allWards => 'সব জোন/ওয়ার্ড';

  @override
  String get allStatus => 'সব অবস্থা';

  @override
  String get clear => 'মুছুন';

  @override
  String showingCount(String shown, String total) {
    return '$totalটির মধ্যে $shownটি অভিযোগ দেখানো হচ্ছে';
  }

  @override
  String get noFilterMatch => 'ফিল্টারের সাথে কোনো অভিযোগ মেলেনি।';

  @override
  String peopleConfirmed(String n) {
    return '👥 $n জন নিশ্চিত';
  }

  @override
  String get reusedPhoto => '⚠️ পুরোনো ছবি';

  @override
  String cameraOpenFailed(String error) {
    return 'ক্যামেরা খোলা যায়নি: $error';
  }

  @override
  String gpsAccProgress(String m) {
    return 'GPS ±$m মিটার…';
  }

  @override
  String get setTypeSeverityFirst => 'আগে হ্যাজার্ডের ধরন ও গুরুত্ব ঠিক করুন।';

  @override
  String get setEstimatedDate => 'সম্ভাব্য শেষের তারিখ দিন।';

  @override
  String get stillGettingGps => 'ছবির GPS এখনও নেওয়া হচ্ছে…';

  @override
  String resolvedSnack(String id) {
    return '$id সমাধান হয়েছে — চালকদের ম্যাপ থেকে সরানো হয়েছে; রিপোর্টকারীকে নিশ্চিত করতে বলা হবে।';
  }

  @override
  String updatedSnack(String id, String status) {
    return '$id-এর অবস্থা এখন “$status”।';
  }

  @override
  String inspectionTitle(String id) {
    return 'অভিযোগ যাচাই • $id';
  }

  @override
  String get rowLocation => 'অবস্থান';

  @override
  String get rowGps => 'GPS';

  @override
  String get rowReported => 'রিপোর্টের সময়';

  @override
  String get rowJurisdiction => 'এখতিয়ার';

  @override
  String get rowComplaint => 'অভিযোগ';

  @override
  String get updateRepairStatus => 'মেরামতের অবস্থা হালনাগাদ';

  @override
  String get saveStatusUpdate => 'অবস্থা সংরক্ষণ করুন';

  @override
  String get aiManualReviewNote =>
      'AI কিছু পায়নি — হাতে যাচাইয়ের জন্য পাঠানো হয়েছে। নিচে ধরন ও গুরুত্ব ঠিক করুন।';

  @override
  String aiSummaryLine(String type, String pct, String sev) {
    return 'AI: $type $pct% · গুরুত্ব $sev/৫';
  }

  @override
  String aiDetectionsCount(String n) {
    return '$nটি ডিটেকশন';
  }

  @override
  String modelLine(String v) {
    return 'মডেল: $v';
  }

  @override
  String photoTakenLine(String time, String min) {
    return 'ছবি তোলা $time (জমা $min মিনিট পরে)';
  }

  @override
  String gpsAccLine(String m) {
    return 'GPS ±$m মিটার';
  }

  @override
  String witnessesLine(String n) {
    return '👥 $n জন ঘটনাস্থলে নিশ্চিত করেছেন';
  }

  @override
  String mergedLine(String n) {
    return '$nটি একই রিপোর্ট একত্র করা হয়েছে';
  }

  @override
  String samePhotoLine(String id) {
    return '⚠️ রিপোর্ট $id-এর একই ছবি — ভুয়া হতে পারে';
  }

  @override
  String get offlineCheckLine => 'একই-ছবি যাচাই শুধু অফলাইনে হয়েছে';

  @override
  String get hazardType => 'হ্যাজার্ডের ধরন';

  @override
  String get selectType => 'ধরন বাছুন';

  @override
  String get severityWord => 'গুরুত্ব';

  @override
  String get correctionNote =>
      'কর্মকর্তার সংশোধন হিসেবে সংরক্ষিত হবে (AI-র ফল রাখা থাকবে)।';

  @override
  String correctedOn(String date) {
    return '$date-এ কর্মকর্তা সংশোধন করেছেন';
  }

  @override
  String reopenedByReporter(String n) {
    return '🔁 রিপোর্টকারী $n বার আবার খুলেছেন';
  }

  @override
  String lastAt(String date) {
    return 'সর্বশেষ $date';
  }

  @override
  String get estimatedDate => 'সম্ভাব্য শেষের তারিখ';

  @override
  String get tapToSelect => 'বাছতে চাপুন';

  @override
  String get contractorNote => 'ঠিকাদার / কার্যাদেশের নোট';

  @override
  String get contractorHint => 'যেমন মেসার্স রহমান বিল্ডার্স, WO-2291';

  @override
  String repairedAtLine(String date) {
    return 'মেরামত $date';
  }

  @override
  String proofGpsLine(String m) {
    return 'প্রমাণের GPS ±$m মিটার';
  }

  @override
  String get retake => 'আবার তুলুন';

  @override
  String proofRequired(String m) {
    return 'আবশ্যক: ঘটনাস্থলে তোলা মেরামতের পরের ছবি (শুধু ক্যামেরা, রিপোর্টের $m মিটারের মধ্যে)।';
  }

  @override
  String get takeProofPhoto => 'প্রমাণের ছবি তুলুন';

  @override
  String proofOk(String time, String acc, String dist) {
    return '✓ প্রমাণ ঠিক আছে: $time · GPS ±$acc মিটার, রিপোর্ট থেকে $dist মিটার';
  }

  @override
  String get proofExplain =>
      'মেরামতের সময় = প্রমাণের ছবির সময়। “মেরামত হয়েছে” সংরক্ষণ করলে হ্যাজার্ডটি চালকদের ম্যাপ-সতর্কতা থেকে সরে যায়; রিপোর্টকারীকে মেরামত নিশ্চিত করতে বলা হয়।';

  @override
  String get authAuto => 'আপনার অবস্থান থেকে নিজে থেকে নির্ধারিত';

  @override
  String get authFromAddress => 'ঠিকানা থেকে (সংরক্ষিত সীমানার বাইরে)';

  @override
  String get authOutside => 'সিটি কর্পোরেশনের বাইরে';

  @override
  String photoMissing(String error) {
    return 'তোলা ছবিটি পাওয়া যাচ্ছে না: $error';
  }

  @override
  String cantReadPhoto(String error) {
    return 'ছবিটি পড়া যায়নি: $error';
  }

  @override
  String aiFailed(String error) {
    return 'AI বিশ্লেষণ ব্যর্থ: $error';
  }

  @override
  String aiFailedModel(String error) {
    return 'AI বিশ্লেষণ ব্যর্থ: মডেল লোড হয়নি ($error)।';
  }

  @override
  String get aiFailedDecode => 'AI বিশ্লেষণ ব্যর্থ: ছবিটি পড়া যায়নি।';

  @override
  String get photoTooDark => 'ছবিটি খুব অন্ধকার বা ফাঁকা।';

  @override
  String get locationOffSettings =>
      'লোকেশন বন্ধ বা অনুমতি নেই। রিপোর্ট করতে সেটিংসে নগরসেবার জন্য লোকেশন চালু করুন।';

  @override
  String get noGpsFix =>
      'GPS পাওয়া যায়নি — খোলা জায়গায় গিয়ে “ভালো GPS-এর অপেক্ষা” চাপুন।';

  @override
  String gpsOnly(String acc, String max) {
    return 'GPS মাত্র ±$acc মিটার (দরকার ≤ $max মিটার)।';
  }

  @override
  String get boundariesNotLoaded =>
      'সীমানা লোড হয়নি — আনুমানিক এলাকা ব্যবহার হচ্ছে';

  @override
  String authorityFailed(String error) {
    return 'সিটি কর্পোরেশন নির্ধারণ করা যায়নি ($error)';
  }

  @override
  String get addressFailed => 'ঠিকানা পাওয়া যায়নি, স্থানাঙ্ক ব্যবহার হচ্ছে';

  @override
  String get blockTakePhoto => 'আগে হ্যাজার্ডের ছবি তুলুন।';

  @override
  String get blockCheckingPhoto => 'ছবি যাচাই হচ্ছে…';

  @override
  String get blockAnalysing => 'অপেক্ষা করুন — ছবি এখনও বিশ্লেষণ হচ্ছে।';

  @override
  String get blockNoAiResult =>
      'AI-র কোনো ফল নেই — আবার ছবি তুলুন, অথবা “হাতে যাচাইয়ের জন্য পাঠান” টিক দিন।';

  @override
  String get blockNotAnalysed => 'ছবিটি বিশ্লেষণ হয়নি — আবার তুলুন।';

  @override
  String get blockLocationNeeded => 'রিপোর্ট করতে অবস্থান লাগবে।';

  @override
  String blockWaitingGpsNeed(String acc, String max) {
    return 'GPS-এর অপেক্ষা (±$acc মিটার, দরকার ≤ $max মিটার)…';
  }

  @override
  String blockGpsWeak(String acc, String max) {
    return 'GPS ±$acc মিটার — ভালো GPS-এর অপেক্ষা করুন (≤ $max মিটার)।';
  }

  @override
  String get blockAuthority => 'আপনার অবস্থান থেকে কর্তৃপক্ষ নির্ধারণ হচ্ছে…';

  @override
  String get confirmReport => 'আপনার রিপোর্ট নিশ্চিত করুন';

  @override
  String get sumType => 'ধরন';

  @override
  String get sumSeverity => 'গুরুত্ব';

  @override
  String get sumAddress => 'ঠিকানা';

  @override
  String get sumAuthority => 'কর্তৃপক্ষ';

  @override
  String get sumComplaint => 'অভিযোগ';

  @override
  String get noneDash => '— (নেই)';

  @override
  String get edit => 'সম্পাদনা';

  @override
  String get submit => 'জমা দিন';

  @override
  String get notLoggedIn => 'আপনি লগইন করা নেই — রিপোর্ট করতে আবার লগইন করুন।';

  @override
  String ownDuplicate(String id) {
    return 'আপনি এই হ্যাজার্ড আগেই রিপোর্ট করেছেন ($id)।';
  }

  @override
  String get saveFailedTitle => 'রিপোর্ট সংরক্ষণ করা যায়নি';

  @override
  String errorDetail(String error) {
    return 'সমস্যা: $error';
  }

  @override
  String get savedNoSync => 'ফোনে সংরক্ষিত। (অনলাইন sync চালু নেই।)';

  @override
  String get savedOffline => 'ফোনে সংরক্ষিত — অনলাইনে এলে পাঠানো হবে।';

  @override
  String uploadedTo(String authority) {
    return '$authority-এ পাঠানো হয়েছে।';
  }

  @override
  String uploadFailed(String error) {
    return 'ফোনে সংরক্ষিত, পাঠানো যায়নি: $error (নিজে থেকে আবার চেষ্টা হবে)।';
  }

  @override
  String get uploadFailedUnknown => 'সার্ভারে সাইন-ইন নেই, অথবা সময় শেষ';

  @override
  String mergedBody(String id, String n) {
    return 'এই হ্যাজার্ড কাছেই আগে রিপোর্ট হয়েছে ($id)। আপনার রিপোর্ট নিশ্চিতকরণ হিসেবে যোগ হয়েছে — এখন $nটি রিপোর্টে নিশ্চিত।';
  }

  @override
  String manualSentBody(String authority) {
    return 'হাতে যাচাইয়ের জন্য $authority-এ পাঠানো হয়েছে। একজন কর্মকর্তা ধরন ও গুরুত্ব ঠিক করবেন।';
  }

  @override
  String sentBody(String authority) {
    return '$authority-এ পাঠানো হয়েছে। অবস্থা: পর্যালোচনার অপেক্ষায়। কর্মকর্তা গ্রহণ করলে হ্যাজার্ড ম্যাপে দেখাবে।';
  }

  @override
  String get notPersisted =>
      '⚠️ ফোনের স্টোরেজে লেখা হয়েছে কি না নিশ্চিত করা যায়নি — পাঠানো পর্যন্ত অ্যাপ খোলা রাখুন।';

  @override
  String get reportSubmitted => 'রিপোর্ট জমা হয়েছে';

  @override
  String get viewInMyReports => 'আমার রিপোর্টে দেখুন';

  @override
  String get ok => 'ঠিক আছে';

  @override
  String get unknownManual => 'অজানা — হাতে যাচাই';

  @override
  String lookingUpAddress(String coords) {
    return '$coords (ঠিকানা খোঁজা হচ্ছে…)';
  }

  @override
  String get reportTitle => 'রাস্তার হ্যাজার্ড রিপোর্ট';

  @override
  String get reportIntro =>
      'ঘটনাস্থলে হ্যাজার্ডের পরিষ্কার ছবি তুলুন — শুধু ক্যামেরা, গ্যালারি থেকে নয়। AI ধরন ও গুরুত্ব ঠিক করে; আপনার অবস্থান নিজে থেকে যোগ হয়।';

  @override
  String get takePhoto => 'ছবি তুলুন';

  @override
  String photoValidFor(String time, String min) {
    return '📷 $time · $min মিনিট বৈধ';
  }

  @override
  String get analyzingPhoto => 'ছবি বিশ্লেষণ হচ্ছে…';

  @override
  String get hazardCategoryAi => 'হ্যাজার্ডের ধরন (AI)';

  @override
  String hazardsFoundMostSevere(String n) {
    return '$nটি হ্যাজার্ড পাওয়া গেছে — সবচেয়ে গুরুতরটি নেওয়া হয়েছে।';
  }

  @override
  String get severityAi => 'গুরুত্ব (AI)';

  @override
  String why(String text) {
    return 'কেন: $text';
  }

  @override
  String get aiFailedTitle => 'AI বিশ্লেষণ ব্যর্থ';

  @override
  String get noHazardDetected => 'কোনো হ্যাজার্ড পাওয়া যায়নি';

  @override
  String get retakeOrManual =>
      'আবার ছবি তুলুন, অথবা হাতে যাচাইয়ের জন্য পাঠান।';

  @override
  String get retakeCloser => 'আরও কাছ থেকে ও ভালো আলোয় আবার ছবি তুলুন।';

  @override
  String get sendManualReview => 'হাতে যাচাইয়ের জন্য পাঠান';

  @override
  String get manualReviewSub =>
      'একজন কর্মকর্তা ছবি দেখে ধরন ও গুরুত্ব ঠিক করবেন।';

  @override
  String get locationWord => 'অবস্থান';

  @override
  String get whereSeen => 'যেখানে হ্যাজার্ড দেখা গেছে';

  @override
  String yourLocationAcc(String acc) {
    return 'আপনার অবস্থান · ±$acc মিটার';
  }

  @override
  String get useCurrentLocation =>
      'তখন GPS দুর্বল ছিল — আমার এখনকার অবস্থান নিন';

  @override
  String waitBetterGps(String max) {
    return 'ভালো GPS-এর অপেক্ষা (দরকার ≤ $max মিটার)';
  }

  @override
  String get authorityWord => 'কর্তৃপক্ষ';

  @override
  String get detectedFromLocation => 'আপনার অবস্থান থেকে নির্ধারণ হচ্ছে…';

  @override
  String get complaintLabel => 'অভিযোগ (ঐচ্ছিক, তবে কর্মকর্তার কাজে লাগে)';

  @override
  String get complaintHint =>
      'সমস্যাটি সংক্ষেপে লিখুন — কতদিন ধরে, কাদের সমস্যা হচ্ছে…';

  @override
  String get submitting => 'জমা হচ্ছে…';

  @override
  String get reviewAndSubmit => 'দেখে জমা দিন';

  @override
  String savedToRecent(String type) {
    return '$type সাম্প্রতিক ডিটেকশনে সংরক্ষিত';
  }

  @override
  String get stopVehicleFirst =>
      'আগে গাড়ি থামান — তারপর সাম্প্রতিক ডিটেকশন থেকে রিপোর্ট করুন';

  @override
  String get couldntCapture => 'ছবি তোলা যায়নি';

  @override
  String get reportSubmittedTick => '✓ রিপোর্ট জমা হয়েছে';

  @override
  String voiceAlertsLang(String lang) {
    return 'ভয়েস সতর্কতা: $lang (এই সেশনে)';
  }

  @override
  String get banglaVoiceMissing =>
      'এই ফোনে বাংলা ভয়েস নেই — ইংরেজি ব্যবহার হচ্ছে। সেটিংস › Text-to-speech থেকে ইনস্টল করুন।';

  @override
  String get modelFailedDetectionOff => 'AI মডেল লোড হয়নি — শনাক্তকরণ বন্ধ';

  @override
  String get retry => 'আবার চেষ্টা';

  @override
  String modelFailedShort(String error) {
    return 'মডেল ব্যর্থ: $error';
  }

  @override
  String get loadingModel => 'মডেল লোড হচ্ছে…';

  @override
  String get startingDashcam => 'ড্যাশক্যাম চালু হচ্ছে…';

  @override
  String sensitivity(String pct) {
    return 'সংবেদনশীলতা $pct%';
  }

  @override
  String get stopToReport => 'রিপোর্টে থামুন';

  @override
  String warningAhead(String type) {
    return 'সতর্কতা: সামনে $type!';
  }

  @override
  String dashcamCardDetail(String sev, String pct, String model) {
    return 'গুরুত্ব $sev/৫ • AI $pct% • মডেল $model • নিরাপদ দূরত্ব রাখুন';
  }

  @override
  String get savedReportWhenStop =>
      'সাম্প্রতিক ডিটেকশনে সংরক্ষিত — থামার পর রিপোর্ট করুন';

  @override
  String get frameTooDark => 'খুব অন্ধকার / ক্যামেরা ঢাকা';

  @override
  String get frameUniform => 'দৃশ্য একরঙা / ক্যামেরা ঢাকা';

  @override
  String get blurTitle => 'মুখ ও নম্বর প্লেট ঝাপসা করুন';

  @override
  String get blurUndo => 'ফিরিয়ে নিন';

  @override
  String get blurHint =>
      'নম্বর প্লেট বা ব্যক্তিগত কিছুর উপর আঙুল টেনে ঝাপসা করুন, অথবা ট্যাপ করে বক্স যোগ করুন। ফোন যেসব মুখ খুঁজে পায় সেগুলো নিজে থেকেই ঝাপসা হয়।';

  @override
  String get blurFaceLocked => 'মুখ — সবসময় ঝাপসা';

  @override
  String get blurRemove => 'এই ঝাপসা সরান';

  @override
  String blurCounts(String faces, String areas) {
    return '$facesটি মুখ · $areasটি জায়গা ঝাপসা';
  }

  @override
  String get blurDone => 'হয়ে গেছে';

  @override
  String get blurAreasButton => 'মুখ / নম্বর প্লেট ঝাপসা করুন';

  @override
  String facesBlurredNote(String n) {
    return '$nটি মুখ নিজে থেকে ঝাপসা করা হয়েছে';
  }

  @override
  String get noFacesFound =>
      'কোনো মুখ পাওয়া যায়নি — নম্বর প্লেট দেখা গেলে নিজে ঝাপসা করুন';

  @override
  String get faceCheckFailed =>
      'মুখ খোঁজা যায়নি — মানুষ দেখা গেলে নিজে ঝাপসা করুন';

  @override
  String get privacyOnlyBlurredUploaded =>
      'শুধু ঝাপসা করা ছবিই পাঠানো হয়। মূল ছবি এই ফোনে থাকে এবং পাঠানোর পর মুছে যায়।';

  @override
  String get officerBlurButton => 'একটি জায়গা ঝাপসা করুন';

  @override
  String get officerBlurSaved =>
      'ঝাপসা ছবি সংরক্ষিত — আপলোডের পর পুরোনো ছবি সার্ভার থেকে মুছে যাবে।';

  @override
  String get photoNotAvailable => 'ছবিটি এখনও এই ফোনে নেই।';

  @override
  String get privacyTitle => 'গোপনীয়তা';

  @override
  String get privCollectTitle => 'আমরা কী সংগ্রহ করি';

  @override
  String get privCollectBody =>
      '• হ্যাজার্ডের ছবি — মুখ আপনার ফোনেই ঝাপসা হয়, আর আপনি নম্বর প্লেট ঝাপসা করতে পারেন।\n• হ্যাজার্ডের GPS অবস্থান, তার নির্ভুলতা ও সময়।\n• আপনার অভিযোগের লেখা (লিখলে)।\n• ছবির জন্য AI-র ফলাফল।\n• আপনার অ্যাকাউন্টের ইমেইল ও নাম।\n• “আমিও দেখেছি” চাপলে: তখনকার আপনার GPS অবস্থান।';

  @override
  String get privWhyTitle => 'কেন';

  @override
  String get privWhyBody =>
      'প্রতিটি অভিযোগ সঠিক সিটি কর্পোরেশনে পাঠাতে, কর্মকর্তারা যেন হ্যাজার্ড খুঁজে মেরামত করতে পারেন, ভুয়া বা একই রিপোর্ট ঠেকাতে, এবং গৃহীত হ্যাজার্ড সম্পর্কে অন্যদের সতর্ক করতে।';

  @override
  String get privWhoTitle => 'কে দেখতে পারে';

  @override
  String get privWhoBody =>
      '• দায়িত্বপ্রাপ্ত সিটি কর্পোরেশনের কর্মকর্তারা: পুরো রিপোর্ট।\n• নগরসেবার অন্য ব্যবহারকারীরা: হ্যাজার্ড, তার ঝাপসা ছবি, ঠিকানা ও অবস্থা — কখনো আপনার নাম বা ইমেইল নয়।\n• আর কেউ নয়। আপনার তথ্য বিক্রি বা বিজ্ঞাপনদাতাদের দেওয়া হয় না।\nতথ্য Google Firebase (Firestore)-এ সংরক্ষিত।';

  @override
  String get privHowLongTitle => 'কতদিন রাখা হয়';

  @override
  String privHowLongBody(String days) {
    return '• মূল, ঝাপসা না করা ছবি: শুধু আপনার ফোনে, রিপোর্ট পাঠানোর সাথে সাথে মুছে যায়।\n• ড্যাশক্যামের “সাম্প্রতিক ডিটেকশন”: শুধু আপনার ফোনে, $days দিন পরে মুছে যায়।\n• সার্ভারের রিপোর্ট: যতক্ষণ না আপনি সেগুলো বা আপনার অ্যাকাউন্ট মুছছেন। অ্যাকাউন্ট মুছলে আপনার অপেক্ষমাণ রিপোর্ট মুছে যায়; কর্তৃপক্ষ ইতিমধ্যে যেগুলো গ্রহণ করেছে সেগুলো হ্যাজার্ডের পাবলিক রেকর্ড হিসেবে থাকে, আপনার নাম ও অভিযোগের লেখা বাদ দিয়ে।';
  }

  @override
  String get privAiTitle => 'AI উন্নত করা';

  @override
  String get privAiToggle => 'আমার রিপোর্টের ছবি দিয়ে AI উন্নত করা যাবে';

  @override
  String get privAiToggleSub =>
      'ডিফল্টভাবে বন্ধ। এখন থেকে পাঠানো রিপোর্টে প্রযোজ্য; শুধু ঝাপসা করা ছবি ব্যবহার হয়।';

  @override
  String get privDeleteTitle => 'আমার অ্যাকাউন্ট ও তথ্য মুছুন';

  @override
  String get privDeleteBody =>
      'আপনার অ্যাকাউন্ট, অপেক্ষমাণ রিপোর্ট ও তাদের ছবি, আপনার “আমিও দেখেছি” নিশ্চিতকরণ এবং এই ফোনে রাখা সব কিছু মুছে যাবে। গৃহীত রিপোর্টগুলো আপনার নাম ও লেখা ছাড়া হ্যাজার্ডের পাবলিক রেকর্ড হিসেবে থাকবে। এটি আর ফেরানো যাবে না।';

  @override
  String get privDeleteButton => 'আমার অ্যাকাউন্ট ও তথ্য মুছুন';

  @override
  String get privDeleteConfirmTitle => 'সব মুছে ফেলবেন?';

  @override
  String get privDeleteConfirmBody =>
      'নিশ্চিত করতে আপনার পাসওয়ার্ড দিন। অনলাইনে থাকতে হবে।';

  @override
  String get privDeleteGo => 'চিরতরে মুছুন';

  @override
  String get privDeleting => 'মুছে ফেলা হচ্ছে…';

  @override
  String get privDeleted => 'আপনার অ্যাকাউন্ট ও তথ্য মুছে ফেলা হয়েছে।';

  @override
  String privDeleteFailed(String error) {
    return 'মুছে ফেলা যায়নি: $error';
  }

  @override
  String get privDeleteOffline =>
      'আপনি অফলাইনে — অ্যাকাউন্ট মুছতে ইন্টারনেটে যুক্ত হোন।';

  @override
  String get privOfficerNote =>
      'কর্মকর্তার অ্যাকাউন্ট আপনার সিটি কর্পোরেশনের প্রশাসক পরিচালনা করেন।';

  @override
  String get aiConsentLine =>
      'রিপোর্টকারী এই ছবি দিয়ে AI উন্নত করার অনুমতি দিয়েছেন';

  @override
  String blurredLine(String faces, String areas) {
    return '$facesটি মুখ ও $areasটি জায়গা ঝাপসা';
  }

  @override
  String get deletedUser => 'মুছে ফেলা ব্যবহারকারী';

  @override
  String get appVersionRow => 'সংস্করণ';

  @override
  String get evalUnlockedSnack => 'মূল্যায়নের টুল চালু হয়েছে';

  @override
  String evalTapsLeft(String n) {
    return 'মূল্যায়নের টুলের জন্য আরও $n বার চাপুন';
  }

  @override
  String get evalToolsTitle => 'মূল্যায়নের টুল';

  @override
  String get evalToolsSub =>
      'প্রজেক্ট রিপোর্টের জন্য: মাঠ-পরীক্ষা, বেঞ্চমার্ক, ব্যবহার-জরিপ';

  @override
  String get evalToolsNote =>
      'এখানের সব কিছু এই ফোনেই থাকে, যতক্ষণ না আপনি CSV হিসেবে পাঠান।';

  @override
  String get exportCsv => 'CSV পাঠান';

  @override
  String get nothingToExport => 'এখনও কিছু রেকর্ড হয়নি।';

  @override
  String get fieldTestTitle => 'মাঠ-পরীক্ষা';

  @override
  String get fieldTestSub => 'আসল রাস্তার ছবি তুলে চিহ্নিত করুন আসলে কী আছে';

  @override
  String get fieldTestIntro =>
      'ছবি তুলুন, তারপর চাপুন ছবিতে আসলে কী আছে। অ্যাপ AI-র উত্তর, নিশ্চয়তা ও গতি, GPS এবং আলো রেকর্ড করে। ছবি এই ফোনেই থাকে।';

  @override
  String get ftTakePhoto => 'পরীক্ষার ছবি তুলুন';

  @override
  String ftAiSays(String answer) {
    return 'AI বলছে: $answer';
  }

  @override
  String get ftNone => 'কোনো হ্যাজার্ড নেই';

  @override
  String get ftWhatIsThere => 'ছবিতে আসলে কী আছে?';

  @override
  String get ftLighting => 'আলো';

  @override
  String get ftDay => 'দিন';

  @override
  String get ftNight => 'রাত';

  @override
  String ftSaved(String n) {
    return 'সংরক্ষিত (এ পর্যন্ত $nটি ছবি)';
  }

  @override
  String ftSummary(String n, String pct, String ms) {
    return '$nটি ছবি · $pct% সঠিক · গড় $ms মি.সে.';
  }

  @override
  String get ftCorrect => 'সঠিক';

  @override
  String get ftWrong => 'ভুল';

  @override
  String get ftDelete => 'এই পরীক্ষার ছবি মুছুন';

  @override
  String get ftAnalyzing => 'AI চলছে…';

  @override
  String get benchTitle => 'পারফরম্যান্স বেঞ্চমার্ক';

  @override
  String get benchSub =>
      '১০০ ফ্রেমে মডেলের গতি, গাড়ি চালানোর সময় ব্যাটারি খরচ';

  @override
  String benchFramesTitle(String n) {
    return 'গতি: $nটি ফ্রেম';
  }

  @override
  String benchFramesBody(String n, String w) {
    return 'বান্ডেল করা গর্তের ছবিতে মডেল $n বার চালায় ($w বার গরম করার পর) এবং প্রতিটির সময় মাপে।';
  }

  @override
  String get benchRun => 'চালান';

  @override
  String benchRunning(String done, String total) {
    return 'চলছে… $done/$total';
  }

  @override
  String benchResult(String avg, String min, String max, String p95, String fps,
      String delegate) {
    return 'গড় $avg মি.সে. · সর্বনিম্ন $min · সর্বোচ্চ $max · p95 $p95 · ≈$fps FPS · $delegate';
  }

  @override
  String benchBatteryTitle(String min) {
    return 'ব্যাটারি: $min মিনিটের ড্যাশক্যাম সেশন';
  }

  @override
  String benchBatteryBody(String min) {
    return '$min মিনিট শনাক্তকরণসহ ড্যাশক্যাম চালিয়ে ব্যাটারি কতটা কমে তা মাপে। আগে চার্জার খুলে নিন। iPhone ১% ধাপে ব্যাটারি জানায়, তাই ছোট সেশনে এটি মোটামুটি হিসাব।';
  }

  @override
  String get benchStart => 'শুরু করুন';

  @override
  String benchBatteryResult(String start, String end, String min, String rate,
      String avg, String fps) {
    return 'ব্যাটারি $start% → $end%, $min মিনিটে (≈ঘণ্টায় $rate%) · গড় $avg মি.সে. · $fps FPS';
  }

  @override
  String get benchCharging => 'সঠিক ব্যাটারি পরীক্ষার জন্য চার্জার খুলে নিন।';

  @override
  String get benchHistory => 'আগের পরীক্ষা';

  @override
  String benchSessionBanner(String left) {
    return 'ব্যাটারি পরীক্ষা: আর $left';
  }

  @override
  String benchSessionStopped(String min) {
    return 'ব্যাটারি পরীক্ষা আগে থেমেছে — $min মিনিট সংরক্ষিত।';
  }

  @override
  String get susTitle => 'ব্যবহার-জরিপ (SUS)';

  @override
  String get susSub => '১০টি প্রশ্ন · ফোনটি অংশগ্রহণকারীর হাতে দিন';

  @override
  String get susIntro =>
      'নগরসেবা ব্যবহার করার পর উত্তর দিন। কোনো উত্তর ঠিক বা ভুল নয়।';

  @override
  String susParticipant(String id) {
    return 'অংশগ্রহণকারী $id';
  }

  @override
  String get susQ1 => 'আমার মনে হয় আমি এই অ্যাপটি প্রায়ই ব্যবহার করতে চাইব।';

  @override
  String get susQ2 => 'অ্যাপটি অকারণে জটিল মনে হয়েছে।';

  @override
  String get susQ3 => 'অ্যাপটি ব্যবহার করা সহজ মনে হয়েছে।';

  @override
  String get susQ4 =>
      'এই অ্যাপ ব্যবহার করতে আমার কোনো প্রযুক্তি-জানা মানুষের সাহায্য লাগবে বলে মনে হয়।';

  @override
  String get susQ5 =>
      'অ্যাপের বিভিন্ন সুবিধা ভালোভাবে একসাথে কাজ করে বলে মনে হয়েছে।';

  @override
  String get susQ6 => 'অ্যাপটিতে অনেক অসামঞ্জস্য আছে বলে মনে হয়েছে।';

  @override
  String get susQ7 =>
      'আমার ধারণা বেশির ভাগ মানুষ খুব দ্রুত এই অ্যাপ ব্যবহার করা শিখে যাবে।';

  @override
  String get susQ8 => 'অ্যাপটি ব্যবহার করা খুব ঝামেলার মনে হয়েছে।';

  @override
  String get susQ9 => 'অ্যাপটি ব্যবহার করার সময় আমি খুব আত্মবিশ্বাসী ছিলাম।';

  @override
  String get susQ10 =>
      'এই অ্যাপ ব্যবহার শুরু করার আগে আমাকে অনেক কিছু শিখতে হয়েছে।';

  @override
  String get susScale1 => 'একদম একমত নই';

  @override
  String get susScale2 => 'একমত নই';

  @override
  String get susScale3 => 'নিরপেক্ষ';

  @override
  String get susScale4 => 'একমত';

  @override
  String get susScale5 => 'পুরোপুরি একমত';

  @override
  String get susSubmit => 'উত্তর জমা দিন';

  @override
  String susAnswerAll(String n) {
    return 'সব ১০টি প্রশ্নের উত্তর দিন (আর $nটি বাকি)।';
  }

  @override
  String susThanks(String score, String adjective) {
    return 'ধন্যবাদ! স্কোর: $score ($adjective)';
  }

  @override
  String get susNext => 'পরের অংশগ্রহণকারী';

  @override
  String susResults(String n, String mean, String sd) {
    return '$nটি উত্তর · গড় SUS $mean (SD $sd)';
  }

  @override
  String get susStart => 'জরিপ শুরু করুন';

  @override
  String susQuestionOf(String n) {
    return '১০টির মধ্যে $n নম্বর প্রশ্ন';
  }

  @override
  String get appearance => 'চেহারা';

  @override
  String get themeSystem => 'ফোনের মতো';

  @override
  String get themeLight => 'হালকা';

  @override
  String get themeDark => 'গাঢ়';

  @override
  String get themeNote =>
      '“ফোনের মতো” বাছলে ফোনের হালকা/গাঢ় মোড অনুযায়ী বদলায়। ক্যামেরার স্ক্রিন সবসময় গাঢ় থাকে।';

  @override
  String get banglaDigits => 'বাংলা অঙ্ক (১২৩)';

  @override
  String get banglaDigitsSub =>
      'ভাষা বাংলা হলে সংখ্যা, তারিখ ও সময় বাংলা অঙ্কে দেখান';

  @override
  String get switchLanguage => 'ভাষা বদলান';

  @override
  String get stNoFrame => 'এখনও কোনো ফ্রেম বিশ্লেষণ হয়নি';

  @override
  String stSaveFailed(String error) {
    return 'সংরক্ষণ ব্যর্থ: $error';
  }

  @override
  String get stRunning => 'গর্তের ছবিতে সেলফ-টেস্ট চলছে…';

  @override
  String get stTitle => 'মডেলের সেলফ-টেস্ট';

  @override
  String get stShareInput => 'ইনপুট PNG শেয়ার করুন';

  @override
  String get close => 'বন্ধ করুন';

  @override
  String stFailed(String error) {
    return 'সেলফ-টেস্ট ব্যর্থ: $error';
  }

  @override
  String get chooseLanguageTitle => 'ভাষা বেছে নিন\nChoose your language';

  @override
  String get chooseLanguageSub =>
      'আপনি পরে সেটিংসে বদলাতে পারবেন।\nYou can change it later in Settings.';

  @override
  String get changeLanguageLink => 'ভাষা বদলান / Change language';

  @override
  String get loadingProfile => 'আপনার প্রোফাইল লোড হচ্ছে…';

  @override
  String get viewInstructionsAgain => 'নির্দেশনা আবার দেখুন';

  @override
  String get done => 'শেষ';

  @override
  String get offPage1Title => 'আপনার শহরের অভিযোগ';

  @override
  String get offPage1Body =>
      'আপনার সিটি কর্পোরেশনের নাগরিক রিপোর্টগুলো “অভিযোগ” ট্যাবে আসে, অগ্রাধিকার অনুযায়ী সাজানো: গুরুত্ব, কতজন নিশ্চিত করেছেন, আর কতদিন ধরে খোলা।\n\n“সারসংক্ষেপ”-এ জরুরি রিপোর্ট ও আপনার জবাবদিহির হিসাব দেখা যায়।';

  @override
  String get offPage2Title => 'যাচাই করে গ্রহণ';

  @override
  String get offPage2Body =>
      'রিপোর্ট খুলে ছবি (মুখ আগেই ঝাপসা), AI-র প্রস্তাব ও নিশ্চয়তা, GPS অবস্থান ও নাগরিকের অভিযোগ দেখুন।\n\nAI ধরন বা গুরুত্ব ভুল বললে সংশোধন করুন — আপনার সংশোধন রেকর্ড হয়। গ্রহণ করতে “চলমান” বেছে সম্ভাব্য শেষের তারিখ দিন।';

  @override
  String get offPage3Title => 'প্রমাণসহ মেরামত';

  @override
  String offPage3Body(String m) {
    return 'কাজ শেষ হলে “মেরামত হয়েছে” বেছে ঘটনাস্থলে ছবি তুলুন — রিপোর্টের $m মিটারের মধ্যে। গ্যালারির ছবি নেওয়া হয় না।\n\nএরপর নাগরিককে জিজ্ঞেস করা হয় সত্যিই ঠিক হয়েছে কি না। না হলে আবার খোলে এবং আপনার স্কোরকার্ডে গোনা হয়।';
  }

  @override
  String get offPage4Title => 'আসল হ্যাজার্ড নয়?';

  @override
  String get offPage4Body =>
      'রিপোর্ট ভুল হলে ধরন সংশোধন করুন, অথবা নোটসহ “অপেক্ষমাণ”-এ ফেরত পাঠান — আলাদা “প্রত্যাখ্যাত” অবস্থা নেই। আগে ব্যবহার করা ছবির রিপোর্টে ⚠️ চিহ্ন থাকে।\n\nছবি ও অবস্থান শুধু মেরামতের কাজের জন্য। মুখ নিজে থেকে ঝাপসা হয়; নম্বর প্লেটের জন্য “একটি জায়গা ঝাপসা করুন” ব্যবহার করুন।';

  @override
  String get offConsent => 'আমি বুঝেছি';

  @override
  String get rideLocServiceOff =>
      'লোকেশন সার্ভিস বন্ধ। সেটিংস › Privacy & Security › Location Services থেকে চালু করুন।';

  @override
  String get rideLocDenied =>
      'যাত্রা মোডে নগরসেবার আপনার অবস্থান লাগবে। “অবস্থান চালু করুন” চাপুন।';

  @override
  String get rideLocDeniedForever =>
      'নগরসেবার জন্য লোকেশন অনুমতি নেই। সেটিংস › NogorSheba › Location খুলে “While Using the App” বাছুন।';

  @override
  String get openSettings => 'সেটিংস খুলুন';

  @override
  String get allowLocation => 'অবস্থান চালু করুন';

  @override
  String get rideCheckingLocation => 'লোকেশনের অনুমতি দেখা হচ্ছে…';

  @override
  String get rideNoFixYet =>
      'এখনও GPS পাওয়া যায়নি — খোলা জায়গায় বা জানালার কাছে যান। যাত্রা মোড চেষ্টা চালিয়ে যাচ্ছে।';

  @override
  String rideGpsWeak(String m) {
    return 'GPS দুর্বল (±$m মিটার) — সতর্কতা দেরিতে আসতে পারে।';
  }

  @override
  String get rideActive => 'যাত্রা মোড চালু';

  @override
  String get rideNoCached =>
      'এখনও কোনো গৃহীত হ্যাজার্ড এই ফোনে নেই — নতুনগুলো sync হলে যাত্রা মোড সতর্ক করবে।';

  @override
  String rideNearbyCount(int count, String n) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'কাছে $nটি হ্যাজার্ড',
    );
    return '$_temp0';
  }

  @override
  String rideOpenFailed(String error) {
    return 'যাত্রা মোড চালু করা যায়নি: $error';
  }

  @override
  String get toneUrgent => 'জরুরি';

  @override
  String get statusRejected => 'বাতিল';

  @override
  String get statusReopened => 'আবার খোলা';

  @override
  String severityBadge(String level, String n) {
    return '$level · $n/৫';
  }

  @override
  String severityA11y(String level, String n) {
    return 'গুরুত্ব: $level, ৫-এর মধ্যে $n';
  }

  @override
  String statusA11y(String status) {
    return 'অবস্থা: $status';
  }

  @override
  String get stepDone => 'সম্পন্ন';

  @override
  String get stepCurrent => 'এখনকার ধাপ';

  @override
  String get stepUpcoming => 'এখনো হয়নি';

  @override
  String get loadingLabel => 'লোড হচ্ছে…';

  @override
  String get errorTitle => 'কিছু একটা সমস্যা হয়েছে';

  @override
  String get errorBodyNetwork => 'ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করুন।';

  @override
  String get emptyComplaintsTitle => 'এখনো কোনো অভিযোগ নেই';

  @override
  String get emptyComplaintsBody =>
      'প্রথম অভিযোগ পাঠাতে + রিপোর্ট চাপুন। এক মিনিটের মতো লাগে।';

  @override
  String get dsTitle => 'ডিজাইন সিস্টেম';

  @override
  String get dsTypography => 'লেখার মাপ';

  @override
  String get dsColors => 'অবস্থার রঙ';

  @override
  String get dsButtons => 'বোতাম';

  @override
  String get dsStatus => 'অবস্থা ও গুরুত্ব';

  @override
  String get dsCards => 'রিপোর্ট কার্ড';

  @override
  String get dsTimeline => 'ধাপের সময়রেখা';

  @override
  String get dsStates => 'খালি, সমস্যা ও লোড হওয়া';

  @override
  String get dsSampleTitle => 'রাস্তায় খোলা ম্যানহোল';

  @override
  String get dsSampleBody =>
      'কয়েক সেকেন্ডে রাস্তার বিপদ জানান। সিটি কর্পোরেশন আপনার রিপোর্ট দেখে মেরামত করবে।';

  @override
  String get dsSampleCaption => 'মিরপুর ১০, ঢাকা · ২ ঘণ্টা আগে';

  @override
  String get dsSampleAddress => 'মিরপুর ১০ গোলচত্বর, ঢাকা';

  @override
  String get backendNoInternet =>
      'ইন্টারনেট সংযোগ নেই। ওয়াই-ফাই বা মোবাইল ডেটা দেখে “আবার চেষ্টা করুন” চাপুন।';

  @override
  String backendNotConfigured(String platform) {
    return 'এই ডিভাইসে ($platform) অ্যাপটি নগরসেবা সার্ভারের সাথে যুক্ত হওয়ার মতো সেটআপ করা নেই। সমস্যা আপনার ইন্টারনেটে নয় — ফোনের অ্যাপ ব্যবহার করুন, অথবা অ্যাপের ডেভেলপারকে জানান।';
  }

  @override
  String get backendServer =>
      'নগরসেবা সার্ভার সাড়া দিচ্ছে না। আপনার ইন্টারনেট ঠিক আছে — একটু পরে আবার চেষ্টা করুন।';

  @override
  String get backendConnecting => 'সার্ভারের সাথে যুক্ত হচ্ছে…';

  @override
  String get tryAgain => 'আবার চেষ্টা করুন';

  @override
  String get technicalDetails => 'কারিগরি বিবরণ';

  @override
  String get phoneOnlyTitle => 'ফোনের অ্যাপে পাওয়া যাবে';

  @override
  String get phoneOnlyDashcam =>
      'ড্যাশক্যাম চলার পথে ফোনের ক্যামেরা ও ফোনের ভেতরের AI দিয়ে বিপদ খোঁজে। এটি ব্যবহার করতে ফোনে নগরসেবা খুলুন।';

  @override
  String get phoneOnlyReport =>
      'রিপোর্টের জন্য ঘটনাস্থলে ফোনের ক্যামেরা ও GPS দিয়ে তোলা ছবি লাগে। বিপদ জানাতে ফোনে নগরসেবা খুলুন।';

  @override
  String get phoneOnlyRide => 'যাত্রা মোড ফোনে, চলার পথে কাজ করে।';

  @override
  String get phoneOnlyWhatWorks =>
      'এই কম্পিউটারে আপনি লগইন, ম্যাপ দেখা, নিজের অভিযোগের খোঁজ রাখা ও কর্মকর্তার ড্যাশবোর্ড ব্যবহার করতে পারবেন।';

  @override
  String get phoneOnlyProof =>
      'অভিযোগ “মেরামত হয়েছে” করতে ঘটনাস্থলে ফোনের অ্যাপ দিয়ে প্রমাণের ছবি তুলতে হয়। বাকি সব কাজ এখানে করা যায়।';

  @override
  String get gisTitle => 'ঝুঁকি বিশ্লেষণ';

  @override
  String get gisZones => 'ঝুঁকি অঞ্চল';

  @override
  String get gisHeat => 'ঘনত্বের মানচিত্র';

  @override
  String get gisPoints => 'আলাদা বিপদ';

  @override
  String get gisLegend => 'মানচিত্র নির্দেশিকা';

  @override
  String get gisList => 'বিপদের তালিকা';

  @override
  String get gisTop => 'উচ্চ ঝুঁকির অঞ্চল';

  @override
  String gisCount(String n) {
    return 'বিপদ $nটি';
  }

  @override
  String gisZoneCount(String n) {
    return 'অঞ্চল $nটি';
  }

  @override
  String gisSingleCount(String n) {
    return 'গুচ্ছের বাইরে $nটি';
  }

  @override
  String gisHighCount(String n) {
    return 'উচ্চ বা চরম ঝুঁকির অঞ্চল $nটি';
  }

  @override
  String gisZone(String n) {
    return 'অঞ্চল $n';
  }

  @override
  String get gisFocus => 'মানচিত্রে দেখুন';

  @override
  String get gisFit => 'সব দৃশ্যমান বিপদ দেখুন';

  @override
  String get gisCenter => 'কেন্দ্রে ফিরুন';

  @override
  String get gisPlus => 'বড় করুন';

  @override
  String get gisMinus => 'ছোট করুন';

  @override
  String get gisLow => 'কম';

  @override
  String get gisModerate => 'মাঝারি';

  @override
  String get gisHigh => 'উচ্চ';

  @override
  String get gisCritical => 'চরম';

  @override
  String get gisUnknown => 'তথ্য অপর্যাপ্ত';

  @override
  String get gisUnrated => 'মাত্রা অনির্ধারিত';

  @override
  String get gisRisk => 'ঝুঁকির মাত্রা';

  @override
  String gisScore(String n) {
    return '$n/১০০';
  }

  @override
  String get gisPeakAlert => 'মাত্রা ৫-এর বিপদ রয়েছে';

  @override
  String get gisScale =>
      'অঞ্চলগুলো আনুমানিক। সম্ভাব্য ঝুঁকির স্কোর নিরাপত্তার নিশ্চয়তা দেয় না।';

  @override
  String get gisEligibility =>
      'শুধু গৃহীত ও অমীমাংসিত রিপোর্ট। অপেক্ষমাণ, মেরামত করা, ডেমো ও শুধু ড্যাশক্যামে ধরা পড়া তথ্য বাদ দেওয়া হয়েছে।';

  @override
  String get gisShapes =>
      'সংখ্যা দিয়ে অঞ্চলের রিপোর্টের পরিমাণ ও পিন দিয়ে আলাদা বিপদ দেখানো হয়েছে। লাল সতর্কচিহ্ন মানে মাত্রা ৫। একই স্থানের সব বিপদ তালিকায় পাবেন।';

  @override
  String get gisOffline => 'স্থানীয় তথ্য · মানচিত্র নাও দেখা যেতে পারে';

  @override
  String get gisTiles => 'মানচিত্র দেখা না গেলে স্থানীয় তালিকা দেখুন।';

  @override
  String get gisAttribution => '© OpenStreetMap অবদানকারীরা';

  @override
  String get gisEmpty => 'এই ডিভাইসে উপযুক্ত বিপদ নেই';

  @override
  String get gisFiltered => 'ফিল্টার অনুযায়ী কোনো বিপদ নেই';

  @override
  String get gisNoHigh => 'উচ্চ বা চরম ঝুঁকির কোনো অঞ্চল দৃশ্যমান নেই';

  @override
  String gisExcluded(String n) {
    return 'ভুল বা পুনরাবৃত্ত $nটি তথ্য বাদ দেওয়া হয়েছে';
  }

  @override
  String get gisAccess =>
      'সেশন বা অনুমতি বদলেছে। আপনার অ্যাকাউন্ট থেকে আবার মানচিত্র খুলুন।';

  @override
  String get gisStale =>
      'তথ্য বদলেছে। হালনাগাদ ফলাফলের জন্য তালিকা আবার খুলুন।';

  @override
  String get gisFailure => 'স্থানীয় বিশ্লেষণ শেষ করা যায়নি।';

  @override
  String get gisRetry => 'আবার চেষ্টা করুন';

  @override
  String get gisLoading => 'স্থানীয় রিপোর্ট বিশ্লেষণ চলছে';

  @override
  String get gisCore => 'কেন্দ্রীয় বিন্দু';

  @override
  String get gisBorder => 'প্রান্তীয় বিন্দু';

  @override
  String get gisEvidence => 'অতিরিক্ত সমর্থন';

  @override
  String get gisBase => 'জমা দেওয়াসহ মোট সমর্থন';

  @override
  String get gisWitness => 'প্রত্যক্ষদর্শীর এন্ট্রি';

  @override
  String get gisEvidenceNote =>
      'একই ব্যক্তি একাধিক রিপোর্টে থাকতে পারেন। এই সংখ্যা পৃথক মানুষের সংখ্যা নয়।';

  @override
  String get gisAverage => 'নির্ধারিত মাত্রার গড়';

  @override
  String get gisMaximum => 'সর্বোচ্চ মাত্রা';

  @override
  String get gisDensity => 'স্থানীয় ঘনত্ব';

  @override
  String get gisLatest => 'সর্বশেষ দেখা গেছে';

  @override
  String get gisFuture =>
      'ভবিষ্যতের সময় বিশ্লেষণের সময় পর্যন্ত সীমিত করা হয়েছে';

  @override
  String get gisRadius => 'আনুমানিক ব্যাসার্ধ';

  @override
  String gisMeters(String n) {
    return '$n মিটার';
  }

  @override
  String get gisLocation => 'স্থানাঙ্ক';

  @override
  String get gisMembers => 'এই অঞ্চলের বিপদ';

  @override
  String get gisExplain => 'স্কোরের হিসাব';

  @override
  String gisDriver(String factor) {
    return 'সবচেয়ে বেশি অবদান রেখেছে $factor';
  }

  @override
  String gisFactor(String name, String value, String points) {
    return '$name · $value% → $points পয়েন্ট';
  }

  @override
  String get gisPartial =>
      'শুধু নির্ধারিত মাত্রা হিসাব করা হয়েছে। কিছু মাত্রা পাওয়া যায়নি।';

  @override
  String get gisSingleNote =>
      'আলাদা স্কোরে বিপদের মাত্রা ও অতিরিক্ত সমর্থন ব্যবহৃত হয়। ঘনত্বের অবদান শূন্য।';

  @override
  String get gisFilters => 'ফিল্টার ও গুচ্ছ';

  @override
  String get gisAll => 'সব';

  @override
  String get gisReset => 'ফিল্টার মুছুন';

  @override
  String get gisDefaults => 'গুচ্ছের প্রাথমিক মান ফেরান';

  @override
  String get gisSingles => 'গুচ্ছের বাইরের বিপদ দেখান';

  @override
  String get gisEpsilon => 'অনুসন্ধানের ব্যাসার্ধ (ε)';

  @override
  String get gisMinPts => 'ন্যূনতম বিন্দু';

  @override
  String get gisDistanceHint =>
      'ব্যাসার্ধ বাড়ালে আরও দূরের বিপদ একসঙ্গে যুক্ত হতে পারে।';

  @override
  String get gisPointsHint =>
      'ন্যূনতম সংখ্যা বাড়ালে বিন্দুটি সহ আশেপাশে আরও বেশি রিপোর্ট প্রয়োজন।';

  @override
  String get gisFilterHint =>
      'আগে ধরন ও মাত্রা বাছাই হয়। ঝুঁকির ফিল্টার সব দৃশ্যে পুরো অঞ্চল ও গুচ্ছের বাইরের আলাদা বিপদ বাছাই করে।';

  @override
  String get gisSparse => 'বিক্ষিপ্ত';

  @override
  String get gisDense => 'ঘন';

  @override
  String get gisOpacity => 'ঘনত্বের স্তরের অস্বচ্ছতা';

  @override
  String get gisHeatHint =>
      'এই জুমে রং গাঢ় হলে আশেপাশে রিপোর্ট বেশি। এটি ঝুঁকির পরিমাপ নয়।';

  @override
  String get gisHidden => 'গুচ্ছের বাইরের বিপদ লুকানো';

  @override
  String get gisDone => 'সম্পন্ন';

  @override
  String get prTitle => 'ব্যক্তিগত প্রোফাইল';

  @override
  String get prLocal =>
      'আপনার নাম, ফোন, ঠিকানা ও ছবি শুধু এই ডিভাইসে থাকে। এগুলো অন্য ডিভাইসে সিঙ্ক হয় না।';

  @override
  String get prEdit => 'প্রোফাইল সম্পাদনা';

  @override
  String get prSave => 'এই ডিভাইসে সংরক্ষণ করুন';

  @override
  String get prSaved => 'এই ডিভাইসে প্রোফাইল সংরক্ষিত হয়েছে।';

  @override
  String get prUnavailable =>
      'এই অ্যাকাউন্টের তথ্য পাওয়া যাচ্ছে না। লগইন স্ক্রিন থেকে আবার চেষ্টা করুন।';

  @override
  String get prMissing => 'পাওয়া যায়নি';

  @override
  String get prEmpty => 'যোগ করা হয়নি';

  @override
  String get prLoadError =>
      'এই ডিভাইসের প্রোফাইল লোড করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String get prWriteError =>
      'পরিবর্তন সংরক্ষণ করা যায়নি। ডিভাইসে জায়গা আছে কি না দেখে আবার চেষ্টা করুন।';

  @override
  String get prCleanup =>
      'কিছু পুরোনো ছবির ফাইল মোছা যায়নি। আবার চেষ্টা করতে প্রোফাইল খুলুন।';

  @override
  String get prDeleteWarning =>
      'অ্যাকাউন্ট মুছে গেছে। প্রোফাইলের কিছু তথ্য এই ডিভাইসে থেকে যেতে পারে। অ্যাপের স্টোরেজ পরীক্ষা করুন।';

  @override
  String get prIdentity => 'অ্যাকাউন্টের তথ্য';

  @override
  String get prRole => 'অ্যাকাউন্টের ধরন';

  @override
  String get prJoined => 'যোগদানের তারিখ';

  @override
  String get prContact => 'এই ডিভাইসে যোগাযোগের তথ্য';

  @override
  String get prPhone => 'ফোন নম্বর';

  @override
  String get prAddress => 'ঠিকানা';

  @override
  String get prNameError => 'আপনার পুরো নাম লিখুন।';

  @override
  String get prPhoneError => '৭ থেকে ১৫টি অঙ্ক লিখুন। শুরুতে + দিতে পারেন।';

  @override
  String get prAvatar => 'প্রোফাইল ছবি';

  @override
  String get prCamera => 'ছবি তুলুন';

  @override
  String get prGallery => 'গ্যালারি থেকে বাছুন';

  @override
  String get prRemove => 'ছবি সরান';

  @override
  String get prPhotoError => 'ছবিটি খোলা যাচ্ছে না। ছোট JPEG বা PNG ছবি বাছুন।';

  @override
  String get prPhotoMissing =>
      'সংরক্ষিত ছবি পাওয়া যায়নি। নতুন ছবি বাছুন বা আগেরটি সরান।';

  @override
  String get prPermission =>
      'অনুমতি পাওয়া যায়নি। ডিভাইসের সেটিংসে ক্যামেরা বা ছবির অনুমতি দেখুন।';

  @override
  String get prSecurity => 'অ্যাকাউন্টের নিরাপত্তা';

  @override
  String get prForgot => 'পাসওয়ার্ড ভুলে গেছেন?';

  @override
  String get prResetHelp =>
      'পাসওয়ার্ড পরিবর্তনের লিংক পেতে নিবন্ধিত ইমেইল লিখুন।';

  @override
  String get prReset => 'লিংক পাঠান';

  @override
  String get prResetDone =>
      'এই ঠিকানায় লিংক পাঠানো সম্ভব হলে তা ইনবক্স বা স্প্যাম ফোল্ডারে পাবেন।';

  @override
  String get prReturn => 'লগইনে ফিরুন';

  @override
  String get prChange => 'পাসওয়ার্ড পরিবর্তন';

  @override
  String get prCurrent => 'বর্তমান পাসওয়ার্ড';

  @override
  String get prNew => 'নতুন পাসওয়ার্ড';

  @override
  String get prConfirm => 'নতুন পাসওয়ার্ড আবার লিখুন';

  @override
  String get prRequired => 'বর্তমান পাসওয়ার্ড লিখুন।';

  @override
  String get prMismatch => 'পাসওয়ার্ড দুটি মেলেনি।';

  @override
  String get prChanged => 'পাসওয়ার্ড পরিবর্তন হয়েছে।';

  @override
  String get prWeak => 'দুর্বল পাসওয়ার্ড';

  @override
  String get prModerate => 'মাঝারি পাসওয়ার্ড';

  @override
  String get prStrong => 'শক্তিশালী পাসওয়ার্ড';

  @override
  String get prAdvice =>
      'অক্ষর, সংখ্যা ও প্রতীক মিলিয়ে অন্তত ১২টি অক্ষর ব্যবহার করে দেখুন। এটি একটি পরামর্শ। অ্যাকাউন্টের নিয়ম প্রয়োগ করে Firebase।';

  @override
  String get prOffline =>
      'সংযোগ করা যায়নি। ইন্টারনেট পরীক্ষা করে আবার চেষ্টা করুন।';

  @override
  String get prWrong =>
      'বর্তমান পাসওয়ার্ড যাচাই করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String get prExpired => 'আপনার সেশনের মেয়াদ শেষ। আবার লগইন করুন।';

  @override
  String get prPolicy =>
      'অ্যাকাউন্টের নিয়মে অনুরোধটি গ্রহণ করা যায়নি। পাসওয়ার্ডের শর্ত দেখুন অথবা সহায়তা নিন।';

  @override
  String get prFailed => 'অনুরোধটি সম্পন্ন করা যায়নি। পরে আবার চেষ্টা করুন।';

  @override
  String get prVerified => 'ইমেইল যাচাই করা হয়েছে';

  @override
  String get prOptional =>
      'ইমেইল যাচাই করা হয়নি। যাচাই করা ঐচ্ছিক। অ্যাপ ব্যবহারে কোনো বাধা নেই।';

  @override
  String get prVerify => 'যাচাইয়ের ইমেইল পাঠান';

  @override
  String get prResend => 'যাচাইয়ের ইমেইল আবার পাঠান';

  @override
  String prSeconds(String seconds) {
    return '$seconds সেকেন্ড পরে আবার পাঠান';
  }

  @override
  String get prRefresh => 'যাচাইয়ের অবস্থা আবার দেখুন';

  @override
  String get prSent =>
      'ইনবক্স বা স্প্যাম ফোল্ডার দেখুন। যাচাইয়ের লিংক খুলে এখানে ফিরে অবস্থা আবার দেখুন।';

  @override
  String get prActivity => 'আমার কার্যক্রম';

  @override
  String get prScope =>
      'এই ডিভাইসে থাকা রিপোর্টের হিসাব। সিঙ্কের পরে সংখ্যা বদলাতে পারে।';

  @override
  String get prNone => 'এই ডিভাইসে এখনও কোনো কার্যক্রম পাওয়া যায়নি।';

  @override
  String get prAuthored => 'আমার স্বতন্ত্র রিপোর্ট';

  @override
  String get prSupported => 'অন্যের যে রিপোর্টে সমর্থন দিয়েছি';

  @override
  String get prWitnessed => 'যে ঘটনাগুলো আমিও দেখেছি';

  @override
  String get prPending => 'সিঙ্কের অপেক্ষায়';

  @override
  String get prFailedSync => 'সিঙ্ক ব্যর্থ';

  @override
  String get prAccepted => 'গ্রহণের তথ্য আছে';

  @override
  String get prAI => 'এআই মূল্যায়ন আছে';

  @override
  String get prConfirmed => 'যে মেরামত নিশ্চিত করেছি';

  @override
  String get prContribution => 'অন্যান্য অবদান';

  @override
  String get anTitle => 'বিশ্লেষণ ও প্রতিবেদন';

  @override
  String get anOverview => 'সারসংক্ষেপ';

  @override
  String get anMine => 'আমার জমা দেওয়া রিপোর্ট';

  @override
  String get anAssigned => 'শুধু নির্ধারিত কর্তৃপক্ষ';

  @override
  String get anScope => 'তথ্যের পরিধি';

  @override
  String get anNoSession =>
      'এই সেশনে বিশ্লেষণ পাওয়া যাচ্ছে না। ফিরে গিয়ে আবার লগইন করুন।';

  @override
  String get anLoadError =>
      'স্থানীয় তথ্য বিশ্লেষণ করা যায়নি। আবার চেষ্টা করুন।';

  @override
  String get anLoading => 'স্থানীয় তথ্য বিশ্লেষণ করা হচ্ছে';

  @override
  String get anCoverage =>
      'শুধু এই ডিভাইসের তথ্য। ইতিহাস অসম্পূর্ণ হতে পারে। সব তারিখ বাংলাদেশ সময়ে (UTC+৬)।';

  @override
  String get anLast => 'ডিভাইসের সর্বশেষ সফল সিঙ্ক';

  @override
  String get anOffline => 'অফলাইন · সংরক্ষিত তথ্য';

  @override
  String get anCached => 'ডিভাইসে থাকা তথ্য';

  @override
  String get anGenerated => 'তৈরির সময়';

  @override
  String get anResults => 'মিল পাওয়া রিপোর্ট';

  @override
  String get anEmpty => 'এই বাছাইয়ের সঙ্গে কোনো রিপোর্ট মেলেনি।';

  @override
  String get anUndated => 'জমার বৈধ তারিখ নেই';

  @override
  String get anUnknown => 'তথ্য নেই';

  @override
  String get anOfficial => 'সিঙ্ক হওয়া রিপোর্ট';

  @override
  String get anLocal => 'আমার সিঙ্ক না হওয়া রিপোর্ট';

  @override
  String get anFailed => 'আপলোড ব্যর্থ';

  @override
  String get anLocalNote =>
      'চার্টে বাছাই করা সব রিপোর্ট আছে। কর্মফল ও মেরামতের হিসাবে শুধু সিঙ্ক হওয়া তথ্য আছে।';

  @override
  String get anSearch => 'খোঁজ ও বাছাই';

  @override
  String get anQuery => 'রিপোর্ট খুঁজুন';

  @override
  String get anHint =>
      'রিপোর্ট আইডি, ধরন, অবস্থা, তীব্রতা বা কর্তৃপক্ষের এলাকা লিখুন।';

  @override
  String get anClear => 'খোঁজ মুছুন';

  @override
  String get anQueryActive => 'খোঁজ প্রয়োগ করা হয়েছে';

  @override
  String get anAll => 'সব';

  @override
  String get anFilters => 'প্রয়োগ করা বাছাই';

  @override
  String get anPeriod => 'জমার তারিখ';

  @override
  String get anAllDates => 'সব উপলব্ধ তারিখ';

  @override
  String get anChoose => 'তারিখের সীমা বাছুন';

  @override
  String get anClearDates => 'তারিখের সীমা মুছুন';

  @override
  String get anType => 'ঝুঁকির ধরন';

  @override
  String get anStatus => 'অভিযোগের অবস্থা';

  @override
  String get anAuthority => 'কর্তৃপক্ষ';

  @override
  String get anApply => 'বাছাই প্রয়োগ করুন';

  @override
  String get anDueOnly => 'শুধু সময় পেরিয়েছে এমন অভিযোগ';

  @override
  String get anHistory => 'সময়ের সঙ্গে পরিবর্তন';

  @override
  String get anSeries =>
      'জমা, মেরামত ও পুনরায় খোলার নিজস্ব তারিখ ব্যবহার করা হয়েছে। বাছাই জমার তারিখ অনুযায়ী। সপ্তাহ শুরু সোমবার। শুধু নথিভুক্ত সময় দেখানো হয়েছে।';

  @override
  String get anDay => 'দিন';

  @override
  String get anWeek => 'সপ্তাহ';

  @override
  String get anMonth => 'মাস';

  @override
  String get anFiled => 'জমা পড়েছে';

  @override
  String get anRepairEvents => 'মেরামতের ঘটনা';

  @override
  String get anReopenEvents => 'পুনরায় খোলার ঘটনা';

  @override
  String get anDistribution => 'বণ্টন';

  @override
  String get anPerf => 'অভিযোগ নিষ্পত্তির চিত্র';

  @override
  String get anSample => 'বৈধ নমুনা';

  @override
  String get anHours => 'ঘণ্টা';

  @override
  String get anAverage => 'জমা থেকে নিষ্পত্তির গড় সময়';

  @override
  String get anWork => 'গ্রহণ থেকে মেরামতের গড় সময়';

  @override
  String get anPendingAge => 'অপেক্ষার সময়';

  @override
  String get anMeanAge => 'গড় অপেক্ষার সময়';

  @override
  String get anOldest => 'দীর্ঘতম অপেক্ষার সময়';

  @override
  String get anAges => 'অপেক্ষার সময় অনুযায়ী';

  @override
  String get anBuckets => '১ দিনের কম · ১–৬ দিন · ৭–২৯ দিন · ৩০ দিন বা বেশি';

  @override
  String get anDeadline => 'সম্ভাব্য সমাপ্তি';

  @override
  String get anOverdue => 'সময় পেরিয়েছে';

  @override
  String get anDeadlines => 'বৈধ সময়সীমাসহ অমীমাংসিত';

  @override
  String get anRepairRate => 'বর্তমানে মেরামত হয়েছে / সিঙ্ক হয়েছে';

  @override
  String get anReopened => 'পুনরায় খোলা স্বতন্ত্র অভিযোগ';

  @override
  String get anReopenRate => 'পুনরায় খোলা / কখনও মেরামত হয়েছে';

  @override
  String get anDefinition =>
      'বর্তমানে মেরামত হয়েছে বা মেরামত বা পুনরায় খোলার তথ্য আছে এমন অভিযোগ গণনাযোগ্য। একাধিকবার খুললেও হারে একবার গণনা করা হয়।';

  @override
  String get anMissingRepairs => 'নিষ্পত্তির বৈধ তারিখ ছাড়া মেরামত হয়েছে';

  @override
  String get anMissingReopens => 'তারিখবিহীন পুনরায় খোলার ঘটনা';

  @override
  String get anCompare => 'কর্তৃপক্ষের তুলনা';

  @override
  String get anOnlyOne =>
      'একটি কর্তৃপক্ষের তথ্য আছে। একাধিক কর্তৃপক্ষের তুলনা সম্ভব নয়।';

  @override
  String get anNoOfficial => 'এই বাছাইয়ে সিঙ্ক হওয়া তথ্য নেই।';

  @override
  String get anCompareNote =>
      'শুধু উপলব্ধ সিঙ্ক হওয়া নমুনা। তথ্যের পরিধি ভিন্ন হতে পারে। কোনো ক্রম নির্ধারণ করা হয়নি।';

  @override
  String get anMonthly => 'মাসিক মেরামত';

  @override
  String get anMonthNote =>
      'সেই মাসে মেরামত হওয়া স্বতন্ত্র রিপোর্ট / মাসের শেষ পর্যন্ত জমা হওয়া সিঙ্ককৃত রিপোর্ট। গড়ে প্রতি রিপোর্টের ওই মাসের সর্বশেষ মেরামতের তারিখ ব্যবহৃত। পরে পুনরায় খুললেও ইতিহাস থাকে।';

  @override
  String get anUnique => 'মেরামত হওয়া স্বতন্ত্র রিপোর্ট';

  @override
  String get anRate => 'মাসিক মেরামতের হার';

  @override
  String get anExport => 'প্রতিবেদন রপ্তানি';

  @override
  String get anPdf => 'পিডিএফ শেয়ার করুন';

  @override
  String get anCsv => 'সিএসভি শেয়ার করুন';

  @override
  String get anExportNote =>
      'পিডিএফে সারসংক্ষেপ এবং সিএসভিতে বাছাই করা রিপোর্ট থাকে। শুধু অনুমোদিত প্রাপকের সঙ্গে শেয়ার করুন।';

  @override
  String get anExportError =>
      'ফাইল তৈরি বা শেয়ার করা যায়নি। বাছাই দেখে আবার চেষ্টা করুন।';

  @override
  String get anExporting => 'প্রতিবেদন তৈরি হচ্ছে';

  @override
  String get anId => 'রিপোর্ট আইডি';

  @override
  String get anSubmitted => 'জমার তারিখ';

  @override
  String get anResolved => 'নিষ্পত্তির তারিখ';

  @override
  String get anSource => 'সিঙ্কের অবস্থা';

  @override
  String get anMore => 'আরও দেখুন';

  @override
  String get anRefresh => 'স্থানীয় হিসাব হালনাগাদ করুন';

  @override
  String get anMonthStart => 'সময়ের শুরু';

  @override
  String get anNoDates => 'এই বাছাইয়ে বৈধ তারিখসহ কোনো তথ্য নেই।';

  @override
  String get srTitle => 'স্মার্ট রুট';

  @override
  String get srStart => 'শুরু';

  @override
  String get srEnd => 'গন্তব্য';

  @override
  String get srSession => 'রুট পরিকল্পনার জন্য আবার লগইন করুন।';

  @override
  String get srFind => 'রুট খুঁজুন';

  @override
  String get srLoading => 'গাড়ির রুট খোঁজা হচ্ছে…';

  @override
  String get srPick => 'শুরু বা গন্তব্য বেছে ম্যাপে চাপুন।';

  @override
  String get srLocation => 'ম্যাপের স্থান';

  @override
  String get srPrivate =>
      'OSRM দুটি স্থানের তথ্য পায় ও রাখতে পারে। শুধু সর্বজনীন স্থান ব্যবহার করুন।';

  @override
  String get srSearch => 'স্থান খুঁজুন';

  @override
  String get srPublic => 'পরিচিত স্থাপনা বা শহর';

  @override
  String get srSubmit => 'খুঁজুন';

  @override
  String get srNotice =>
      'নামটি পাবলিক Nominatim সেবায় যাবে। ব্যক্তিগত তথ্য বা বাড়ির ঠিকানা দেবেন না।';

  @override
  String get srDisabled => 'পাবলিক অনুসন্ধান বন্ধ। ম্যাপে স্থান বেছে নিন।';

  @override
  String get srSearchError =>
      'শুধু বাংলা বা ইংরেজিতে সর্বজনীন স্থানের নাম দিন। সংখ্যা বা যোগাযোগের তথ্য দেবেন না।';

  @override
  String get srSearching => 'স্থান খোঁজা হচ্ছে…';

  @override
  String get srEmpty => 'মিল আছে এমন স্থান পাওয়া যায়নি।';

  @override
  String get srBack => 'ম্যাপে ফিরুন';

  @override
  String get srOffline =>
      'অফলাইন। নতুন রুট ও স্থান খুঁজতে ইন্টারনেট লাগে। ম্যাপের কিছু অংশ নাও দেখা যেতে পারে।';

  @override
  String get srOld =>
      'আগে পাওয়া রুট। ঝুঁকির হিসাব ডিভাইসের বর্তমান রিপোর্ট থেকে।';

  @override
  String get srTimeout => 'সময় শেষ। পরে আবার চেষ্টা করুন।';

  @override
  String get srBusy => 'সেবার অনুরোধ সীমা শেষ। অপেক্ষা করে আবার চেষ্টা করুন।';

  @override
  String get srProvider => 'সেবা পাওয়া যাচ্ছে না। ইন্টারনেট সংযোগ দেখুন।';

  @override
  String get srInvalid => 'সেবা থেকে পাওয়া তথ্য ব্যবহার করা যায়নি।';

  @override
  String get srNoRoute => 'গাড়ির রুট পাওয়া যায়নি। অন্য স্থান বেছে নিন।';

  @override
  String get srUnsupported =>
      'বিকল্প পাওয়া যাচ্ছে না। একটি রুটের জন্য আবার চেষ্টা করুন।';

  @override
  String get srAnalysis => 'ডিভাইসে ঝুঁকি বিশ্লেষণ ব্যর্থ। আবার হিসাব করুন।';

  @override
  String get srSame => 'দুটি ভিন্ন স্থান বেছে নিন।';

  @override
  String get srCompare => 'রুট তুলনা করুন';

  @override
  String get srDetails => 'রুটের বিবরণ';

  @override
  String get srOnly => 'একটি রুট পাওয়া গেছে। বিকল্প নেই।';

  @override
  String get srRoutes => 'প্রাপ্ত রুট';

  @override
  String get srRoute => 'রুট';

  @override
  String get srFast => 'দ্রুততম';

  @override
  String get srShort => 'সংক্ষিপ্ততম';

  @override
  String get srLeast => 'আনুমানিক ঝুঁকি সর্বনিম্ন';

  @override
  String get srBalance => 'ভারসাম্যপূর্ণ পছন্দ';

  @override
  String get srReason =>
      'জানা ঝুঁকি (৬০%), বাড়তি সময় (২৫%) ও বাড়তি দূরত্ব (১৫%) বিবেচনা করা হয়েছে।';

  @override
  String get srSimilar => 'আনুমানিক ঝুঁকিতে উল্লেখযোগ্য পার্থক্য নেই।';

  @override
  String get srTrade => 'অনেকটা ঘুরপথ। বাছাইয়ের আগে বাড়তি পথ দেখুন।';

  @override
  String get srNone => 'ঝুঁকির তথ্য অপর্যাপ্ত';

  @override
  String get srLow => 'জানা ঝুঁকি কম';

  @override
  String get srMedium => 'জানা ঝুঁকি মাঝারি';

  @override
  String get srHigh => 'জানা ঝুঁকি বেশি';

  @override
  String get srCoverage =>
      'শুধু ম্যাপের প্রাপ্ত সিঙ্ক করা রিপোর্টের ভিত্তিতে। তথ্য অসম্পূর্ণ হতে পারে। কোনো রুটের নিরাপত্তা নিশ্চিত নয়।';

  @override
  String get srScore => 'ঝুঁকি সূচক';

  @override
  String get srCount => 'জানা বিপদ';

  @override
  String get srSevere => 'উচ্চ তীব্রতা';

  @override
  String get srNear => 'রুটের সবচেয়ে কাছে';

  @override
  String get srNoHits => 'এই সীমায় পরিচিত বিপদ পাওয়া যায়নি।';

  @override
  String get srWithin => 'রুট থেকে দূরত্ব';

  @override
  String get srCorridor =>
      'রুটের দুই পাশে বিশ্লেষণের সীমা। কাছের রিপোর্ট পাশের রাস্তায়ও হতে পারে।';

  @override
  String get srExtraKm => 'সংক্ষিপ্ততম পথের চেয়ে বেশি';

  @override
  String get srExtraTime => 'দ্রুততম পথের চেয়ে বেশি';

  @override
  String get srKm => 'কিমি';

  @override
  String get srMin => 'মিনিট';

  @override
  String get srWarnings => 'পরিকল্পনার সতর্কতা';

  @override
  String get srDrive =>
      'থেমে পরিকল্পনা করুন। এটি সরাসরি গাড়ি চালানোর নির্দেশনা নয়।';

  @override
  String get srSelected => 'নির্বাচিত';

  @override
  String get srUse => 'রুট বাছুন';

  @override
  String get srLegend => 'মোটা রেখা · নির্বাচিত রুট';

  @override
  String get srOthers => 'বিন্দু রেখায় বিকল্প দেখান';

  @override
  String get srFit => 'ম্যাপে পুরো রুট দেখুন';

  @override
  String get srRefresh => 'রুট আবার আনুন';

  @override
  String get srCredits => 'তথ্যসূত্র ও ম্যাপ সংশোধন';

  @override
  String get srUnavailable =>
      'তুলনার জন্য সব রুটের ঝুঁকি নির্ধারণের তথ্য প্রয়োজন।';

  @override
  String get srDelta => 'দ্রুততম রুটের তুলনায় ঝুঁকি সূচকের পার্থক্য';

  @override
  String get srStopSearch => 'এই সেশনের জন্য পাবলিক অনুসন্ধান বন্ধ করুন';

  @override
  String get srMapOnly =>
      'স্থানের নাম না পাঠিয়েও ম্যাপে স্থান বাছাই করা যায়।';

  @override
  String get srAttribution => '© OpenStreetMap অবদানকারীরা · ODbL · OSRM';

  @override
  String get srSources =>
      'OSRM · FOSSGIS\nhttps://project-osrm.org/\nhttps://routing.openstreetmap.de/about.html\n\n© OpenStreetMap অবদানকারীরা · ODbL\nhttps://www.openstreetmap.org/copyright\nম্যাপের ভুল জানান\nhttps://www.openstreetmap.org/fixthemap\n\nNominatim\nhttps://operations.osmfoundation.org/policies/nominatim/';

  @override
  String get offLink => 'নেটওয়ার্ক সংযুক্ত · ইন্টারনেট যাচাই হয়নি';

  @override
  String get offBack => 'সংযোগ ফিরেছে';

  @override
  String get offDisabled => 'অ্যাপে নেটওয়ার্ক বন্ধ';

  @override
  String get offWaiting => 'সিঙ্ক বাকি';

  @override
  String get offRunning => 'সিঙ্ক হচ্ছে…';

  @override
  String get offRemote => 'সিঙ্ক সার্ভারে পৌঁছানো যাচ্ছে না';

  @override
  String get offFailed => 'সিঙ্ক অসম্পূর্ণ · স্থানীয় তথ্য দেখানো হচ্ছে';

  @override
  String get offNever => 'সফল সিঙ্কের রেকর্ড নেই';

  @override
  String get offOld => 'তথ্য পুরোনো হতে পারে';

  @override
  String get offJust => 'এইমাত্র';

  @override
  String get offMin => 'মিনিট আগে';

  @override
  String get offHour => 'ঘণ্টা আগে';

  @override
  String get offDays => 'দিন আগে';

  @override
  String get offGIS =>
      'শুধু সংরক্ষিত শেয়ার করা ঝুঁকি। ব্যক্তিগত খসড়া ও ডেমো বাদ। পরিস্থিতি বদলাতে পারে।';

  @override
  String get offMap => 'মূল মানচিত্র অসম্পূর্ণ। ফাঁকা অংশে টাইল নেই।';

  @override
  String get offClear => 'মানচিত্রের ক্যাশ মুছুন';

  @override
  String get offCache =>
      'শুধু সম্প্রতি দেখা মানচিত্রের টাইল, সর্বোচ্চ ৩২ মিবি। রিপোর্ট ও ছবি থাকবে।';

  @override
  String get offDone => 'মানচিত্রের ক্যাশ মোছা হয়েছে';

  @override
  String get offError => 'মানচিত্রের ক্যাশ মোছা যায়নি';

  @override
  String get offPermission => 'নোটিফিকেশনের অনুমতি নেই। ফোনের সেটিংস দেখুন।';

  @override
  String get offAllow => 'নোটিফিকেশনের অনুমতি দিন';

  @override
  String get offNotice => 'বিস্তারিত জানতে অ্যাপ খুলুন।';

  @override
  String get offReopen => 'রিপোর্ট আবার খোলা হয়েছে';

  @override
  String get offNearby => 'কাছাকাছি উচ্চ ঝুঁকি';

  @override
  String get offCaution =>
      'অন্য রাস্তায়ও হতে পারে। সতর্ক থাকুন। ফোন ব্যবহারের আগে থামুন।';

  @override
  String get offHint =>
      'অ্যাপ খোলা থাকলে সাম্প্রতিক জিপিএস দিয়ে ১০০ মিটারের মধ্যে সংরক্ষিত উচ্চ ঝুঁকির সতর্কতাও পাবেন। থেমে আশেপাশের রিপোর্ট রিফ্রেশ করুন। যাত্রা মোডের সতর্কতা আলাদা।';
}
