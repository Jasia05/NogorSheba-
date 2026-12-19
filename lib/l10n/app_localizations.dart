import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_bn.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('bn'),
    Locale('en')
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'NogorSheba'**
  String get appTitle;

  /// No description provided for @typeSeverePothole.
  ///
  /// In en, this message translates to:
  /// **'Severe Pothole'**
  String get typeSeverePothole;

  /// No description provided for @typeOpenManhole.
  ///
  /// In en, this message translates to:
  /// **'Open Manhole'**
  String get typeOpenManhole;

  /// No description provided for @typeWaterlogging.
  ///
  /// In en, this message translates to:
  /// **'Waterlogging'**
  String get typeWaterlogging;

  /// No description provided for @typeRoadCrack.
  ///
  /// In en, this message translates to:
  /// **'Road Crack'**
  String get typeRoadCrack;

  /// No description provided for @typeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown (manual review)'**
  String get typeUnknown;

  /// No description provided for @statusPendingOfficer.
  ///
  /// In en, this message translates to:
  /// **'Pending / Under Review'**
  String get statusPendingOfficer;

  /// No description provided for @statusInProgressOfficer.
  ///
  /// In en, this message translates to:
  /// **'Work Order Assigned / Repair In Progress'**
  String get statusInProgressOfficer;

  /// No description provided for @statusRepairedOfficer.
  ///
  /// In en, this message translates to:
  /// **'Repaired / Resolved'**
  String get statusRepairedOfficer;

  /// No description provided for @statusPendingShort.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statusPendingShort;

  /// No description provided for @statusInProgressShort.
  ///
  /// In en, this message translates to:
  /// **'In Progress'**
  String get statusInProgressShort;

  /// No description provided for @statusRepairedShort.
  ///
  /// In en, this message translates to:
  /// **'Repaired'**
  String get statusRepairedShort;

  /// No description provided for @statusPendingCitizen.
  ///
  /// In en, this message translates to:
  /// **'Waiting for review'**
  String get statusPendingCitizen;

  /// No description provided for @statusInProgressCitizen.
  ///
  /// In en, this message translates to:
  /// **'Repair In Progress'**
  String get statusInProgressCitizen;

  /// No description provided for @statusRepairedCitizen.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get statusRepairedCitizen;

  /// No description provided for @sevUnrated.
  ///
  /// In en, this message translates to:
  /// **'Unrated'**
  String get sevUnrated;

  /// No description provided for @sevVeryLow.
  ///
  /// In en, this message translates to:
  /// **'Very low'**
  String get sevVeryLow;

  /// No description provided for @sevLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get sevLow;

  /// No description provided for @sevMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get sevMedium;

  /// No description provided for @sevHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get sevHigh;

  /// No description provided for @sevCritical.
  ///
  /// In en, this message translates to:
  /// **'Critical'**
  String get sevCritical;

  /// No description provided for @sevNotRated.
  ///
  /// In en, this message translates to:
  /// **'Not rated — an officer will set it'**
  String get sevNotRated;

  /// No description provided for @sevBase.
  ///
  /// In en, this message translates to:
  /// **'{type} (base {base})'**
  String sevBase(String type, String base);

  /// No description provided for @sevCovers.
  ///
  /// In en, this message translates to:
  /// **'covers {pct}% of the photo (+{pts})'**
  String sevCovers(String pct, String pts);

  /// No description provided for @sevClose.
  ///
  /// In en, this message translates to:
  /// **'close to the camera (+{pts})'**
  String sevClose(String pts);

  /// No description provided for @sevFar.
  ///
  /// In en, this message translates to:
  /// **'far from the camera (+0)'**
  String get sevFar;

  /// No description provided for @authorityDncc.
  ///
  /// In en, this message translates to:
  /// **'Dhaka North City Corporation (DNCC)'**
  String get authorityDncc;

  /// No description provided for @authorityDscc.
  ///
  /// In en, this message translates to:
  /// **'Dhaka South City Corporation (DSCC)'**
  String get authorityDscc;

  /// No description provided for @authorityCcc.
  ///
  /// In en, this message translates to:
  /// **'Chittagong City Corporation (CCC)'**
  String get authorityCcc;

  /// No description provided for @authorityRhd.
  ///
  /// In en, this message translates to:
  /// **'Roads and Highways Department (RHD)'**
  String get authorityRhd;

  /// No description provided for @integrityTakeOnSite.
  ///
  /// In en, this message translates to:
  /// **'Take the photo with the camera on site.'**
  String get integrityTakeOnSite;

  /// No description provided for @integrityPhotoOld.
  ///
  /// In en, this message translates to:
  /// **'The photo is {age} min old — reports need a photo taken in the last {max} min. Retake it on site.'**
  String integrityPhotoOld(String age, String max);

  /// No description provided for @integrityPhotoFuture.
  ///
  /// In en, this message translates to:
  /// **'The photo time is in the future — check the phone\'s clock.'**
  String get integrityPhotoFuture;

  /// No description provided for @gpsUnknown.
  ///
  /// In en, this message translates to:
  /// **'GPS accuracy unknown — wait for a GPS fix.'**
  String get gpsUnknown;

  /// No description provided for @gpsTooWeak.
  ///
  /// In en, this message translates to:
  /// **'GPS is ±{acc} m — need ≤ {max} m.'**
  String gpsTooWeak(String acc, String max);

  /// No description provided for @duplicatePhoto.
  ///
  /// In en, this message translates to:
  /// **'This photo was already used for report {id}. Take a new photo of the hazard.'**
  String duplicatePhoto(String id);

  /// No description provided for @dailyLimit.
  ///
  /// In en, this message translates to:
  /// **'Daily limit reached: {max} reports per 24 hours. Try again later.'**
  String dailyLimit(String max);

  /// No description provided for @seeLoginFirst.
  ///
  /// In en, this message translates to:
  /// **'Log in first.'**
  String get seeLoginFirst;

  /// No description provided for @seeOnlyOpen.
  ///
  /// In en, this message translates to:
  /// **'Only open reports can be confirmed.'**
  String get seeOnlyOpen;

  /// No description provided for @seeOwnReport.
  ///
  /// In en, this message translates to:
  /// **'You reported this hazard yourself.'**
  String get seeOwnReport;

  /// No description provided for @seeAlreadyConfirmed.
  ///
  /// In en, this message translates to:
  /// **'You already confirmed this.'**
  String get seeAlreadyConfirmed;

  /// No description provided for @waitingForGps.
  ///
  /// In en, this message translates to:
  /// **'Waiting for GPS…'**
  String get waitingForGps;

  /// No description provided for @seeTooFar.
  ///
  /// In en, this message translates to:
  /// **'You are {d} m away — go within {max} m to confirm.'**
  String seeTooFar(String d, String max);

  /// No description provided for @evSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Reported'**
  String get evSubmitted;

  /// No description provided for @evAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted by the city'**
  String get evAccepted;

  /// No description provided for @evSentBack.
  ///
  /// In en, this message translates to:
  /// **'Sent back to review'**
  String get evSentBack;

  /// No description provided for @evRepaired.
  ///
  /// In en, this message translates to:
  /// **'Marked repaired'**
  String get evRepaired;

  /// No description provided for @evReopened.
  ///
  /// In en, this message translates to:
  /// **'Reporter says not fixed — reopened'**
  String get evReopened;

  /// No description provided for @evFixConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Reporter confirmed the fix'**
  String get evFixConfirmed;

  /// No description provided for @proofTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take an after-repair photo on site.'**
  String get proofTakePhoto;

  /// No description provided for @proofNoGps.
  ///
  /// In en, this message translates to:
  /// **'No GPS for the photo — wait for GPS and retake.'**
  String get proofNoGps;

  /// No description provided for @proofTooFar.
  ///
  /// In en, this message translates to:
  /// **'You are {d} m from the reported spot — the proof photo must be taken within {max} m.'**
  String proofTooFar(String d, String max);

  /// No description provided for @weakCracks.
  ///
  /// In en, this message translates to:
  /// **'Road cracks are often missed — thin cracks are hard to see at 416 px.'**
  String get weakCracks;

  /// No description provided for @weakCurtains.
  ///
  /// In en, this message translates to:
  /// **'Curtains, dark cloth or shiny floors can look like water.'**
  String get weakCurtains;

  /// No description provided for @weakNight.
  ///
  /// In en, this message translates to:
  /// **'Night, rain on the lens and motion blur lower accuracy.'**
  String get weakNight;

  /// No description provided for @weakTypes.
  ///
  /// In en, this message translates to:
  /// **'Only 4 hazard types are known; anything else is “no hazard”.'**
  String get weakTypes;

  /// No description provided for @weakTestSet.
  ///
  /// In en, this message translates to:
  /// **'Our own small test set (39 photos, alert threshold 60%): 5 of 11 hazards found with the right type, 1 wrong type, 1 false alarm on 28 hazard-free photos.'**
  String get weakTestSet;

  /// No description provided for @syncTimeout.
  ///
  /// In en, this message translates to:
  /// **'Server didn\'t respond — will retry'**
  String get syncTimeout;

  /// No description provided for @syncDenied.
  ///
  /// In en, this message translates to:
  /// **'Server rejected the change (permission denied)'**
  String get syncDenied;

  /// No description provided for @syncNoConnection.
  ///
  /// In en, this message translates to:
  /// **'No connection to the server — will retry'**
  String get syncNoConnection;

  /// No description provided for @syncNotMine.
  ///
  /// In en, this message translates to:
  /// **'Report belongs to another account'**
  String get syncNotMine;

  /// No description provided for @syncVerdictRefused.
  ///
  /// In en, this message translates to:
  /// **'Server refused your answer for {id} (the {days}-day window ended or it was already answered).'**
  String syncVerdictRefused(String id, String days);

  /// No description provided for @syncWitnessRefused.
  ///
  /// In en, this message translates to:
  /// **'Server refused your “I see it too” for {id} (already confirmed, too far away, or the report is closed).'**
  String syncWitnessRefused(String id);

  /// No description provided for @syncDailyLimit.
  ///
  /// In en, this message translates to:
  /// **'Server refused the report: daily limit of {max} reports per 24 h reached, or a required field is missing.'**
  String syncDailyLimit(String max);

  /// No description provided for @authInvalidAuthority.
  ///
  /// In en, this message translates to:
  /// **'Officer record has an invalid authority “{value}”. Ask your administrator to fix it.'**
  String authInvalidAuthority(String value);

  /// No description provided for @authOfficerDefaultName.
  ///
  /// In en, this message translates to:
  /// **'{authority} Officer'**
  String authOfficerDefaultName(String authority);

  /// No description provided for @authInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Invalid email or password. New here? Sign up first.'**
  String get authInvalidCredentials;

  /// No description provided for @authEmailInUse.
  ///
  /// In en, this message translates to:
  /// **'An account already exists. Please log in.'**
  String get authEmailInUse;

  /// No description provided for @authWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Password is too weak — use at least 6 characters.'**
  String get authWeakPassword;

  /// No description provided for @authDisabled.
  ///
  /// In en, this message translates to:
  /// **'This account has been disabled.'**
  String get authDisabled;

  /// No description provided for @authTooMany.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again in a few minutes.'**
  String get authTooMany;

  /// No description provided for @authNoInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Logging in the first time needs internet.'**
  String get authNoInternet;

  /// No description provided for @authFailedCode.
  ///
  /// In en, this message translates to:
  /// **'Sign-in failed ({code}).'**
  String authFailedCode(String code);

  /// No description provided for @authVerifyFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t verify the account ({code}).'**
  String authVerifyFailed(String code);

  /// No description provided for @authUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Online services aren\'t available right now. Tap “Try again”.'**
  String get authUnavailable;

  /// No description provided for @vEnterEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter your email'**
  String get vEnterEmail;

  /// No description provided for @vValidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email'**
  String get vValidEmail;

  /// No description provided for @vOfficialEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter your official email'**
  String get vOfficialEmail;

  /// No description provided for @vGovEmail.
  ///
  /// In en, this message translates to:
  /// **'Use your official .gov.bd email'**
  String get vGovEmail;

  /// No description provided for @vPasswordShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters'**
  String get vPasswordShort;

  /// No description provided for @authUseOfficerTab.
  ///
  /// In en, this message translates to:
  /// **'This is an official account — use the Municipality Officer tab.'**
  String get authUseOfficerTab;

  /// No description provided for @defaultCitizenName.
  ///
  /// In en, this message translates to:
  /// **'Citizen'**
  String get defaultCitizenName;

  /// No description provided for @authNotOfficer.
  ///
  /// In en, this message translates to:
  /// **'This account is not registered as a municipality officer.'**
  String get authNotOfficer;

  /// No description provided for @authNotAuthorised.
  ///
  /// In en, this message translates to:
  /// **'This account is not authorised for {authority}.'**
  String authNotAuthorised(String authority);

  /// No description provided for @modelCantRun.
  ///
  /// In en, this message translates to:
  /// **'Model couldn\'t run on this device.'**
  String get modelCantRun;

  /// No description provided for @modelLoadError.
  ///
  /// In en, this message translates to:
  /// **'Model load error: {error}'**
  String modelLoadError(String error);

  /// No description provided for @obSkipLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get obSkipLanguage;

  /// No description provided for @obPage1Title.
  ///
  /// In en, this message translates to:
  /// **'Report road hazards'**
  String get obPage1Title;

  /// No description provided for @obPage1Body.
  ///
  /// In en, this message translates to:
  /// **'Photograph potholes, open manholes, waterlogging and cracks. The report goes straight to your city corporation, and you can follow the repair until it is fixed.'**
  String get obPage1Body;

  /// No description provided for @obPage2Title.
  ///
  /// In en, this message translates to:
  /// **'How reporting works'**
  String get obPage2Title;

  /// No description provided for @obPage2Body.
  ///
  /// In en, this message translates to:
  /// **'1. Take a photo on site — camera only.\n2. The AI on your phone suggests the type and severity.\n3. Your GPS fills in the address and the right city corporation.\n4. An officer reviews it; accepted hazards appear on the map.\n5. When it is repaired, you confirm whether it is really fixed.'**
  String get obPage2Body;

  /// No description provided for @obPage3Title.
  ///
  /// In en, this message translates to:
  /// **'The dashcam only warns'**
  String get obPage3Title;

  /// No description provided for @obPage3Body.
  ///
  /// In en, this message translates to:
  /// **'While you drive, the dashcam and Ride mode warn you about hazards ahead. They never send a report on their own — you decide, by tapping “Report this” once you have stopped safely.'**
  String get obPage3Body;

  /// No description provided for @obPage4Title.
  ///
  /// In en, this message translates to:
  /// **'Your privacy'**
  String get obPage4Title;

  /// No description provided for @obPage4Body.
  ///
  /// In en, this message translates to:
  /// **'When you report, we collect the photo, its GPS location, your complaint text and your account email.\n\nCity corporation officers see your reports so they can fix them. Accepted hazards appear on the public map without your name.\n\nThe AI runs on your phone; photos are not used to train it unless you agree. You can delete your reports and your account at any time.'**
  String get obPage4Body;

  /// No description provided for @obConsent.
  ///
  /// In en, this message translates to:
  /// **'I understand and agree'**
  String get obConsent;

  /// No description provided for @obNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get obNext;

  /// No description provided for @obBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get obBack;

  /// No description provided for @obStart.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get obStart;

  /// No description provided for @obConsentNeeded.
  ///
  /// In en, this message translates to:
  /// **'Please tick “I understand and agree” to continue.'**
  String get obConsentNeeded;

  /// No description provided for @obPageOf.
  ///
  /// In en, this message translates to:
  /// **'Page {n} of {total}'**
  String obPageOf(String n, String total);

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @langSystem.
  ///
  /// In en, this message translates to:
  /// **'Phone language'**
  String get langSystem;

  /// No description provided for @langBangla.
  ///
  /// In en, this message translates to:
  /// **'বাংলা'**
  String get langBangla;

  /// No description provided for @langEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get langEnglish;

  /// No description provided for @settingsLanguageNote.
  ///
  /// In en, this message translates to:
  /// **'Voice warnings use the same language (English if no Bangla voice is installed).'**
  String get settingsLanguageNote;

  /// No description provided for @settingsNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotifications;

  /// No description provided for @notifyMine.
  ///
  /// In en, this message translates to:
  /// **'My reports'**
  String get notifyMine;

  /// No description provided for @notifyMineSub.
  ///
  /// In en, this message translates to:
  /// **'When one of my reports is accepted, repaired or reopened'**
  String get notifyMineSub;

  /// No description provided for @notifyNearby.
  ///
  /// In en, this message translates to:
  /// **'Reports near me'**
  String get notifyNearby;

  /// No description provided for @notifyNearbySub.
  ///
  /// In en, this message translates to:
  /// **'When a hazard near me is confirmed by others or repaired'**
  String get notifyNearbySub;

  /// No description provided for @notifyNote.
  ///
  /// In en, this message translates to:
  /// **'Notifications appear when the app syncs (while it is open or next time you open it). No server is used.'**
  String get notifyNote;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// No description provided for @aboutAiTitle.
  ///
  /// In en, this message translates to:
  /// **'About the AI'**
  String get aboutAiTitle;

  /// No description provided for @replayIntro.
  ///
  /// In en, this message translates to:
  /// **'Show the introduction again'**
  String get replayIntro;

  /// No description provided for @credits.
  ///
  /// In en, this message translates to:
  /// **'About & credits'**
  String get credits;

  /// No description provided for @notifChannel.
  ///
  /// In en, this message translates to:
  /// **'Report updates'**
  String get notifChannel;

  /// No description provided for @notifChannelDesc.
  ///
  /// In en, this message translates to:
  /// **'Status changes of your reports and hazards near you'**
  String get notifChannelDesc;

  /// No description provided for @notifAcceptedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your report was accepted'**
  String get notifAcceptedTitle;

  /// No description provided for @notifAcceptedBody.
  ///
  /// In en, this message translates to:
  /// **'{type} at {place} — {authority} will repair it.'**
  String notifAcceptedBody(String type, String place, String authority);

  /// No description provided for @notifRepairedTitle.
  ///
  /// In en, this message translates to:
  /// **'Marked repaired — is it really fixed?'**
  String get notifRepairedTitle;

  /// No description provided for @notifRepairedBody.
  ///
  /// In en, this message translates to:
  /// **'{type} at {place}. Tap to answer within {days} days.'**
  String notifRepairedBody(String type, String place, String days);

  /// No description provided for @notifSentBackTitle.
  ///
  /// In en, this message translates to:
  /// **'Your report was sent back for review'**
  String get notifSentBackTitle;

  /// No description provided for @notifReportBody.
  ///
  /// In en, this message translates to:
  /// **'{type} at {place}'**
  String notifReportBody(String type, String place);

  /// No description provided for @notifNearbyRepairedTitle.
  ///
  /// In en, this message translates to:
  /// **'A hazard near you was repaired'**
  String get notifNearbyRepairedTitle;

  /// No description provided for @notifNearbyConfirmedTitle.
  ///
  /// In en, this message translates to:
  /// **'A hazard near you was confirmed'**
  String get notifNearbyConfirmedTitle;

  /// No description provided for @notifNearbyConfirmedBody.
  ///
  /// In en, this message translates to:
  /// **'{type} at {place} — now confirmed by {n} people.'**
  String notifNearbyConfirmedBody(String type, String place, String n);

  /// No description provided for @syncUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Sync unavailable — reports are saved on this phone'**
  String get syncUnavailable;

  /// No description provided for @syncCounts.
  ///
  /// In en, this message translates to:
  /// **'{pending} pending · {synced} synced'**
  String syncCounts(String pending, String synced);

  /// No description provided for @syncFailedCount.
  ///
  /// In en, this message translates to:
  /// **'{n} failed'**
  String syncFailedCount(String n);

  /// No description provided for @syncOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get syncOnline;

  /// No description provided for @syncOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get syncOffline;

  /// No description provided for @syncLastSync.
  ///
  /// In en, this message translates to:
  /// **'Last sync {time}'**
  String syncLastSync(String time);

  /// No description provided for @syncNever.
  ///
  /// In en, this message translates to:
  /// **'never'**
  String get syncNever;

  /// No description provided for @syncComplete.
  ///
  /// In en, this message translates to:
  /// **'Sync complete'**
  String get syncComplete;

  /// No description provided for @syncFailedRetry.
  ///
  /// In en, this message translates to:
  /// **'Sync failed — will retry'**
  String get syncFailedRetry;

  /// No description provided for @syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync now'**
  String get syncNow;

  /// No description provided for @syncNowPending.
  ///
  /// In en, this message translates to:
  /// **'Sync now ({n} pending)'**
  String syncNowPending(String n);

  /// No description provided for @syncOfflinePending.
  ///
  /// In en, this message translates to:
  /// **'Offline — {n} pending'**
  String syncOfflinePending(String n);

  /// No description provided for @syncStatusSynced.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get syncStatusSynced;

  /// No description provided for @syncStatusWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting to sync'**
  String get syncStatusWaiting;

  /// No description provided for @bannerOffline.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Offline — everything is saved on this phone} =1{Offline — 1 report waiting to send} other{Offline — {n} reports waiting to send}}'**
  String bannerOffline(int count, String n);

  /// No description provided for @bannerSending.
  ///
  /// In en, this message translates to:
  /// **'Sending {n} reports…'**
  String bannerSending(String n);

  /// No description provided for @bannerWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 report waiting to send} other{{n} reports waiting to send}}'**
  String bannerWaiting(int count, String n);

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navDashcam.
  ///
  /// In en, this message translates to:
  /// **'Dashcam'**
  String get navDashcam;

  /// No description provided for @navMap.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get navMap;

  /// No description provided for @navReport.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get navReport;

  /// No description provided for @navMyReports.
  ///
  /// In en, this message translates to:
  /// **'My Reports'**
  String get navMyReports;

  /// No description provided for @logOut.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get logOut;

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hi, {name} 👋'**
  String homeGreeting(String name);

  /// No description provided for @homeAiTitle.
  ///
  /// In en, this message translates to:
  /// **'On-device AI'**
  String get homeAiTitle;

  /// No description provided for @homeAiReady.
  ///
  /// In en, this message translates to:
  /// **'Ready — hazard detection works offline.'**
  String get homeAiReady;

  /// No description provided for @homeAiLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading the model…'**
  String get homeAiLoading;

  /// No description provided for @homeAiFailed.
  ///
  /// In en, this message translates to:
  /// **'The model didn\'t load — see About the AI.'**
  String get homeAiFailed;

  /// No description provided for @homeDashcam.
  ///
  /// In en, this message translates to:
  /// **'Start live dashcam'**
  String get homeDashcam;

  /// No description provided for @homeReport.
  ///
  /// In en, this message translates to:
  /// **'Take photo & report to the city'**
  String get homeReport;

  /// No description provided for @homeRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent detections ({n})'**
  String homeRecent(String n);

  /// No description provided for @homeNearby.
  ///
  /// In en, this message translates to:
  /// **'Reports near me'**
  String get homeNearby;

  /// No description provided for @homeScorecard.
  ///
  /// In en, this message translates to:
  /// **'City scorecard'**
  String get homeScorecard;

  /// No description provided for @homeStatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your activity'**
  String get homeStatsTitle;

  /// No description provided for @homeStatMyReports.
  ///
  /// In en, this message translates to:
  /// **'Reports you made'**
  String get homeStatMyReports;

  /// No description provided for @homeStatFixed.
  ///
  /// In en, this message translates to:
  /// **'Of them repaired'**
  String get homeStatFixed;

  /// No description provided for @homeStatInference.
  ///
  /// In en, this message translates to:
  /// **'AI speed on this phone'**
  String get homeStatInference;

  /// No description provided for @msValue.
  ///
  /// In en, this message translates to:
  /// **'{ms} ms'**
  String msValue(String ms);

  /// No description provided for @rideTitle.
  ///
  /// In en, this message translates to:
  /// **'Ride mode'**
  String get rideTitle;

  /// No description provided for @rideToggleSub.
  ///
  /// In en, this message translates to:
  /// **'Voice warnings for hazards ahead — no camera needed, works offline.'**
  String get rideToggleSub;

  /// No description provided for @authTagline.
  ///
  /// In en, this message translates to:
  /// **'Safer roads, together.'**
  String get authTagline;

  /// No description provided for @authTabCitizen.
  ///
  /// In en, this message translates to:
  /// **'Citizen / General User'**
  String get authTabCitizen;

  /// No description provided for @authTabOfficer.
  ///
  /// In en, this message translates to:
  /// **'Municipality Officer'**
  String get authTabOfficer;

  /// No description provided for @authCreateCitizen.
  ///
  /// In en, this message translates to:
  /// **'Create Citizen Account'**
  String get authCreateCitizen;

  /// No description provided for @authCitizenLogin.
  ///
  /// In en, this message translates to:
  /// **'Citizen Login'**
  String get authCitizenLogin;

  /// No description provided for @fieldFullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fieldFullName;

  /// No description provided for @fieldEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get fieldEmail;

  /// No description provided for @fieldPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get fieldPassword;

  /// No description provided for @signUp.
  ///
  /// In en, this message translates to:
  /// **'SIGN UP'**
  String get signUp;

  /// No description provided for @logIn.
  ///
  /// In en, this message translates to:
  /// **'LOG IN'**
  String get logIn;

  /// No description provided for @authHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Log in'**
  String get authHaveAccount;

  /// No description provided for @authNewUser.
  ///
  /// In en, this message translates to:
  /// **'New user? Create an account'**
  String get authNewUser;

  /// No description provided for @authSignupNeedsNet.
  ///
  /// In en, this message translates to:
  /// **'Signing up needs internet. After that, detection and reporting work offline.'**
  String get authSignupNeedsNet;

  /// No description provided for @authLoginNeedsNet.
  ///
  /// In en, this message translates to:
  /// **'Logging in needs internet the first time on this phone.'**
  String get authLoginNeedsNet;

  /// No description provided for @authOfficerLoginTitle.
  ///
  /// In en, this message translates to:
  /// **'Municipality Authority Login'**
  String get authOfficerLoginTitle;

  /// No description provided for @fieldAuthority.
  ///
  /// In en, this message translates to:
  /// **'Municipality Authority'**
  String get fieldAuthority;

  /// No description provided for @vSelectAuthority.
  ///
  /// In en, this message translates to:
  /// **'Select your authority'**
  String get vSelectAuthority;

  /// No description provided for @fieldOfficialEmail.
  ///
  /// In en, this message translates to:
  /// **'Official Email'**
  String get fieldOfficialEmail;

  /// No description provided for @officerLoginButton.
  ///
  /// In en, this message translates to:
  /// **'LOG IN TO OFFICER DASHBOARD'**
  String get officerLoginButton;

  /// No description provided for @officerAccountsNote.
  ///
  /// In en, this message translates to:
  /// **'Officer accounts are created by your city corporation\'s administrator. Contact them if you can\'t log in.'**
  String get officerAccountsNote;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get hidePassword;

  /// No description provided for @myReportsTitle.
  ///
  /// In en, this message translates to:
  /// **'My Submitted Reports'**
  String get myReportsTitle;

  /// No description provided for @myReportsSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 report} other{{n} reports}} · {resolved} resolved'**
  String myReportsSummary(int count, String resolved, String n);

  /// No description provided for @myReportsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by report ID, hazard type, or location'**
  String get myReportsSearchHint;

  /// No description provided for @myReportsFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get myReportsFilterAll;

  /// No description provided for @myReportsNoResults.
  ///
  /// In en, this message translates to:
  /// **'No reports match your search or status filter.'**
  String get myReportsNoResults;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @myReportsEmpty.
  ///
  /// In en, this message translates to:
  /// **'You haven\'t reported any hazards yet.'**
  String get myReportsEmpty;

  /// No description provided for @justSubmitted.
  ///
  /// In en, this message translates to:
  /// **'✓ Just submitted'**
  String get justSubmitted;

  /// No description provided for @reopenedYouSaid.
  ///
  /// In en, this message translates to:
  /// **'Reopened ×{n} — you said it wasn\'t fixed'**
  String reopenedYouSaid(String n);

  /// No description provided for @estimatedCompletion.
  ///
  /// In en, this message translates to:
  /// **'Estimated completion: {date}'**
  String estimatedCompletion(String date);

  /// No description provided for @resolvedOnThanks.
  ///
  /// In en, this message translates to:
  /// **'Resolved on {date}. Thank you for reporting!'**
  String resolvedOnThanks(String date);

  /// No description provided for @gettingGps.
  ///
  /// In en, this message translates to:
  /// **'Getting your GPS…'**
  String get gettingGps;

  /// No description provided for @waitingForGpsAcc.
  ///
  /// In en, this message translates to:
  /// **'Waiting for GPS (±{acc} m)…'**
  String waitingForGpsAcc(String acc);

  /// No description provided for @locationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t get your location — turn on Location.'**
  String get locationUnavailable;

  /// No description provided for @seeSent.
  ///
  /// In en, this message translates to:
  /// **'Thanks — your confirmation was sent.'**
  String get seeSent;

  /// No description provided for @seeSaved.
  ///
  /// In en, this message translates to:
  /// **'Thanks — saved, it will be sent when you\'re online.'**
  String get seeSaved;

  /// No description provided for @reportDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Report details'**
  String get reportDetailsTitle;

  /// No description provided for @reportNotFound.
  ///
  /// In en, this message translates to:
  /// **'Report not found'**
  String get reportNotFound;

  /// No description provided for @correctedByOfficer.
  ///
  /// In en, this message translates to:
  /// **'Type/severity corrected by an officer'**
  String get correctedByOfficer;

  /// No description provided for @reportedAt.
  ///
  /// In en, this message translates to:
  /// **'Reported {date}'**
  String reportedAt(String date);

  /// No description provided for @severityLine.
  ///
  /// In en, this message translates to:
  /// **'Severity {sev}/5 · {level}'**
  String severityLine(String sev, String level);

  /// No description provided for @noOneConfirmed.
  ///
  /// In en, this message translates to:
  /// **'No one else has confirmed yet'**
  String get noOneConfirmed;

  /// No description provided for @seenByOthers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Seen by 1 other person} other{Seen by {n} other people}}'**
  String seenByOthers(int count, String n);

  /// No description provided for @youConfirmed.
  ///
  /// In en, this message translates to:
  /// **'You confirmed this'**
  String get youConfirmed;

  /// No description provided for @seeItTooButton.
  ///
  /// In en, this message translates to:
  /// **'I see it too'**
  String get seeItTooButton;

  /// No description provided for @thankYou.
  ///
  /// In en, this message translates to:
  /// **'Thank you!'**
  String get thankYou;

  /// No description provided for @seeHint.
  ///
  /// In en, this message translates to:
  /// **'Stand within {m} m of the hazard. Your GPS is recorded.'**
  String seeHint(String m);

  /// No description provided for @refreshLocation.
  ///
  /// In en, this message translates to:
  /// **'Refresh location'**
  String get refreshLocation;

  /// No description provided for @nearbyNoLocation.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t get your location. Turn on Location and tap ⌖.'**
  String get nearbyNoLocation;

  /// No description provided for @nearbyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No open reports within {m} m.'**
  String nearbyEmpty(String m);

  /// No description provided for @metersAway.
  ///
  /// In en, this message translates to:
  /// **'{m} m away'**
  String metersAway(String m);

  /// No description provided for @youCanConfirm.
  ///
  /// In en, this message translates to:
  /// **'You can confirm this'**
  String get youCanConfirm;

  /// No description provided for @scorecardIntro.
  ///
  /// In en, this message translates to:
  /// **'How each city corporation handles citizen reports, based on the reports synced to this phone.'**
  String get scorecardIntro;

  /// No description provided for @mAvgDays.
  ///
  /// In en, this message translates to:
  /// **'Avg days to repair'**
  String get mAvgDays;

  /// No description provided for @mReopened.
  ///
  /// In en, this message translates to:
  /// **'Reopened'**
  String get mReopened;

  /// No description provided for @mFixesHeld.
  ///
  /// In en, this message translates to:
  /// **'Fixes that held'**
  String get mFixesHeld;

  /// No description provided for @mOpenRepaired.
  ///
  /// In en, this message translates to:
  /// **'Open / Repaired'**
  String get mOpenRepaired;

  /// No description provided for @oldestOpen.
  ///
  /// In en, this message translates to:
  /// **'Oldest open complaints'**
  String get oldestOpen;

  /// No description provided for @noneParty.
  ///
  /// In en, this message translates to:
  /// **'None 🎉'**
  String get noneParty;

  /// No description provided for @daysShort.
  ///
  /// In en, this message translates to:
  /// **'{n} d'**
  String daysShort(String n);

  /// No description provided for @accountabilityTitle.
  ///
  /// In en, this message translates to:
  /// **'Accountability'**
  String get accountabilityTitle;

  /// No description provided for @allCities.
  ///
  /// In en, this message translates to:
  /// **'All cities'**
  String get allCities;

  /// No description provided for @fixedInDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Fixed in 1 day} other{Fixed in {n} days}}'**
  String fixedInDays(int count, String n);

  /// No description provided for @openForDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Open for 1 day} other{Open for {n} days}}'**
  String openForDays(int count, String n);

  /// No description provided for @reopenedTimes.
  ///
  /// In en, this message translates to:
  /// **'🔁 Reopened ×{n}'**
  String reopenedTimes(String n);

  /// No description provided for @autoConfirmed.
  ///
  /// In en, this message translates to:
  /// **'No objection within {days} days — counted as fixed.'**
  String autoConfirmed(String days);

  /// No description provided for @beforeLabel.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get beforeLabel;

  /// No description provided for @afterLabel.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get afterLabel;

  /// No description provided for @reopenedSnack.
  ///
  /// In en, this message translates to:
  /// **'Reopened — the city will see it is not fixed.'**
  String get reopenedSnack;

  /// No description provided for @fixQuestion.
  ///
  /// In en, this message translates to:
  /// **'Is it really fixed?'**
  String get fixQuestion;

  /// No description provided for @fixQuestionBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The city marked this repaired. If you don\'t answer within 1 day, it counts as fixed.} other{The city marked this repaired. If you don\'t answer within {n} days, it counts as fixed.}}'**
  String fixQuestionBody(int count, String n);

  /// No description provided for @thanksConfirming.
  ///
  /// In en, this message translates to:
  /// **'Thanks for confirming!'**
  String get thanksConfirming;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @cameraError.
  ///
  /// In en, this message translates to:
  /// **'Camera error: {error}'**
  String cameraError(String error);

  /// No description provided for @notFixedTitle.
  ///
  /// In en, this message translates to:
  /// **'Not fixed?'**
  String get notFixedTitle;

  /// No description provided for @notFixedHint.
  ///
  /// In en, this message translates to:
  /// **'What is still wrong? (optional)'**
  String get notFixedHint;

  /// No description provided for @addPhotoOptional.
  ///
  /// In en, this message translates to:
  /// **'Add a photo (optional)'**
  String get addPhotoOptional;

  /// No description provided for @retakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Retake photo'**
  String get retakePhoto;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @reopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get reopen;

  /// No description provided for @unknownModel.
  ///
  /// In en, this message translates to:
  /// **'unknown model'**
  String get unknownModel;

  /// No description provided for @aiNoHazard.
  ///
  /// In en, this message translates to:
  /// **'AI: no hazard found'**
  String get aiNoHazard;

  /// No description provided for @aiConfidence.
  ///
  /// In en, this message translates to:
  /// **'AI confidence {pct}%'**
  String aiConfidence(String pct);

  /// No description provided for @modelLabel.
  ///
  /// In en, this message translates to:
  /// **'model {v}'**
  String modelLabel(String v);

  /// No description provided for @aiVerified.
  ///
  /// In en, this message translates to:
  /// **'AI Verified {pct}%'**
  String aiVerified(String pct);

  /// No description provided for @manualReview.
  ///
  /// In en, this message translates to:
  /// **'Manual review'**
  String get manualReview;

  /// No description provided for @severityOutOf.
  ///
  /// In en, this message translates to:
  /// **'{n}/5'**
  String severityOutOf(String n);

  /// No description provided for @creditBoundaryTitle.
  ///
  /// In en, this message translates to:
  /// **'City corporation boundaries'**
  String get creditBoundaryTitle;

  /// No description provided for @creditBoundaryText.
  ///
  /// In en, this message translates to:
  /// **'Bangladesh – Subnational Administrative Boundaries (COD-AB v03, valid 2023-05-21) by OCHA and the Bangladesh Bureau of Statistics (BBS), via the Humanitarian Data Exchange. Licence: CC BY-IGO 3.0. Simplified (~20 m) for offline use in the app.'**
  String get creditBoundaryText;

  /// No description provided for @creditMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Map data and tiles'**
  String get creditMapTitle;

  /// No description provided for @creditMapText.
  ///
  /// In en, this message translates to:
  /// **'© OpenStreetMap contributors. Map data available under the Open Database Licence (ODbL).'**
  String get creditMapText;

  /// No description provided for @creditModelTitle.
  ///
  /// In en, this message translates to:
  /// **'Hazard detection model'**
  String get creditModelTitle;

  /// No description provided for @creditModelText.
  ///
  /// In en, this message translates to:
  /// **'Trained with Ultralytics YOLOv8 ({version}). Ultralytics is licensed under AGPL-3.0.'**
  String creditModelText(String version);

  /// No description provided for @creditPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Self-test photo'**
  String get creditPhotoTitle;

  /// No description provided for @creditPhotoText.
  ///
  /// In en, this message translates to:
  /// **'“Potholes in Bengaluru road” by Mallikarjunasj, Wikimedia Commons, CC0 1.0.'**
  String get creditPhotoText;

  /// No description provided for @modelNotLoaded.
  ///
  /// In en, this message translates to:
  /// **'model not loaded'**
  String get modelNotLoaded;

  /// No description provided for @aiOfficerChecksTitle.
  ///
  /// In en, this message translates to:
  /// **'An officer always checks'**
  String get aiOfficerChecksTitle;

  /// No description provided for @aiOfficerChecksBody.
  ///
  /// In en, this message translates to:
  /// **'The AI only suggests the hazard type and severity. Every report is reviewed by a city officer, who can correct it, before it appears on the public map.'**
  String get aiOfficerChecksBody;

  /// No description provided for @aiModelTitle.
  ///
  /// In en, this message translates to:
  /// **'The model'**
  String get aiModelTitle;

  /// No description provided for @aiRowType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get aiRowType;

  /// No description provided for @aiTypeValue.
  ///
  /// In en, this message translates to:
  /// **'YOLOv8n object detector'**
  String get aiTypeValue;

  /// No description provided for @aiRowPrecision.
  ///
  /// In en, this message translates to:
  /// **'Precision'**
  String get aiRowPrecision;

  /// No description provided for @aiInt8.
  ///
  /// In en, this message translates to:
  /// **'int8 (quantized)'**
  String get aiInt8;

  /// No description provided for @aiRowInput.
  ///
  /// In en, this message translates to:
  /// **'Input size'**
  String get aiRowInput;

  /// No description provided for @aiInputValue.
  ///
  /// In en, this message translates to:
  /// **'{n} × {n} px'**
  String aiInputValue(String n);

  /// No description provided for @aiRowVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get aiRowVersion;

  /// No description provided for @aiRowClasses.
  ///
  /// In en, this message translates to:
  /// **'Classes'**
  String get aiRowClasses;

  /// No description provided for @aiRowRunsOn.
  ///
  /// In en, this message translates to:
  /// **'Runs on'**
  String get aiRowRunsOn;

  /// No description provided for @aiRunsOnValue.
  ///
  /// In en, this message translates to:
  /// **'This phone only ({delegate}) — no photo is sent anywhere for AI'**
  String aiRunsOnValue(String delegate);

  /// No description provided for @aiRowVerified.
  ///
  /// In en, this message translates to:
  /// **'Shown as “AI Verified”'**
  String get aiRowVerified;

  /// No description provided for @aiVerifiedValue.
  ///
  /// In en, this message translates to:
  /// **'≥ {pct}% confidence'**
  String aiVerifiedValue(String pct);

  /// No description provided for @aiRowDashcam.
  ///
  /// In en, this message translates to:
  /// **'Dashcam alert'**
  String get aiRowDashcam;

  /// No description provided for @aiDashcamValue.
  ///
  /// In en, this message translates to:
  /// **'≥ {pct}% in {hits} of {frames} frames'**
  String aiDashcamValue(String pct, String hits, String frames);

  /// No description provided for @aiWeaknessesTitle.
  ///
  /// In en, this message translates to:
  /// **'Known weaknesses'**
  String get aiWeaknessesTitle;

  /// No description provided for @aiSpeedTitle.
  ///
  /// In en, this message translates to:
  /// **'Speed on this phone'**
  String get aiSpeedTitle;

  /// No description provided for @aiNotMeasured.
  ///
  /// In en, this message translates to:
  /// **'Not measured yet in this session — tap Measure now, or use the dashcam.'**
  String get aiNotMeasured;

  /// No description provided for @aiAverage.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get aiAverage;

  /// No description provided for @aiP95.
  ///
  /// In en, this message translates to:
  /// **'95th percentile'**
  String get aiP95;

  /// No description provided for @aiFastSlow.
  ///
  /// In en, this message translates to:
  /// **'Fastest / slowest'**
  String get aiFastSlow;

  /// No description provided for @aiFps.
  ///
  /// In en, this message translates to:
  /// **'≈ frames per second'**
  String get aiFps;

  /// No description provided for @aiMeasuredOn.
  ///
  /// In en, this message translates to:
  /// **'Measured on'**
  String get aiMeasuredOn;

  /// No description provided for @aiLastInferences.
  ///
  /// In en, this message translates to:
  /// **'last {n} inferences'**
  String aiLastInferences(String n);

  /// No description provided for @aiCouldntMeasure.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t measure: {error}'**
  String aiCouldntMeasure(String error);

  /// No description provided for @aiMeasuring.
  ///
  /// In en, this message translates to:
  /// **'Measuring…'**
  String get aiMeasuring;

  /// No description provided for @aiMeasureNow.
  ///
  /// In en, this message translates to:
  /// **'Measure now ({n} runs)'**
  String aiMeasureNow(String n);

  /// No description provided for @aiAccuracyTitle.
  ///
  /// In en, this message translates to:
  /// **'Accuracy in training'**
  String get aiAccuracyTitle;

  /// No description provided for @aiTrainingMissing.
  ///
  /// In en, this message translates to:
  /// **'Training numbers not added yet. They will appear here after tools/metrics_to_json.py is run on the training metrics.'**
  String get aiTrainingMissing;

  /// No description provided for @aiColClass.
  ///
  /// In en, this message translates to:
  /// **'Class'**
  String get aiColClass;

  /// No description provided for @aiColPrecision.
  ///
  /// In en, this message translates to:
  /// **'Precision'**
  String get aiColPrecision;

  /// No description provided for @aiColRecall.
  ///
  /// In en, this message translates to:
  /// **'Recall'**
  String get aiColRecall;

  /// No description provided for @aiAllClasses.
  ///
  /// In en, this message translates to:
  /// **'All classes'**
  String get aiAllClasses;

  /// No description provided for @aiPrecisionExplain.
  ///
  /// In en, this message translates to:
  /// **'Precision: of the hazards the AI reports, how many are real. Recall: of the real hazards, how many it finds. Measured on the validation photos, not on Dhaka streets.'**
  String get aiPrecisionExplain;

  /// No description provided for @aiSource.
  ///
  /// In en, this message translates to:
  /// **'Source: {source}'**
  String aiSource(String source);

  /// No description provided for @locationOffNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'Location is off or not allowed.'**
  String get locationOffNotAllowed;

  /// No description provided for @gpsError.
  ///
  /// In en, this message translates to:
  /// **'GPS error: {error}'**
  String gpsError(String error);

  /// No description provided for @unmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get unmute;

  /// No description provided for @muteVoice.
  ///
  /// In en, this message translates to:
  /// **'Mute voice'**
  String get muteVoice;

  /// No description provided for @endRide.
  ///
  /// In en, this message translates to:
  /// **'End ride'**
  String get endRide;

  /// No description provided for @kmh.
  ///
  /// In en, this message translates to:
  /// **'km/h'**
  String get kmh;

  /// No description provided for @gpsMoving.
  ///
  /// In en, this message translates to:
  /// **'GPS: moving (precise)'**
  String get gpsMoving;

  /// No description provided for @gpsStopped.
  ///
  /// In en, this message translates to:
  /// **'GPS: stopped (saving battery)'**
  String get gpsStopped;

  /// No description provided for @plusMinusMeters.
  ///
  /// In en, this message translates to:
  /// **'±{m} m'**
  String plusMinusMeters(String m);

  /// No description provided for @rideExplain.
  ///
  /// In en, this message translates to:
  /// **'Warns about accepted hazards ahead within {m} m at this speed — once per hazard per ride. Works offline.'**
  String rideExplain(String m);

  /// No description provided for @severityShort.
  ///
  /// In en, this message translates to:
  /// **'Severity {n}/5'**
  String severityShort(String n);

  /// No description provided for @hazardsAhead.
  ///
  /// In en, this message translates to:
  /// **'Hazards ahead'**
  String get hazardsAhead;

  /// No description provided for @noHazardsAhead.
  ///
  /// In en, this message translates to:
  /// **'No accepted hazards within {m} m ahead.'**
  String noHazardsAhead(String m);

  /// No description provided for @metersShort.
  ///
  /// In en, this message translates to:
  /// **'{m} m'**
  String metersShort(String m);

  /// No description provided for @rideSavedCount.
  ///
  /// In en, this message translates to:
  /// **'{saved} accepted hazards saved on this phone · {warned} warned this ride'**
  String rideSavedCount(String saved, String warned);

  /// No description provided for @batteryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Battery level unavailable on this device.'**
  String get batteryUnavailable;

  /// No description provided for @batteryLine.
  ///
  /// In en, this message translates to:
  /// **'Battery {start}% → {now}% in {mins} min · {rate}'**
  String batteryLine(String start, String now, String mins, String rate);

  /// No description provided for @batteryEstimating.
  ///
  /// In en, this message translates to:
  /// **'estimating (needs 5 min)…'**
  String get batteryEstimating;

  /// No description provided for @batteryRate.
  ///
  /// In en, this message translates to:
  /// **'≈ {rate}%/hour'**
  String batteryRate(String rate);

  /// No description provided for @batteryNote.
  ///
  /// In en, this message translates to:
  /// **'Screen on + GPS; GPS slows down when you stop ({n} switches).'**
  String batteryNote(String n);

  /// No description provided for @recentNoPhoto.
  ///
  /// In en, this message translates to:
  /// **'This detection has no photo — use Report to take one.'**
  String get recentNoPhoto;

  /// No description provided for @recentClearTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear all recent detections?'**
  String get recentClearTitle;

  /// No description provided for @recentClearBody.
  ///
  /// In en, this message translates to:
  /// **'They are only reminders — no reports are deleted.'**
  String get recentClearBody;

  /// No description provided for @clearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear all'**
  String get clearAll;

  /// No description provided for @recentTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent detections'**
  String get recentTitle;

  /// No description provided for @recentExplain.
  ///
  /// In en, this message translates to:
  /// **'Hazards the dashcam warned you about. These are NOT reports — nothing is sent until you tap “Report this” and submit. Items are deleted after {days} days.'**
  String recentExplain(String days);

  /// No description provided for @recentEmpty.
  ///
  /// In en, this message translates to:
  /// **'No recent detections'**
  String get recentEmpty;

  /// No description provided for @noGpsThen.
  ///
  /// In en, this message translates to:
  /// **'No GPS at the time'**
  String get noGpsThen;

  /// No description provided for @dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// No description provided for @reportThis.
  ///
  /// In en, this message translates to:
  /// **'Report this'**
  String get reportThis;

  /// No description provided for @mapDefaultStart.
  ///
  /// In en, this message translates to:
  /// **'Dhaka, Bangladesh'**
  String get mapDefaultStart;

  /// No description provided for @mapDefaultDest.
  ///
  /// In en, this message translates to:
  /// **'Chittagong, Bangladesh'**
  String get mapDefaultDest;

  /// No description provided for @mapTitle.
  ///
  /// In en, this message translates to:
  /// **'Safe route planner'**
  String get mapTitle;

  /// No description provided for @mapGpsPoint.
  ///
  /// In en, this message translates to:
  /// **'GPS ({lat}, {lng})'**
  String mapGpsPoint(String lat, String lng);

  /// No description provided for @mapStartHint.
  ///
  /// In en, this message translates to:
  /// **'Start place (search)…'**
  String get mapStartHint;

  /// No description provided for @mapDestHint.
  ///
  /// In en, this message translates to:
  /// **'Destination (search)…'**
  String get mapDestHint;

  /// No description provided for @mapRouteSummary.
  ///
  /// In en, this message translates to:
  /// **'{km} km  •  {min} min'**
  String mapRouteSummary(String km, String min);

  /// No description provided for @mapSafety.
  ///
  /// In en, this message translates to:
  /// **'🛡️ Safety: {pct}%'**
  String mapSafety(String pct);

  /// No description provided for @mapCaution.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Caution: 1 hazard on this route!} other{Caution: {n} hazards on this route!}}'**
  String mapCaution(int count, String n);

  /// No description provided for @mapSafe.
  ///
  /// In en, this message translates to:
  /// **'Safe route: no accepted road hazards reported ahead.'**
  String get mapSafe;

  /// No description provided for @logOutQuestion.
  ///
  /// In en, this message translates to:
  /// **'Log out?'**
  String get logOutQuestion;

  /// No description provided for @officerOverview.
  ///
  /// In en, this message translates to:
  /// **'Officer Overview'**
  String get officerOverview;

  /// No description provided for @complaintFeed.
  ///
  /// In en, this message translates to:
  /// **'Complaint Feed'**
  String get complaintFeed;

  /// No description provided for @hazardHeatmap.
  ///
  /// In en, this message translates to:
  /// **'Hazard Heatmap'**
  String get hazardHeatmap;

  /// No description provided for @tabOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get tabOverview;

  /// No description provided for @tabComplaints.
  ///
  /// In en, this message translates to:
  /// **'Complaints'**
  String get tabComplaints;

  /// No description provided for @tabHeatmap.
  ///
  /// In en, this message translates to:
  /// **'Heatmap'**
  String get tabHeatmap;

  /// No description provided for @welcomeName.
  ///
  /// In en, this message translates to:
  /// **'Welcome, {name}'**
  String welcomeName(String name);

  /// No description provided for @statTotal.
  ///
  /// In en, this message translates to:
  /// **'Total Reported'**
  String get statTotal;

  /// No description provided for @statPending.
  ///
  /// In en, this message translates to:
  /// **'Pending Inspections'**
  String get statPending;

  /// No description provided for @statInProgress.
  ///
  /// In en, this message translates to:
  /// **'In-Progress Repairs'**
  String get statInProgress;

  /// No description provided for @statResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved Hazards'**
  String get statResolved;

  /// No description provided for @activeByType.
  ///
  /// In en, this message translates to:
  /// **'Active Hazards by Type'**
  String get activeByType;

  /// No description provided for @urgentPending.
  ///
  /// In en, this message translates to:
  /// **'Urgent: High-Severity Pending'**
  String get urgentPending;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAll;

  /// No description provided for @noUrgent.
  ///
  /// In en, this message translates to:
  /// **'No urgent pending complaints. 🎉'**
  String get noUrgent;

  /// No description provided for @sevFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All Severity'**
  String get sevFilterAll;

  /// No description provided for @sevFilterCritical.
  ///
  /// In en, this message translates to:
  /// **'Critical (5)'**
  String get sevFilterCritical;

  /// No description provided for @sevFilterHigh.
  ///
  /// In en, this message translates to:
  /// **'High (4+)'**
  String get sevFilterHigh;

  /// No description provided for @sevFilterModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate (3)'**
  String get sevFilterModerate;

  /// No description provided for @sevFilterLow.
  ///
  /// In en, this message translates to:
  /// **'Low (1-2)'**
  String get sevFilterLow;

  /// No description provided for @searchComplaints.
  ///
  /// In en, this message translates to:
  /// **'Search by ID, street, ward or hazard type'**
  String get searchComplaints;

  /// No description provided for @sortPriority.
  ///
  /// In en, this message translates to:
  /// **'Sort: Priority'**
  String get sortPriority;

  /// No description provided for @sortNewest.
  ///
  /// In en, this message translates to:
  /// **'Sort: Newest'**
  String get sortNewest;

  /// No description provided for @allWards.
  ///
  /// In en, this message translates to:
  /// **'All Zones/Wards'**
  String get allWards;

  /// No description provided for @allStatus.
  ///
  /// In en, this message translates to:
  /// **'All Status'**
  String get allStatus;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @showingCount.
  ///
  /// In en, this message translates to:
  /// **'Showing {shown} of {total} complaints'**
  String showingCount(String shown, String total);

  /// No description provided for @noFilterMatch.
  ///
  /// In en, this message translates to:
  /// **'No complaints match the filters.'**
  String get noFilterMatch;

  /// No description provided for @peopleConfirmed.
  ///
  /// In en, this message translates to:
  /// **'👥 {n} confirmed'**
  String peopleConfirmed(String n);

  /// No description provided for @reusedPhoto.
  ///
  /// In en, this message translates to:
  /// **'⚠️ Reused photo'**
  String get reusedPhoto;

  /// No description provided for @cameraOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the camera: {error}'**
  String cameraOpenFailed(String error);

  /// No description provided for @gpsAccProgress.
  ///
  /// In en, this message translates to:
  /// **'GPS ±{m} m…'**
  String gpsAccProgress(String m);

  /// No description provided for @setTypeSeverityFirst.
  ///
  /// In en, this message translates to:
  /// **'Set the hazard type and severity first.'**
  String get setTypeSeverityFirst;

  /// No description provided for @setEstimatedDate.
  ///
  /// In en, this message translates to:
  /// **'Please set an estimated completion date.'**
  String get setEstimatedDate;

  /// No description provided for @stillGettingGps.
  ///
  /// In en, this message translates to:
  /// **'Still getting GPS for the photo…'**
  String get stillGettingGps;

  /// No description provided for @resolvedSnack.
  ///
  /// In en, this message translates to:
  /// **'{id} resolved — removed from the driver hazard map; the reporter will be asked to confirm.'**
  String resolvedSnack(String id);

  /// No description provided for @updatedSnack.
  ///
  /// In en, this message translates to:
  /// **'{id} updated to “{status}”.'**
  String updatedSnack(String id, String status);

  /// No description provided for @inspectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Complaint Inspection • {id}'**
  String inspectionTitle(String id);

  /// No description provided for @rowLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get rowLocation;

  /// No description provided for @rowGps.
  ///
  /// In en, this message translates to:
  /// **'GPS'**
  String get rowGps;

  /// No description provided for @rowReported.
  ///
  /// In en, this message translates to:
  /// **'Reported'**
  String get rowReported;

  /// No description provided for @rowJurisdiction.
  ///
  /// In en, this message translates to:
  /// **'Jurisdiction'**
  String get rowJurisdiction;

  /// No description provided for @rowComplaint.
  ///
  /// In en, this message translates to:
  /// **'Complaint'**
  String get rowComplaint;

  /// No description provided for @updateRepairStatus.
  ///
  /// In en, this message translates to:
  /// **'Update Repair Status'**
  String get updateRepairStatus;

  /// No description provided for @saveStatusUpdate.
  ///
  /// In en, this message translates to:
  /// **'SAVE STATUS UPDATE'**
  String get saveStatusUpdate;

  /// No description provided for @aiManualReviewNote.
  ///
  /// In en, this message translates to:
  /// **'No AI detection — sent for manual review. Set the type and severity below.'**
  String get aiManualReviewNote;

  /// No description provided for @aiSummaryLine.
  ///
  /// In en, this message translates to:
  /// **'AI: {type} {pct}% · severity {sev}/5'**
  String aiSummaryLine(String type, String pct, String sev);

  /// No description provided for @aiDetectionsCount.
  ///
  /// In en, this message translates to:
  /// **'{n} detections'**
  String aiDetectionsCount(String n);

  /// No description provided for @modelLine.
  ///
  /// In en, this message translates to:
  /// **'Model: {v}'**
  String modelLine(String v);

  /// No description provided for @photoTakenLine.
  ///
  /// In en, this message translates to:
  /// **'Photo taken {time} (submitted {min} min later)'**
  String photoTakenLine(String time, String min);

  /// No description provided for @gpsAccLine.
  ///
  /// In en, this message translates to:
  /// **'GPS ±{m} m'**
  String gpsAccLine(String m);

  /// No description provided for @witnessesLine.
  ///
  /// In en, this message translates to:
  /// **'👥 {n} people confirmed on site'**
  String witnessesLine(String n);

  /// No description provided for @mergedLine.
  ///
  /// In en, this message translates to:
  /// **'{n} duplicate report(s) merged'**
  String mergedLine(String n);

  /// No description provided for @samePhotoLine.
  ///
  /// In en, this message translates to:
  /// **'⚠️ Same photo as report {id} — possible fake'**
  String samePhotoLine(String id);

  /// No description provided for @offlineCheckLine.
  ///
  /// In en, this message translates to:
  /// **'Duplicate-photo check was offline only'**
  String get offlineCheckLine;

  /// No description provided for @hazardType.
  ///
  /// In en, this message translates to:
  /// **'Hazard Type'**
  String get hazardType;

  /// No description provided for @selectType.
  ///
  /// In en, this message translates to:
  /// **'Select type'**
  String get selectType;

  /// No description provided for @severityWord.
  ///
  /// In en, this message translates to:
  /// **'Severity'**
  String get severityWord;

  /// No description provided for @correctionNote.
  ///
  /// In en, this message translates to:
  /// **'Will be saved as an officer correction (AI result is kept).'**
  String get correctionNote;

  /// No description provided for @correctedOn.
  ///
  /// In en, this message translates to:
  /// **'Corrected by an officer on {date}'**
  String correctedOn(String date);

  /// No description provided for @reopenedByReporter.
  ///
  /// In en, this message translates to:
  /// **'🔁 Reopened ×{n} by the reporter'**
  String reopenedByReporter(String n);

  /// No description provided for @lastAt.
  ///
  /// In en, this message translates to:
  /// **'last {date}'**
  String lastAt(String date);

  /// No description provided for @estimatedDate.
  ///
  /// In en, this message translates to:
  /// **'Estimated Completion Date'**
  String get estimatedDate;

  /// No description provided for @tapToSelect.
  ///
  /// In en, this message translates to:
  /// **'Tap to select'**
  String get tapToSelect;

  /// No description provided for @contractorNote.
  ///
  /// In en, this message translates to:
  /// **'Contractor / Work Order Note'**
  String get contractorNote;

  /// No description provided for @contractorHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. M/s Rahman Builders, WO-2291'**
  String get contractorHint;

  /// No description provided for @repairedAtLine.
  ///
  /// In en, this message translates to:
  /// **'Repaired {date}'**
  String repairedAtLine(String date);

  /// No description provided for @proofGpsLine.
  ///
  /// In en, this message translates to:
  /// **'proof GPS ±{m} m'**
  String proofGpsLine(String m);

  /// No description provided for @retake.
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get retake;

  /// No description provided for @proofRequired.
  ///
  /// In en, this message translates to:
  /// **'Required: after-repair photo taken on site (camera only, within {m} m of the report).'**
  String proofRequired(String m);

  /// No description provided for @takeProofPhoto.
  ///
  /// In en, this message translates to:
  /// **'Take proof photo'**
  String get takeProofPhoto;

  /// No description provided for @proofOk.
  ///
  /// In en, this message translates to:
  /// **'✓ Proof OK: {time} · GPS ±{acc} m, {dist} m from the report'**
  String proofOk(String time, String acc, String dist);

  /// No description provided for @proofExplain.
  ///
  /// In en, this message translates to:
  /// **'The repair time is the time of the proof photo. Saving as Repaired removes this hazard from drivers\' map warnings; the reporter is asked to confirm the fix.'**
  String get proofExplain;

  /// No description provided for @authAuto.
  ///
  /// In en, this message translates to:
  /// **'auto-detected from your location'**
  String get authAuto;

  /// No description provided for @authFromAddress.
  ///
  /// In en, this message translates to:
  /// **'from the address (outside the bundled boundaries)'**
  String get authFromAddress;

  /// No description provided for @authOutside.
  ///
  /// In en, this message translates to:
  /// **'outside the city corporations'**
  String get authOutside;

  /// No description provided for @photoMissing.
  ///
  /// In en, this message translates to:
  /// **'The captured photo is missing: {error}'**
  String photoMissing(String error);

  /// No description provided for @cantReadPhoto.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read the photo: {error}'**
  String cantReadPhoto(String error);

  /// No description provided for @aiFailed.
  ///
  /// In en, this message translates to:
  /// **'AI analysis failed: {error}'**
  String aiFailed(String error);

  /// No description provided for @aiFailedModel.
  ///
  /// In en, this message translates to:
  /// **'AI analysis failed: the model couldn\'t load ({error}).'**
  String aiFailedModel(String error);

  /// No description provided for @aiFailedDecode.
  ///
  /// In en, this message translates to:
  /// **'AI analysis failed: the photo couldn\'t be decoded.'**
  String get aiFailedDecode;

  /// No description provided for @photoTooDark.
  ///
  /// In en, this message translates to:
  /// **'The photo is too dark or blank.'**
  String get photoTooDark;

  /// No description provided for @locationOffSettings.
  ///
  /// In en, this message translates to:
  /// **'Location is off or not allowed. Turn on Location for NogorSheba in Settings to report.'**
  String get locationOffSettings;

  /// No description provided for @noGpsFix.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t get a GPS fix — move outdoors and tap “Wait for better GPS”.'**
  String get noGpsFix;

  /// No description provided for @gpsOnly.
  ///
  /// In en, this message translates to:
  /// **'GPS is only ±{acc} m (need ≤ {max} m).'**
  String gpsOnly(String acc, String max);

  /// No description provided for @boundariesNotLoaded.
  ///
  /// In en, this message translates to:
  /// **'Boundaries not loaded — using approximate areas'**
  String get boundariesNotLoaded;

  /// No description provided for @authorityFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t determine the city corporation ({error})'**
  String authorityFailed(String error);

  /// No description provided for @addressFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t get address, using coordinates'**
  String get addressFailed;

  /// No description provided for @blockTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo of the hazard first.'**
  String get blockTakePhoto;

  /// No description provided for @blockCheckingPhoto.
  ///
  /// In en, this message translates to:
  /// **'Checking the photo…'**
  String get blockCheckingPhoto;

  /// No description provided for @blockAnalysing.
  ///
  /// In en, this message translates to:
  /// **'Wait — the photo is still being analysed.'**
  String get blockAnalysing;

  /// No description provided for @blockNoAiResult.
  ///
  /// In en, this message translates to:
  /// **'No AI result — retake the photo, or tick “Send for manual review”.'**
  String get blockNoAiResult;

  /// No description provided for @blockNotAnalysed.
  ///
  /// In en, this message translates to:
  /// **'The photo wasn\'t analysed — retake it.'**
  String get blockNotAnalysed;

  /// No description provided for @blockLocationNeeded.
  ///
  /// In en, this message translates to:
  /// **'Location is needed to report.'**
  String get blockLocationNeeded;

  /// No description provided for @blockWaitingGpsNeed.
  ///
  /// In en, this message translates to:
  /// **'Waiting for GPS (±{acc} m, need ≤ {max} m)…'**
  String blockWaitingGpsNeed(String acc, String max);

  /// No description provided for @blockGpsWeak.
  ///
  /// In en, this message translates to:
  /// **'GPS is ±{acc} m — wait for better GPS (≤ {max} m).'**
  String blockGpsWeak(String acc, String max);

  /// No description provided for @blockAuthority.
  ///
  /// In en, this message translates to:
  /// **'Still determining the authority from your location…'**
  String get blockAuthority;

  /// No description provided for @confirmReport.
  ///
  /// In en, this message translates to:
  /// **'Confirm your report'**
  String get confirmReport;

  /// No description provided for @sumType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get sumType;

  /// No description provided for @sumSeverity.
  ///
  /// In en, this message translates to:
  /// **'Severity'**
  String get sumSeverity;

  /// No description provided for @sumAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get sumAddress;

  /// No description provided for @sumAuthority.
  ///
  /// In en, this message translates to:
  /// **'Authority'**
  String get sumAuthority;

  /// No description provided for @sumComplaint.
  ///
  /// In en, this message translates to:
  /// **'Complaint'**
  String get sumComplaint;

  /// No description provided for @noneDash.
  ///
  /// In en, this message translates to:
  /// **'— (none)'**
  String get noneDash;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @submit.
  ///
  /// In en, this message translates to:
  /// **'Submit'**
  String get submit;

  /// No description provided for @notLoggedIn.
  ///
  /// In en, this message translates to:
  /// **'You\'re not logged in — log in again to report.'**
  String get notLoggedIn;

  /// No description provided for @ownDuplicate.
  ///
  /// In en, this message translates to:
  /// **'You already reported this hazard ({id}).'**
  String ownDuplicate(String id);

  /// No description provided for @saveFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the report'**
  String get saveFailedTitle;

  /// No description provided for @errorDetail.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String errorDetail(String error);

  /// No description provided for @savedNoSync.
  ///
  /// In en, this message translates to:
  /// **'Saved on phone. (Online sync is not available.)'**
  String get savedNoSync;

  /// No description provided for @savedOffline.
  ///
  /// In en, this message translates to:
  /// **'Saved on phone — will upload when you\'re online.'**
  String get savedOffline;

  /// No description provided for @uploadedTo.
  ///
  /// In en, this message translates to:
  /// **'Uploaded to {authority}.'**
  String uploadedTo(String authority);

  /// No description provided for @uploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Saved on phone, upload failed: {error} (it will retry automatically).'**
  String uploadFailed(String error);

  /// No description provided for @uploadFailedUnknown.
  ///
  /// In en, this message translates to:
  /// **'not signed in to the server, or timed out'**
  String get uploadFailedUnknown;

  /// No description provided for @mergedBody.
  ///
  /// In en, this message translates to:
  /// **'This hazard was already reported nearby ({id}). Your report was added as a confirmation — now confirmed by {n} reports.'**
  String mergedBody(String id, String n);

  /// No description provided for @manualSentBody.
  ///
  /// In en, this message translates to:
  /// **'Sent to {authority} for manual review. An officer will set the hazard type and severity.'**
  String manualSentBody(String authority);

  /// No description provided for @sentBody.
  ///
  /// In en, this message translates to:
  /// **'Sent to {authority}. Status: Waiting for review. It appears on the hazard map once an officer accepts it.'**
  String sentBody(String authority);

  /// No description provided for @notPersisted.
  ///
  /// In en, this message translates to:
  /// **'⚠️ Couldn\'t confirm it was written to phone storage — keep the app open until it uploads.'**
  String get notPersisted;

  /// No description provided for @reportSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Report submitted'**
  String get reportSubmitted;

  /// No description provided for @viewInMyReports.
  ///
  /// In en, this message translates to:
  /// **'View in My Reports'**
  String get viewInMyReports;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @unknownManual.
  ///
  /// In en, this message translates to:
  /// **'Unknown — manual review'**
  String get unknownManual;

  /// No description provided for @lookingUpAddress.
  ///
  /// In en, this message translates to:
  /// **'{coords} (looking up address…)'**
  String lookingUpAddress(String coords);

  /// No description provided for @reportTitle.
  ///
  /// In en, this message translates to:
  /// **'Report Road Hazard'**
  String get reportTitle;

  /// No description provided for @reportIntro.
  ///
  /// In en, this message translates to:
  /// **'Take a clear photo of the hazard on site — camera only, not from the gallery. The AI decides the type and severity; your location is added automatically.'**
  String get reportIntro;

  /// No description provided for @takePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get takePhoto;

  /// No description provided for @photoValidFor.
  ///
  /// In en, this message translates to:
  /// **'📷 {time} · valid for {min} min'**
  String photoValidFor(String time, String min);

  /// No description provided for @analyzingPhoto.
  ///
  /// In en, this message translates to:
  /// **'Analyzing photo…'**
  String get analyzingPhoto;

  /// No description provided for @hazardCategoryAi.
  ///
  /// In en, this message translates to:
  /// **'Hazard Category (AI)'**
  String get hazardCategoryAi;

  /// No description provided for @hazardsFoundMostSevere.
  ///
  /// In en, this message translates to:
  /// **'{n} hazards found — the most severe is used.'**
  String hazardsFoundMostSevere(String n);

  /// No description provided for @severityAi.
  ///
  /// In en, this message translates to:
  /// **'Severity (AI)'**
  String get severityAi;

  /// No description provided for @why.
  ///
  /// In en, this message translates to:
  /// **'Why: {text}'**
  String why(String text);

  /// No description provided for @aiFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'AI analysis failed'**
  String get aiFailedTitle;

  /// No description provided for @noHazardDetected.
  ///
  /// In en, this message translates to:
  /// **'No hazard detected'**
  String get noHazardDetected;

  /// No description provided for @retakeOrManual.
  ///
  /// In en, this message translates to:
  /// **'Retake the photo, or send it for manual review.'**
  String get retakeOrManual;

  /// No description provided for @retakeCloser.
  ///
  /// In en, this message translates to:
  /// **'Retake the photo closer and in good light.'**
  String get retakeCloser;

  /// No description provided for @sendManualReview.
  ///
  /// In en, this message translates to:
  /// **'Send for manual review'**
  String get sendManualReview;

  /// No description provided for @manualReviewSub.
  ///
  /// In en, this message translates to:
  /// **'An officer will check the photo and set the type and severity.'**
  String get manualReviewSub;

  /// No description provided for @locationWord.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get locationWord;

  /// No description provided for @whereSeen.
  ///
  /// In en, this message translates to:
  /// **'Where the hazard was seen'**
  String get whereSeen;

  /// No description provided for @yourLocationAcc.
  ///
  /// In en, this message translates to:
  /// **'Your location · ±{acc} m'**
  String yourLocationAcc(String acc);

  /// No description provided for @useCurrentLocation.
  ///
  /// In en, this message translates to:
  /// **'GPS was weak then — use my current location'**
  String get useCurrentLocation;

  /// No description provided for @waitBetterGps.
  ///
  /// In en, this message translates to:
  /// **'Wait for better GPS (need ≤ {max} m)'**
  String waitBetterGps(String max);

  /// No description provided for @authorityWord.
  ///
  /// In en, this message translates to:
  /// **'Authority'**
  String get authorityWord;

  /// No description provided for @detectedFromLocation.
  ///
  /// In en, this message translates to:
  /// **'Detected from your location…'**
  String get detectedFromLocation;

  /// No description provided for @complaintLabel.
  ///
  /// In en, this message translates to:
  /// **'Complaint (optional, but it helps the officer)'**
  String get complaintLabel;

  /// No description provided for @complaintHint.
  ///
  /// In en, this message translates to:
  /// **'Describe the problem — how long, who is affected…'**
  String get complaintHint;

  /// No description provided for @submitting.
  ///
  /// In en, this message translates to:
  /// **'Submitting…'**
  String get submitting;

  /// No description provided for @reviewAndSubmit.
  ///
  /// In en, this message translates to:
  /// **'REVIEW & SUBMIT'**
  String get reviewAndSubmit;

  /// No description provided for @savedToRecent.
  ///
  /// In en, this message translates to:
  /// **'{type} saved to Recent detections'**
  String savedToRecent(String type);

  /// No description provided for @stopVehicleFirst.
  ///
  /// In en, this message translates to:
  /// **'Stop the vehicle first — then report from Recent detections'**
  String get stopVehicleFirst;

  /// No description provided for @couldntCapture.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t capture a photo'**
  String get couldntCapture;

  /// No description provided for @reportSubmittedTick.
  ///
  /// In en, this message translates to:
  /// **'✓ Report submitted'**
  String get reportSubmittedTick;

  /// No description provided for @voiceAlertsLang.
  ///
  /// In en, this message translates to:
  /// **'Voice alerts: {lang} (this session)'**
  String voiceAlertsLang(String lang);

  /// No description provided for @banglaVoiceMissing.
  ///
  /// In en, this message translates to:
  /// **'Bangla voice isn\'t installed on this phone — using English. Install it in Settings › Text-to-speech.'**
  String get banglaVoiceMissing;

  /// No description provided for @modelFailedDetectionOff.
  ///
  /// In en, this message translates to:
  /// **'AI model failed to load — detection is off'**
  String get modelFailedDetectionOff;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @modelFailedShort.
  ///
  /// In en, this message translates to:
  /// **'Model failed: {error}'**
  String modelFailedShort(String error);

  /// No description provided for @loadingModel.
  ///
  /// In en, this message translates to:
  /// **'Loading model…'**
  String get loadingModel;

  /// No description provided for @startingDashcam.
  ///
  /// In en, this message translates to:
  /// **'Starting the dashcam…'**
  String get startingDashcam;

  /// No description provided for @sensitivity.
  ///
  /// In en, this message translates to:
  /// **'Sens {pct}%'**
  String sensitivity(String pct);

  /// No description provided for @stopToReport.
  ///
  /// In en, this message translates to:
  /// **'Stop to report'**
  String get stopToReport;

  /// No description provided for @warningAhead.
  ///
  /// In en, this message translates to:
  /// **'WARNING: {type} ahead!'**
  String warningAhead(String type);

  /// No description provided for @dashcamCardDetail.
  ///
  /// In en, this message translates to:
  /// **'Severity {sev}/5 • AI {pct}% • model {model} • Keep a safe distance'**
  String dashcamCardDetail(String sev, String pct, String model);

  /// No description provided for @savedReportWhenStop.
  ///
  /// In en, this message translates to:
  /// **'Saved to Recent detections — report it when you stop'**
  String get savedReportWhenStop;

  /// No description provided for @frameTooDark.
  ///
  /// In en, this message translates to:
  /// **'Too dark / camera covered'**
  String get frameTooDark;

  /// No description provided for @frameUniform.
  ///
  /// In en, this message translates to:
  /// **'View too uniform / camera covered'**
  String get frameUniform;

  /// No description provided for @blurTitle.
  ///
  /// In en, this message translates to:
  /// **'Blur faces & number plates'**
  String get blurTitle;

  /// No description provided for @blurUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get blurUndo;

  /// No description provided for @blurHint.
  ///
  /// In en, this message translates to:
  /// **'Drag over a number plate or anything private to blur it, or tap to add a box. Faces found by the phone are blurred automatically.'**
  String get blurHint;

  /// No description provided for @blurFaceLocked.
  ///
  /// In en, this message translates to:
  /// **'Face — always blurred'**
  String get blurFaceLocked;

  /// No description provided for @blurRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove this blur'**
  String get blurRemove;

  /// No description provided for @blurCounts.
  ///
  /// In en, this message translates to:
  /// **'{faces} faces · {areas} areas blurred'**
  String blurCounts(String faces, String areas);

  /// No description provided for @blurDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get blurDone;

  /// No description provided for @blurAreasButton.
  ///
  /// In en, this message translates to:
  /// **'Blur faces / number plates'**
  String get blurAreasButton;

  /// No description provided for @facesBlurredNote.
  ///
  /// In en, this message translates to:
  /// **'{n} face(s) blurred automatically'**
  String facesBlurredNote(String n);

  /// No description provided for @noFacesFound.
  ///
  /// In en, this message translates to:
  /// **'No faces found — blur number plates yourself if visible'**
  String get noFacesFound;

  /// No description provided for @faceCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check for faces — if people are visible, blur them yourself'**
  String get faceCheckFailed;

  /// No description provided for @privacyOnlyBlurredUploaded.
  ///
  /// In en, this message translates to:
  /// **'Only the blurred photo is uploaded. The original stays on this phone and is deleted after sending.'**
  String get privacyOnlyBlurredUploaded;

  /// No description provided for @officerBlurButton.
  ///
  /// In en, this message translates to:
  /// **'Blur an area'**
  String get officerBlurButton;

  /// No description provided for @officerBlurSaved.
  ///
  /// In en, this message translates to:
  /// **'Blurred photo saved — the old photo is deleted from the server after upload.'**
  String get officerBlurSaved;

  /// No description provided for @photoNotAvailable.
  ///
  /// In en, this message translates to:
  /// **'The photo isn\'t available on this phone yet.'**
  String get photoNotAvailable;

  /// No description provided for @privacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacyTitle;

  /// No description provided for @privCollectTitle.
  ///
  /// In en, this message translates to:
  /// **'What we collect'**
  String get privCollectTitle;

  /// No description provided for @privCollectBody.
  ///
  /// In en, this message translates to:
  /// **'• A photo of the hazard — faces are blurred on your phone, and you can blur number plates.\n• The GPS location of the hazard, its accuracy and the time.\n• Your complaint text, if you write one.\n• The AI\'s result for the photo.\n• Your account email and name.\n• When you tap “I see it too”: your GPS position at that moment.'**
  String get privCollectBody;

  /// No description provided for @privWhyTitle.
  ///
  /// In en, this message translates to:
  /// **'Why'**
  String get privWhyTitle;

  /// No description provided for @privWhyBody.
  ///
  /// In en, this message translates to:
  /// **'To send each complaint to the right city corporation, to let officers find and fix the hazard, to stop fake or duplicate reports, and to warn other road users about accepted hazards.'**
  String get privWhyBody;

  /// No description provided for @privWhoTitle.
  ///
  /// In en, this message translates to:
  /// **'Who can see it'**
  String get privWhoTitle;

  /// No description provided for @privWhoBody.
  ///
  /// In en, this message translates to:
  /// **'• Officers of the responsible city corporation: the full report.\n• Other NogorSheba users: the hazard, its blurred photo, address and status — never your name or email.\n• Nobody else. Your data is not sold or shared with advertisers.\nData is stored in Google Firebase (Firestore).'**
  String get privWhoBody;

  /// No description provided for @privHowLongTitle.
  ///
  /// In en, this message translates to:
  /// **'How long it is kept'**
  String get privHowLongTitle;

  /// No description provided for @privHowLongBody.
  ///
  /// In en, this message translates to:
  /// **'• Original, unblurred photos: only on your phone, deleted as soon as the report is sent.\n• Dashcam “Recent detections”: on your phone only, deleted after {days} days.\n• Reports on the server: until you delete them or your account. Deleting your account removes your pending reports; reports the city already accepted stay as a public record of the hazard, with your name and complaint text removed.'**
  String privHowLongBody(String days);

  /// No description provided for @privAiTitle.
  ///
  /// In en, this message translates to:
  /// **'Improving the AI'**
  String get privAiTitle;

  /// No description provided for @privAiToggle.
  ///
  /// In en, this message translates to:
  /// **'Use my report photos to improve the AI'**
  String get privAiToggle;

  /// No description provided for @privAiToggleSub.
  ///
  /// In en, this message translates to:
  /// **'Off by default. Applies to reports you send from now on; only the blurred photos are used.'**
  String get privAiToggleSub;

  /// No description provided for @privDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete my account and data'**
  String get privDeleteTitle;

  /// No description provided for @privDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Removes your account, your pending reports and their photos, your “I see it too” confirmations and everything stored on this phone. Accepted reports stay as public hazard records without your name or text. This cannot be undone.'**
  String get privDeleteBody;

  /// No description provided for @privDeleteButton.
  ///
  /// In en, this message translates to:
  /// **'Delete my account and data'**
  String get privDeleteButton;

  /// No description provided for @privDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete everything?'**
  String get privDeleteConfirmTitle;

  /// No description provided for @privDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Enter your password to confirm. You need to be online.'**
  String get privDeleteConfirmBody;

  /// No description provided for @privDeleteGo.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get privDeleteGo;

  /// No description provided for @privDeleting.
  ///
  /// In en, this message translates to:
  /// **'Deleting…'**
  String get privDeleting;

  /// No description provided for @privDeleted.
  ///
  /// In en, this message translates to:
  /// **'Your account and data were deleted.'**
  String get privDeleted;

  /// No description provided for @privDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t delete: {error}'**
  String privDeleteFailed(String error);

  /// No description provided for @privDeleteOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline — connect to the internet to delete your account.'**
  String get privDeleteOffline;

  /// No description provided for @privOfficerNote.
  ///
  /// In en, this message translates to:
  /// **'Officer accounts are managed by your city corporation\'s administrator.'**
  String get privOfficerNote;

  /// No description provided for @aiConsentLine.
  ///
  /// In en, this message translates to:
  /// **'Reporter allowed this photo to be used to improve the AI'**
  String get aiConsentLine;

  /// No description provided for @blurredLine.
  ///
  /// In en, this message translates to:
  /// **'{faces} face(s) and {areas} area(s) blurred'**
  String blurredLine(String faces, String areas);

  /// No description provided for @deletedUser.
  ///
  /// In en, this message translates to:
  /// **'Deleted user'**
  String get deletedUser;

  /// No description provided for @appVersionRow.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get appVersionRow;

  /// No description provided for @evalUnlockedSnack.
  ///
  /// In en, this message translates to:
  /// **'Evaluation tools unlocked'**
  String get evalUnlockedSnack;

  /// No description provided for @evalTapsLeft.
  ///
  /// In en, this message translates to:
  /// **'{n} more taps for evaluation tools'**
  String evalTapsLeft(String n);

  /// No description provided for @evalToolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Evaluation tools'**
  String get evalToolsTitle;

  /// No description provided for @evalToolsSub.
  ///
  /// In en, this message translates to:
  /// **'For the project report: field test, benchmark, usability survey'**
  String get evalToolsSub;

  /// No description provided for @evalToolsNote.
  ///
  /// In en, this message translates to:
  /// **'Everything here stays on this phone until you export it as CSV.'**
  String get evalToolsNote;

  /// No description provided for @exportCsv.
  ///
  /// In en, this message translates to:
  /// **'Export CSV'**
  String get exportCsv;

  /// No description provided for @nothingToExport.
  ///
  /// In en, this message translates to:
  /// **'Nothing recorded yet.'**
  String get nothingToExport;

  /// No description provided for @fieldTestTitle.
  ///
  /// In en, this message translates to:
  /// **'Field test'**
  String get fieldTestTitle;

  /// No description provided for @fieldTestSub.
  ///
  /// In en, this message translates to:
  /// **'Photograph real streets and mark what is really there'**
  String get fieldTestSub;

  /// No description provided for @fieldTestIntro.
  ///
  /// In en, this message translates to:
  /// **'Take a photo, then tap what is really in it. The app records the AI\'s answer, its confidence and speed, GPS and lighting. Photos stay on this phone.'**
  String get fieldTestIntro;

  /// No description provided for @ftTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take test photo'**
  String get ftTakePhoto;

  /// No description provided for @ftAiSays.
  ///
  /// In en, this message translates to:
  /// **'AI says: {answer}'**
  String ftAiSays(String answer);

  /// No description provided for @ftNone.
  ///
  /// In en, this message translates to:
  /// **'No hazard'**
  String get ftNone;

  /// No description provided for @ftWhatIsThere.
  ///
  /// In en, this message translates to:
  /// **'What is really in the photo?'**
  String get ftWhatIsThere;

  /// No description provided for @ftLighting.
  ///
  /// In en, this message translates to:
  /// **'Lighting'**
  String get ftLighting;

  /// No description provided for @ftDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get ftDay;

  /// No description provided for @ftNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get ftNight;

  /// No description provided for @ftSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved ({n} photos so far)'**
  String ftSaved(String n);

  /// No description provided for @ftSummary.
  ///
  /// In en, this message translates to:
  /// **'{n} photos · {pct}% correct · avg {ms} ms'**
  String ftSummary(String n, String pct, String ms);

  /// No description provided for @ftCorrect.
  ///
  /// In en, this message translates to:
  /// **'correct'**
  String get ftCorrect;

  /// No description provided for @ftWrong.
  ///
  /// In en, this message translates to:
  /// **'wrong'**
  String get ftWrong;

  /// No description provided for @ftDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete this test photo'**
  String get ftDelete;

  /// No description provided for @ftAnalyzing.
  ///
  /// In en, this message translates to:
  /// **'Running the AI…'**
  String get ftAnalyzing;

  /// No description provided for @benchTitle.
  ///
  /// In en, this message translates to:
  /// **'Performance benchmark'**
  String get benchTitle;

  /// No description provided for @benchSub.
  ///
  /// In en, this message translates to:
  /// **'Model speed on 100 frames, battery use while driving'**
  String get benchSub;

  /// No description provided for @benchFramesTitle.
  ///
  /// In en, this message translates to:
  /// **'Speed: {n} frames'**
  String benchFramesTitle(String n);

  /// No description provided for @benchFramesBody.
  ///
  /// In en, this message translates to:
  /// **'Runs the model on the bundled pothole photo {n} times (after {w} warm-up runs) and measures each inference.'**
  String benchFramesBody(String n, String w);

  /// No description provided for @benchRun.
  ///
  /// In en, this message translates to:
  /// **'Run'**
  String get benchRun;

  /// No description provided for @benchRunning.
  ///
  /// In en, this message translates to:
  /// **'Running… {done}/{total}'**
  String benchRunning(String done, String total);

  /// No description provided for @benchResult.
  ///
  /// In en, this message translates to:
  /// **'avg {avg} ms · min {min} · max {max} · p95 {p95} · ≈{fps} FPS · {delegate}'**
  String benchResult(String avg, String min, String max, String p95, String fps,
      String delegate);

  /// No description provided for @benchBatteryTitle.
  ///
  /// In en, this message translates to:
  /// **'Battery: {min}-minute dashcam session'**
  String benchBatteryTitle(String min);

  /// No description provided for @benchBatteryBody.
  ///
  /// In en, this message translates to:
  /// **'Opens the dashcam with detection running for {min} minutes and measures the battery drop. Unplug the charger first. iPhones report battery in 1% steps, so a short session is a rough estimate.'**
  String benchBatteryBody(String min);

  /// No description provided for @benchStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get benchStart;

  /// No description provided for @benchBatteryResult.
  ///
  /// In en, this message translates to:
  /// **'Battery {start}% → {end}% in {min} min (≈{rate}%/hour) · avg {avg} ms · {fps} FPS'**
  String benchBatteryResult(String start, String end, String min, String rate,
      String avg, String fps);

  /// No description provided for @benchCharging.
  ///
  /// In en, this message translates to:
  /// **'Unplug the charger for a fair battery test.'**
  String get benchCharging;

  /// No description provided for @benchHistory.
  ///
  /// In en, this message translates to:
  /// **'Previous runs'**
  String get benchHistory;

  /// No description provided for @benchSessionBanner.
  ///
  /// In en, this message translates to:
  /// **'Battery test: {left} left'**
  String benchSessionBanner(String left);

  /// No description provided for @benchSessionStopped.
  ///
  /// In en, this message translates to:
  /// **'Battery test stopped early — saved {min} minutes.'**
  String benchSessionStopped(String min);

  /// No description provided for @susTitle.
  ///
  /// In en, this message translates to:
  /// **'Usability survey (SUS)'**
  String get susTitle;

  /// No description provided for @susSub.
  ///
  /// In en, this message translates to:
  /// **'10 questions · hand the phone to the participant'**
  String get susSub;

  /// No description provided for @susIntro.
  ///
  /// In en, this message translates to:
  /// **'Please answer after using NogorSheba. There are no right or wrong answers.'**
  String get susIntro;

  /// No description provided for @susParticipant.
  ///
  /// In en, this message translates to:
  /// **'Participant {id}'**
  String susParticipant(String id);

  /// No description provided for @susQ1.
  ///
  /// In en, this message translates to:
  /// **'I think that I would like to use this app frequently.'**
  String get susQ1;

  /// No description provided for @susQ2.
  ///
  /// In en, this message translates to:
  /// **'I found the app unnecessarily complex.'**
  String get susQ2;

  /// No description provided for @susQ3.
  ///
  /// In en, this message translates to:
  /// **'I thought the app was easy to use.'**
  String get susQ3;

  /// No description provided for @susQ4.
  ///
  /// In en, this message translates to:
  /// **'I think that I would need the support of a technical person to be able to use this app.'**
  String get susQ4;

  /// No description provided for @susQ5.
  ///
  /// In en, this message translates to:
  /// **'I found the various functions in this app were well integrated.'**
  String get susQ5;

  /// No description provided for @susQ6.
  ///
  /// In en, this message translates to:
  /// **'I thought there was too much inconsistency in this app.'**
  String get susQ6;

  /// No description provided for @susQ7.
  ///
  /// In en, this message translates to:
  /// **'I would imagine that most people would learn to use this app very quickly.'**
  String get susQ7;

  /// No description provided for @susQ8.
  ///
  /// In en, this message translates to:
  /// **'I found the app very cumbersome to use.'**
  String get susQ8;

  /// No description provided for @susQ9.
  ///
  /// In en, this message translates to:
  /// **'I felt very confident using the app.'**
  String get susQ9;

  /// No description provided for @susQ10.
  ///
  /// In en, this message translates to:
  /// **'I needed to learn a lot of things before I could get going with this app.'**
  String get susQ10;

  /// No description provided for @susScale1.
  ///
  /// In en, this message translates to:
  /// **'Strongly disagree'**
  String get susScale1;

  /// No description provided for @susScale2.
  ///
  /// In en, this message translates to:
  /// **'Disagree'**
  String get susScale2;

  /// No description provided for @susScale3.
  ///
  /// In en, this message translates to:
  /// **'Neutral'**
  String get susScale3;

  /// No description provided for @susScale4.
  ///
  /// In en, this message translates to:
  /// **'Agree'**
  String get susScale4;

  /// No description provided for @susScale5.
  ///
  /// In en, this message translates to:
  /// **'Strongly agree'**
  String get susScale5;

  /// No description provided for @susSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit answers'**
  String get susSubmit;

  /// No description provided for @susAnswerAll.
  ///
  /// In en, this message translates to:
  /// **'Please answer all 10 questions ({n} left).'**
  String susAnswerAll(String n);

  /// No description provided for @susThanks.
  ///
  /// In en, this message translates to:
  /// **'Thank you! Score: {score} ({adjective})'**
  String susThanks(String score, String adjective);

  /// No description provided for @susNext.
  ///
  /// In en, this message translates to:
  /// **'Next participant'**
  String get susNext;

  /// No description provided for @susResults.
  ///
  /// In en, this message translates to:
  /// **'{n} responses · mean SUS {mean} (SD {sd})'**
  String susResults(String n, String mean, String sd);

  /// No description provided for @susStart.
  ///
  /// In en, this message translates to:
  /// **'Start survey'**
  String get susStart;

  /// No description provided for @susQuestionOf.
  ///
  /// In en, this message translates to:
  /// **'Question {n} of 10'**
  String susQuestionOf(String n);

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeNote.
  ///
  /// In en, this message translates to:
  /// **'“System” follows your phone\'s light or dark mode. Camera screens always stay dark.'**
  String get themeNote;

  /// No description provided for @banglaDigits.
  ///
  /// In en, this message translates to:
  /// **'Bangla digits (১২৩)'**
  String get banglaDigits;

  /// No description provided for @banglaDigitsSub.
  ///
  /// In en, this message translates to:
  /// **'Show numbers, dates and times in Bangla digits when the language is Bangla'**
  String get banglaDigitsSub;

  /// No description provided for @switchLanguage.
  ///
  /// In en, this message translates to:
  /// **'Switch language'**
  String get switchLanguage;

  /// No description provided for @stNoFrame.
  ///
  /// In en, this message translates to:
  /// **'No frame processed yet'**
  String get stNoFrame;

  /// No description provided for @stSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Save failed: {error}'**
  String stSaveFailed(String error);

  /// No description provided for @stRunning.
  ///
  /// In en, this message translates to:
  /// **'Running self-test on the pothole photo…'**
  String get stRunning;

  /// No description provided for @stTitle.
  ///
  /// In en, this message translates to:
  /// **'Model self-test'**
  String get stTitle;

  /// No description provided for @stShareInput.
  ///
  /// In en, this message translates to:
  /// **'Share input PNG'**
  String get stShareInput;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @stFailed.
  ///
  /// In en, this message translates to:
  /// **'Self-test failed: {error}'**
  String stFailed(String error);

  /// No description provided for @chooseLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'ভাষা বেছে নিন\nChoose your language'**
  String get chooseLanguageTitle;

  /// No description provided for @chooseLanguageSub.
  ///
  /// In en, this message translates to:
  /// **'আপনি পরে সেটিংসে বদলাতে পারবেন।\nYou can change it later in Settings.'**
  String get chooseLanguageSub;

  /// No description provided for @changeLanguageLink.
  ///
  /// In en, this message translates to:
  /// **'ভাষা বদলান / Change language'**
  String get changeLanguageLink;

  /// No description provided for @loadingProfile.
  ///
  /// In en, this message translates to:
  /// **'Loading your profile…'**
  String get loadingProfile;

  /// No description provided for @viewInstructionsAgain.
  ///
  /// In en, this message translates to:
  /// **'View instructions again'**
  String get viewInstructionsAgain;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @offPage1Title.
  ///
  /// In en, this message translates to:
  /// **'Your city\'s complaints'**
  String get offPage1Title;

  /// No description provided for @offPage1Body.
  ///
  /// In en, this message translates to:
  /// **'Citizens\' reports for your city corporation arrive in the Complaints tab, sorted by priority: severity, how many people confirmed it, and how long it has been open.\n\nThe Overview shows urgent reports and your accountability numbers.'**
  String get offPage1Body;

  /// No description provided for @offPage2Title.
  ///
  /// In en, this message translates to:
  /// **'Review and accept'**
  String get offPage2Title;

  /// No description provided for @offPage2Body.
  ///
  /// In en, this message translates to:
  /// **'Open a report to see the photo (faces already blurred), the AI\'s suggestion and confidence, the GPS location and the citizen\'s complaint.\n\nIf the AI got the type or severity wrong, correct it — your correction is recorded. To accept, choose “In Progress” and set an expected completion date.'**
  String get offPage2Body;

  /// No description provided for @offPage3Title.
  ///
  /// In en, this message translates to:
  /// **'Repair with proof'**
  String get offPage3Title;

  /// No description provided for @offPage3Body.
  ///
  /// In en, this message translates to:
  /// **'When the work is done, choose “Repaired” and take a photo on site — within {m} m of the report. Gallery photos are not accepted.\n\nThe citizen is then asked whether it is really fixed. If not, it reopens and counts on your scorecard.'**
  String offPage3Body(String m);

  /// No description provided for @offPage4Title.
  ///
  /// In en, this message translates to:
  /// **'Not a real hazard?'**
  String get offPage4Title;

  /// No description provided for @offPage4Body.
  ///
  /// In en, this message translates to:
  /// **'If a report is wrong, correct its type, or send it back to “Pending” with a note — there is no separate “Rejected” status. Reports whose photo was used before are marked ⚠️.\n\nPhotos and locations are for repair work only. Faces are blurred automatically; use “Blur an area” for number plates.'**
  String get offPage4Body;

  /// No description provided for @offConsent.
  ///
  /// In en, this message translates to:
  /// **'I understand'**
  String get offConsent;

  /// No description provided for @rideLocServiceOff.
  ///
  /// In en, this message translates to:
  /// **'Location Services are off. Turn them on in Settings › Privacy & Security › Location Services.'**
  String get rideLocServiceOff;

  /// No description provided for @rideLocDenied.
  ///
  /// In en, this message translates to:
  /// **'NogorSheba needs your location for Ride mode. Tap “Allow location”.'**
  String get rideLocDenied;

  /// No description provided for @rideLocDeniedForever.
  ///
  /// In en, this message translates to:
  /// **'Location is not allowed for NogorSheba. Open Settings › NogorSheba › Location and choose “While Using the App”.'**
  String get rideLocDeniedForever;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get openSettings;

  /// No description provided for @allowLocation.
  ///
  /// In en, this message translates to:
  /// **'Allow location'**
  String get allowLocation;

  /// No description provided for @rideCheckingLocation.
  ///
  /// In en, this message translates to:
  /// **'Checking location permission…'**
  String get rideCheckingLocation;

  /// No description provided for @rideNoFixYet.
  ///
  /// In en, this message translates to:
  /// **'No GPS fix yet — go outdoors or near a window. Ride mode keeps trying.'**
  String get rideNoFixYet;

  /// No description provided for @rideGpsWeak.
  ///
  /// In en, this message translates to:
  /// **'GPS is weak (±{m} m) — warnings may come late.'**
  String rideGpsWeak(String m);

  /// No description provided for @rideActive.
  ///
  /// In en, this message translates to:
  /// **'Ride mode is on'**
  String get rideActive;

  /// No description provided for @rideNoCached.
  ///
  /// In en, this message translates to:
  /// **'No accepted hazards in the cache yet — Ride mode will still warn when new ones sync.'**
  String get rideNoCached;

  /// No description provided for @rideNearbyCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{0 hazards nearby} =1{1 hazard nearby} other{{n} hazards nearby}}'**
  String rideNearbyCount(int count, String n);

  /// No description provided for @rideOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t start Ride mode: {error}'**
  String rideOpenFailed(String error);

  /// No description provided for @toneUrgent.
  ///
  /// In en, this message translates to:
  /// **'Urgent'**
  String get toneUrgent;

  /// No description provided for @statusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get statusRejected;

  /// No description provided for @statusReopened.
  ///
  /// In en, this message translates to:
  /// **'Reopened'**
  String get statusReopened;

  /// No description provided for @severityBadge.
  ///
  /// In en, this message translates to:
  /// **'{level} · {n}/5'**
  String severityBadge(String level, String n);

  /// No description provided for @severityA11y.
  ///
  /// In en, this message translates to:
  /// **'Severity: {level}, {n} out of 5'**
  String severityA11y(String level, String n);

  /// No description provided for @statusA11y.
  ///
  /// In en, this message translates to:
  /// **'Status: {status}'**
  String statusA11y(String status);

  /// No description provided for @stepDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get stepDone;

  /// No description provided for @stepCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current step'**
  String get stepCurrent;

  /// No description provided for @stepUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get stepUpcoming;

  /// No description provided for @loadingLabel.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get loadingLabel;

  /// No description provided for @errorTitle.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get errorTitle;

  /// No description provided for @errorBodyNetwork.
  ///
  /// In en, this message translates to:
  /// **'Check your internet connection and try again.'**
  String get errorBodyNetwork;

  /// No description provided for @emptyComplaintsTitle.
  ///
  /// In en, this message translates to:
  /// **'No complaints yet'**
  String get emptyComplaintsTitle;

  /// No description provided for @emptyComplaintsBody.
  ///
  /// In en, this message translates to:
  /// **'Tap + Report to send your first one. It takes about a minute.'**
  String get emptyComplaintsBody;

  /// No description provided for @dsTitle.
  ///
  /// In en, this message translates to:
  /// **'Design system'**
  String get dsTitle;

  /// No description provided for @dsTypography.
  ///
  /// In en, this message translates to:
  /// **'Text sizes'**
  String get dsTypography;

  /// No description provided for @dsColors.
  ///
  /// In en, this message translates to:
  /// **'Status colours'**
  String get dsColors;

  /// No description provided for @dsButtons.
  ///
  /// In en, this message translates to:
  /// **'Buttons'**
  String get dsButtons;

  /// No description provided for @dsStatus.
  ///
  /// In en, this message translates to:
  /// **'Status and severity'**
  String get dsStatus;

  /// No description provided for @dsCards.
  ///
  /// In en, this message translates to:
  /// **'Report card'**
  String get dsCards;

  /// No description provided for @dsTimeline.
  ///
  /// In en, this message translates to:
  /// **'Step timeline'**
  String get dsTimeline;

  /// No description provided for @dsStates.
  ///
  /// In en, this message translates to:
  /// **'Empty, error and loading'**
  String get dsStates;

  /// No description provided for @dsSampleTitle.
  ///
  /// In en, this message translates to:
  /// **'Open manhole on the road'**
  String get dsSampleTitle;

  /// No description provided for @dsSampleBody.
  ///
  /// In en, this message translates to:
  /// **'Report road hazards in a few seconds. The city corporation sees your report and fixes it.'**
  String get dsSampleBody;

  /// No description provided for @dsSampleCaption.
  ///
  /// In en, this message translates to:
  /// **'Mirpur 10, Dhaka · 2 hours ago'**
  String get dsSampleCaption;

  /// No description provided for @dsSampleAddress.
  ///
  /// In en, this message translates to:
  /// **'Mirpur 10 roundabout, Dhaka'**
  String get dsSampleAddress;

  /// No description provided for @backendNoInternet.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Check your Wi-Fi or mobile data, then tap “Try again”.'**
  String get backendNoInternet;

  /// No description provided for @backendNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'This version of the app isn\'t set up to connect to the NogorSheba server on this device ({platform}). Your internet is not the problem — please use the phone app, or tell the app\'s developer.'**
  String backendNotConfigured(String platform);

  /// No description provided for @backendServer.
  ///
  /// In en, this message translates to:
  /// **'The NogorSheba server isn\'t responding. Your internet is working — please try again in a moment.'**
  String get backendServer;

  /// No description provided for @backendConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting to the server…'**
  String get backendConnecting;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @technicalDetails.
  ///
  /// In en, this message translates to:
  /// **'Technical details'**
  String get technicalDetails;

  /// No description provided for @phoneOnlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Available in the phone app'**
  String get phoneOnlyTitle;

  /// No description provided for @phoneOnlyDashcam.
  ///
  /// In en, this message translates to:
  /// **'The dashcam uses your phone\'s camera and on-device AI to spot hazards while you travel. Open NogorSheba on your phone to use it.'**
  String get phoneOnlyDashcam;

  /// No description provided for @phoneOnlyReport.
  ///
  /// In en, this message translates to:
  /// **'A report needs a photo taken on the spot with your phone\'s camera and GPS. Open NogorSheba on your phone to report a hazard.'**
  String get phoneOnlyReport;

  /// No description provided for @phoneOnlyRide.
  ///
  /// In en, this message translates to:
  /// **'Ride mode works on your phone while you travel.'**
  String get phoneOnlyRide;

  /// No description provided for @phoneOnlyWhatWorks.
  ///
  /// In en, this message translates to:
  /// **'On this computer you can sign in, see the map, follow your complaints and use the officer dashboard.'**
  String get phoneOnlyWhatWorks;

  /// No description provided for @phoneOnlyProof.
  ///
  /// In en, this message translates to:
  /// **'Marking a complaint repaired needs a proof photo taken on site with the phone app. Everything else works here.'**
  String get phoneOnlyProof;

  /// No description provided for @gisTitle.
  ///
  /// In en, this message translates to:
  /// **'Hazard Intelligence'**
  String get gisTitle;

  /// No description provided for @gisZones.
  ///
  /// In en, this message translates to:
  /// **'Risk zones'**
  String get gisZones;

  /// No description provided for @gisHeat.
  ///
  /// In en, this message translates to:
  /// **'Density heatmap'**
  String get gisHeat;

  /// No description provided for @gisPoints.
  ///
  /// In en, this message translates to:
  /// **'Individual hazards'**
  String get gisPoints;

  /// No description provided for @gisLegend.
  ///
  /// In en, this message translates to:
  /// **'Map guide'**
  String get gisLegend;

  /// No description provided for @gisList.
  ///
  /// In en, this message translates to:
  /// **'Browse hazards'**
  String get gisList;

  /// No description provided for @gisTop.
  ///
  /// In en, this message translates to:
  /// **'High-risk zones'**
  String get gisTop;

  /// No description provided for @gisCount.
  ///
  /// In en, this message translates to:
  /// **'{n} hazards'**
  String gisCount(String n);

  /// No description provided for @gisZoneCount.
  ///
  /// In en, this message translates to:
  /// **'{n} zones'**
  String gisZoneCount(String n);

  /// No description provided for @gisSingleCount.
  ///
  /// In en, this message translates to:
  /// **'{n} unclustered'**
  String gisSingleCount(String n);

  /// No description provided for @gisHighCount.
  ///
  /// In en, this message translates to:
  /// **'{n} high or critical'**
  String gisHighCount(String n);

  /// No description provided for @gisZone.
  ///
  /// In en, this message translates to:
  /// **'Zone {n}'**
  String gisZone(String n);

  /// No description provided for @gisFocus.
  ///
  /// In en, this message translates to:
  /// **'Show on map'**
  String get gisFocus;

  /// No description provided for @gisFit.
  ///
  /// In en, this message translates to:
  /// **'Fit visible hazards'**
  String get gisFit;

  /// No description provided for @gisCenter.
  ///
  /// In en, this message translates to:
  /// **'Recenter map'**
  String get gisCenter;

  /// No description provided for @gisPlus.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get gisPlus;

  /// No description provided for @gisMinus.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get gisMinus;

  /// No description provided for @gisLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get gisLow;

  /// No description provided for @gisModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get gisModerate;

  /// No description provided for @gisHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get gisHigh;

  /// No description provided for @gisCritical.
  ///
  /// In en, this message translates to:
  /// **'Critical'**
  String get gisCritical;

  /// No description provided for @gisUnknown.
  ///
  /// In en, this message translates to:
  /// **'Insufficient information'**
  String get gisUnknown;

  /// No description provided for @gisUnrated.
  ///
  /// In en, this message translates to:
  /// **'Unrated'**
  String get gisUnrated;

  /// No description provided for @gisRisk.
  ///
  /// In en, this message translates to:
  /// **'Risk level'**
  String get gisRisk;

  /// No description provided for @gisScore.
  ///
  /// In en, this message translates to:
  /// **'{n}/100'**
  String gisScore(String n);

  /// No description provided for @gisPeakAlert.
  ///
  /// In en, this message translates to:
  /// **'Includes a severity 5 hazard'**
  String get gisPeakAlert;

  /// No description provided for @gisScale.
  ///
  /// In en, this message translates to:
  /// **'Approximate zones only. Scores are estimates and cannot guarantee safety.'**
  String get gisScale;

  /// No description provided for @gisEligibility.
  ///
  /// In en, this message translates to:
  /// **'Accepted, unresolved reports only. Pending, repaired, demo and dashcam-only entries are excluded.'**
  String get gisEligibility;

  /// No description provided for @gisShapes.
  ///
  /// In en, this message translates to:
  /// **'Numbers show zone size in reports. Pins mark individual hazards. A red alert flags severity 5. Use the list to reach overlapping locations.'**
  String get gisShapes;

  /// No description provided for @gisOffline.
  ///
  /// In en, this message translates to:
  /// **'Local data · Map tiles may be unavailable'**
  String get gisOffline;

  /// No description provided for @gisTiles.
  ///
  /// In en, this message translates to:
  /// **'If the base map is unavailable, browse the local list.'**
  String get gisTiles;

  /// No description provided for @gisAttribution.
  ///
  /// In en, this message translates to:
  /// **'© OpenStreetMap contributors'**
  String get gisAttribution;

  /// No description provided for @gisEmpty.
  ///
  /// In en, this message translates to:
  /// **'No eligible hazards on this device'**
  String get gisEmpty;

  /// No description provided for @gisFiltered.
  ///
  /// In en, this message translates to:
  /// **'No hazards match these filters'**
  String get gisFiltered;

  /// No description provided for @gisNoHigh.
  ///
  /// In en, this message translates to:
  /// **'No visible high or critical zones'**
  String get gisNoHigh;

  /// No description provided for @gisExcluded.
  ///
  /// In en, this message translates to:
  /// **'Skipped {n} invalid or duplicate records'**
  String gisExcluded(String n);

  /// No description provided for @gisAccess.
  ///
  /// In en, this message translates to:
  /// **'Session or permission changed. Reopen the map from your account.'**
  String get gisAccess;

  /// No description provided for @gisStale.
  ///
  /// In en, this message translates to:
  /// **'Data changed. Reopen the list for current results.'**
  String get gisStale;

  /// No description provided for @gisFailure.
  ///
  /// In en, this message translates to:
  /// **'Local analysis could not finish.'**
  String get gisFailure;

  /// No description provided for @gisRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get gisRetry;

  /// No description provided for @gisLoading.
  ///
  /// In en, this message translates to:
  /// **'Analyzing local reports'**
  String get gisLoading;

  /// No description provided for @gisCore.
  ///
  /// In en, this message translates to:
  /// **'Core points'**
  String get gisCore;

  /// No description provided for @gisBorder.
  ///
  /// In en, this message translates to:
  /// **'Border points'**
  String get gisBorder;

  /// No description provided for @gisEvidence.
  ///
  /// In en, this message translates to:
  /// **'Additional confirmations'**
  String get gisEvidence;

  /// No description provided for @gisBase.
  ///
  /// In en, this message translates to:
  /// **'Total confirmations including submissions'**
  String get gisBase;

  /// No description provided for @gisWitness.
  ///
  /// In en, this message translates to:
  /// **'Witness entries'**
  String get gisWitness;

  /// No description provided for @gisEvidenceNote.
  ///
  /// In en, this message translates to:
  /// **'Counts can overlap across reports. They do not measure unique people.'**
  String get gisEvidenceNote;

  /// No description provided for @gisAverage.
  ///
  /// In en, this message translates to:
  /// **'Mean rated severity'**
  String get gisAverage;

  /// No description provided for @gisMaximum.
  ///
  /// In en, this message translates to:
  /// **'Maximum severity'**
  String get gisMaximum;

  /// No description provided for @gisDensity.
  ///
  /// In en, this message translates to:
  /// **'Local density'**
  String get gisDensity;

  /// No description provided for @gisLatest.
  ///
  /// In en, this message translates to:
  /// **'Last observed'**
  String get gisLatest;

  /// No description provided for @gisFuture.
  ///
  /// In en, this message translates to:
  /// **'Future observation time capped at analysis time'**
  String get gisFuture;

  /// No description provided for @gisRadius.
  ///
  /// In en, this message translates to:
  /// **'Approximate radius'**
  String get gisRadius;

  /// No description provided for @gisMeters.
  ///
  /// In en, this message translates to:
  /// **'{n} m'**
  String gisMeters(String n);

  /// No description provided for @gisLocation.
  ///
  /// In en, this message translates to:
  /// **'Coordinates'**
  String get gisLocation;

  /// No description provided for @gisMembers.
  ///
  /// In en, this message translates to:
  /// **'Hazards in this zone'**
  String get gisMembers;

  /// No description provided for @gisExplain.
  ///
  /// In en, this message translates to:
  /// **'How the score was calculated'**
  String get gisExplain;

  /// No description provided for @gisDriver.
  ///
  /// In en, this message translates to:
  /// **'Largest contribution from {factor}'**
  String gisDriver(String factor);

  /// No description provided for @gisFactor.
  ///
  /// In en, this message translates to:
  /// **'{name} · {value}% → {points} points'**
  String gisFactor(String name, String value, String points);

  /// No description provided for @gisPartial.
  ///
  /// In en, this message translates to:
  /// **'Only rated hazards contribute to severity. Some ratings are missing.'**
  String get gisPartial;

  /// No description provided for @gisSingleNote.
  ///
  /// In en, this message translates to:
  /// **'Individual scores use the reported severity and additional confirmations. Density contributes zero.'**
  String get gisSingleNote;

  /// No description provided for @gisFilters.
  ///
  /// In en, this message translates to:
  /// **'Filters & clustering'**
  String get gisFilters;

  /// No description provided for @gisAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get gisAll;

  /// No description provided for @gisReset.
  ///
  /// In en, this message translates to:
  /// **'Reset filters'**
  String get gisReset;

  /// No description provided for @gisDefaults.
  ///
  /// In en, this message translates to:
  /// **'Restore clustering defaults'**
  String get gisDefaults;

  /// No description provided for @gisSingles.
  ///
  /// In en, this message translates to:
  /// **'Show unclustered hazards'**
  String get gisSingles;

  /// No description provided for @gisEpsilon.
  ///
  /// In en, this message translates to:
  /// **'Search radius (ε)'**
  String get gisEpsilon;

  /// No description provided for @gisMinPts.
  ///
  /// In en, this message translates to:
  /// **'Minimum points'**
  String get gisMinPts;

  /// No description provided for @gisDistanceHint.
  ///
  /// In en, this message translates to:
  /// **'A larger radius connects hazards farther apart.'**
  String get gisDistanceHint;

  /// No description provided for @gisPointsHint.
  ///
  /// In en, this message translates to:
  /// **'A higher minimum requires more nearby reports, counting the point itself.'**
  String get gisPointsHint;

  /// No description provided for @gisFilterHint.
  ///
  /// In en, this message translates to:
  /// **'Type and severity apply first. Risk filters keep whole zones and individual unclustered hazards in every view.'**
  String get gisFilterHint;

  /// No description provided for @gisSparse.
  ///
  /// In en, this message translates to:
  /// **'Sparse'**
  String get gisSparse;

  /// No description provided for @gisDense.
  ///
  /// In en, this message translates to:
  /// **'Dense'**
  String get gisDense;

  /// No description provided for @gisOpacity.
  ///
  /// In en, this message translates to:
  /// **'Heatmap opacity'**
  String get gisOpacity;

  /// No description provided for @gisHeatHint.
  ///
  /// In en, this message translates to:
  /// **'Greater intensity means more nearby reports at this zoom. It does not measure risk.'**
  String get gisHeatHint;

  /// No description provided for @gisHidden.
  ///
  /// In en, this message translates to:
  /// **'Unclustered hidden'**
  String get gisHidden;

  /// No description provided for @gisDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get gisDone;

  /// No description provided for @prTitle.
  ///
  /// In en, this message translates to:
  /// **'Personal profile'**
  String get prTitle;

  /// No description provided for @prLocal.
  ///
  /// In en, this message translates to:
  /// **'Your name, phone, address and photo are saved on this device only. They do not sync to other devices.'**
  String get prLocal;

  /// No description provided for @prEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get prEdit;

  /// No description provided for @prSave.
  ///
  /// In en, this message translates to:
  /// **'Save on this device'**
  String get prSave;

  /// No description provided for @prSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile saved on this device.'**
  String get prSaved;

  /// No description provided for @prUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This account is unavailable. Return to the sign-in screen and try again.'**
  String get prUnavailable;

  /// No description provided for @prMissing.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get prMissing;

  /// No description provided for @prEmpty.
  ///
  /// In en, this message translates to:
  /// **'Not added'**
  String get prEmpty;

  /// No description provided for @prLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load this device’s profile. Please retry.'**
  String get prLoadError;

  /// No description provided for @prWriteError.
  ///
  /// In en, this message translates to:
  /// **'Could not save your changes. Check the device storage and retry.'**
  String get prWriteError;

  /// No description provided for @prCleanup.
  ///
  /// In en, this message translates to:
  /// **'Some old photo files could not be removed. Reopen the profile to retry.'**
  String get prCleanup;

  /// No description provided for @prDeleteWarning.
  ///
  /// In en, this message translates to:
  /// **'Account deleted. Some local profile data may remain. Check this device’s app storage.'**
  String get prDeleteWarning;

  /// No description provided for @prIdentity.
  ///
  /// In en, this message translates to:
  /// **'Account details'**
  String get prIdentity;

  /// No description provided for @prRole.
  ///
  /// In en, this message translates to:
  /// **'Account role'**
  String get prRole;

  /// No description provided for @prJoined.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get prJoined;

  /// No description provided for @prContact.
  ///
  /// In en, this message translates to:
  /// **'Local contact details'**
  String get prContact;

  /// No description provided for @prPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get prPhone;

  /// No description provided for @prAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get prAddress;

  /// No description provided for @prNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter your full name.'**
  String get prNameError;

  /// No description provided for @prPhoneError.
  ///
  /// In en, this message translates to:
  /// **'Use 7 to 15 digits, with an optional leading +.'**
  String get prPhoneError;

  /// No description provided for @prAvatar.
  ///
  /// In en, this message translates to:
  /// **'Profile picture'**
  String get prAvatar;

  /// No description provided for @prCamera.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get prCamera;

  /// No description provided for @prGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get prGallery;

  /// No description provided for @prRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get prRemove;

  /// No description provided for @prPhotoError.
  ///
  /// In en, this message translates to:
  /// **'This photo cannot be opened. Choose a smaller JPEG or PNG.'**
  String get prPhotoError;

  /// No description provided for @prPhotoMissing.
  ///
  /// In en, this message translates to:
  /// **'Saved photo unavailable. Choose a new photo or remove it.'**
  String get prPhotoMissing;

  /// No description provided for @prPermission.
  ///
  /// In en, this message translates to:
  /// **'Permission denied. Check camera or photo access in device settings.'**
  String get prPermission;

  /// No description provided for @prSecurity.
  ///
  /// In en, this message translates to:
  /// **'Account security'**
  String get prSecurity;

  /// No description provided for @prForgot.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get prForgot;

  /// No description provided for @prResetHelp.
  ///
  /// In en, this message translates to:
  /// **'Enter your registered email to request a password reset link.'**
  String get prResetHelp;

  /// No description provided for @prReset.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get prReset;

  /// No description provided for @prResetDone.
  ///
  /// In en, this message translates to:
  /// **'If this address is eligible, check your inbox and spam folder for a reset link.'**
  String get prResetDone;

  /// No description provided for @prReturn.
  ///
  /// In en, this message translates to:
  /// **'Back to login'**
  String get prReturn;

  /// No description provided for @prChange.
  ///
  /// In en, this message translates to:
  /// **'Change password'**
  String get prChange;

  /// No description provided for @prCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current password'**
  String get prCurrent;

  /// No description provided for @prNew.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get prNew;

  /// No description provided for @prConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get prConfirm;

  /// No description provided for @prRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your current password.'**
  String get prRequired;

  /// No description provided for @prMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get prMismatch;

  /// No description provided for @prChanged.
  ///
  /// In en, this message translates to:
  /// **'Password changed.'**
  String get prChanged;

  /// No description provided for @prWeak.
  ///
  /// In en, this message translates to:
  /// **'Weak password'**
  String get prWeak;

  /// No description provided for @prModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate password'**
  String get prModerate;

  /// No description provided for @prStrong.
  ///
  /// In en, this message translates to:
  /// **'Strong password'**
  String get prStrong;

  /// No description provided for @prAdvice.
  ///
  /// In en, this message translates to:
  /// **'Try 12 or more characters with letters, numbers and symbols. This estimate is guidance. Firebase applies the account policy.'**
  String get prAdvice;

  /// No description provided for @prOffline.
  ///
  /// In en, this message translates to:
  /// **'Could not connect. Check your internet and try again.'**
  String get prOffline;

  /// No description provided for @prWrong.
  ///
  /// In en, this message translates to:
  /// **'Could not confirm your current password. Please retry.'**
  String get prWrong;

  /// No description provided for @prExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired. Please log in again.'**
  String get prExpired;

  /// No description provided for @prPolicy.
  ///
  /// In en, this message translates to:
  /// **'The account policy rejected this request. Check the password requirements or contact support.'**
  String get prPolicy;

  /// No description provided for @prFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not complete this request. Please try again later.'**
  String get prFailed;

  /// No description provided for @prVerified.
  ///
  /// In en, this message translates to:
  /// **'Email verified'**
  String get prVerified;

  /// No description provided for @prOptional.
  ///
  /// In en, this message translates to:
  /// **'Email unverified. Verification is optional and does not affect access.'**
  String get prOptional;

  /// No description provided for @prVerify.
  ///
  /// In en, this message translates to:
  /// **'Send verification email'**
  String get prVerify;

  /// No description provided for @prResend.
  ///
  /// In en, this message translates to:
  /// **'Resend verification email'**
  String get prResend;

  /// No description provided for @prSeconds.
  ///
  /// In en, this message translates to:
  /// **'Resend in {seconds} seconds'**
  String prSeconds(String seconds);

  /// No description provided for @prRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh verification status'**
  String get prRefresh;

  /// No description provided for @prSent.
  ///
  /// In en, this message translates to:
  /// **'Check your inbox or spam folder. Open the verification link, then refresh here.'**
  String get prSent;

  /// No description provided for @prActivity.
  ///
  /// In en, this message translates to:
  /// **'My activity'**
  String get prActivity;

  /// No description provided for @prScope.
  ///
  /// In en, this message translates to:
  /// **'Based on reports available on this device. Counts may change after sync.'**
  String get prScope;

  /// No description provided for @prNone.
  ///
  /// In en, this message translates to:
  /// **'No activity found on this device yet.'**
  String get prNone;

  /// No description provided for @prAuthored.
  ///
  /// In en, this message translates to:
  /// **'My unique reports'**
  String get prAuthored;

  /// No description provided for @prSupported.
  ///
  /// In en, this message translates to:
  /// **'Other reports I supported'**
  String get prSupported;

  /// No description provided for @prWitnessed.
  ///
  /// In en, this message translates to:
  /// **'Reports I witnessed'**
  String get prWitnessed;

  /// No description provided for @prPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting to sync'**
  String get prPending;

  /// No description provided for @prFailedSync.
  ///
  /// In en, this message translates to:
  /// **'Sync failed'**
  String get prFailedSync;

  /// No description provided for @prAccepted.
  ///
  /// In en, this message translates to:
  /// **'Acceptance recorded'**
  String get prAccepted;

  /// No description provided for @prAI.
  ///
  /// In en, this message translates to:
  /// **'AI assessment recorded'**
  String get prAI;

  /// No description provided for @prConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Repairs I confirmed'**
  String get prConfirmed;

  /// No description provided for @prContribution.
  ///
  /// In en, this message translates to:
  /// **'Other contributions'**
  String get prContribution;

  /// No description provided for @anTitle.
  ///
  /// In en, this message translates to:
  /// **'Analytics & Reports'**
  String get anTitle;

  /// No description provided for @anOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get anOverview;

  /// No description provided for @anMine.
  ///
  /// In en, this message translates to:
  /// **'My submitted reports'**
  String get anMine;

  /// No description provided for @anAssigned.
  ///
  /// In en, this message translates to:
  /// **'Assigned authority only'**
  String get anAssigned;

  /// No description provided for @anScope.
  ///
  /// In en, this message translates to:
  /// **'Data scope'**
  String get anScope;

  /// No description provided for @anNoSession.
  ///
  /// In en, this message translates to:
  /// **'Analytics unavailable for this session. Return and sign in again.'**
  String get anNoSession;

  /// No description provided for @anLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not analyze local records. Please retry.'**
  String get anLoadError;

  /// No description provided for @anLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading local analytics'**
  String get anLoading;

  /// No description provided for @anCoverage.
  ///
  /// In en, this message translates to:
  /// **'This device only. History may be incomplete. All dates use Bangladesh time (UTC+6).'**
  String get anCoverage;

  /// No description provided for @anLast.
  ///
  /// In en, this message translates to:
  /// **'Last successful device sync'**
  String get anLast;

  /// No description provided for @anOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline · cached data'**
  String get anOffline;

  /// No description provided for @anCached.
  ///
  /// In en, this message translates to:
  /// **'Local snapshot'**
  String get anCached;

  /// No description provided for @anGenerated.
  ///
  /// In en, this message translates to:
  /// **'Generated'**
  String get anGenerated;

  /// No description provided for @anResults.
  ///
  /// In en, this message translates to:
  /// **'Matching reports'**
  String get anResults;

  /// No description provided for @anEmpty.
  ///
  /// In en, this message translates to:
  /// **'No available reports match this selection.'**
  String get anEmpty;

  /// No description provided for @anUndated.
  ///
  /// In en, this message translates to:
  /// **'Missing valid submission dates'**
  String get anUndated;

  /// No description provided for @anUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get anUnknown;

  /// No description provided for @anOfficial.
  ///
  /// In en, this message translates to:
  /// **'Synchronized reports'**
  String get anOfficial;

  /// No description provided for @anLocal.
  ///
  /// In en, this message translates to:
  /// **'My unsynced submissions'**
  String get anLocal;

  /// No description provided for @anFailed.
  ///
  /// In en, this message translates to:
  /// **'Upload failed'**
  String get anFailed;

  /// No description provided for @anLocalNote.
  ///
  /// In en, this message translates to:
  /// **'Charts include matching submissions. Performance and repair events use synchronized records only.'**
  String get anLocalNote;

  /// No description provided for @anSearch.
  ///
  /// In en, this message translates to:
  /// **'Search & filters'**
  String get anSearch;

  /// No description provided for @anQuery.
  ///
  /// In en, this message translates to:
  /// **'Search reports'**
  String get anQuery;

  /// No description provided for @anHint.
  ///
  /// In en, this message translates to:
  /// **'Use a report ID, type, status, severity or authority area.'**
  String get anHint;

  /// No description provided for @anClear.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get anClear;

  /// No description provided for @anQueryActive.
  ///
  /// In en, this message translates to:
  /// **'Search applied'**
  String get anQueryActive;

  /// No description provided for @anAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get anAll;

  /// No description provided for @anFilters.
  ///
  /// In en, this message translates to:
  /// **'Applied filters'**
  String get anFilters;

  /// No description provided for @anPeriod.
  ///
  /// In en, this message translates to:
  /// **'Submission dates'**
  String get anPeriod;

  /// No description provided for @anAllDates.
  ///
  /// In en, this message translates to:
  /// **'All available dates'**
  String get anAllDates;

  /// No description provided for @anChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose date range'**
  String get anChoose;

  /// No description provided for @anClearDates.
  ///
  /// In en, this message translates to:
  /// **'Clear date range'**
  String get anClearDates;

  /// No description provided for @anType.
  ///
  /// In en, this message translates to:
  /// **'Hazard type'**
  String get anType;

  /// No description provided for @anStatus.
  ///
  /// In en, this message translates to:
  /// **'Complaint status'**
  String get anStatus;

  /// No description provided for @anAuthority.
  ///
  /// In en, this message translates to:
  /// **'Authority'**
  String get anAuthority;

  /// No description provided for @anApply.
  ///
  /// In en, this message translates to:
  /// **'Apply filters'**
  String get anApply;

  /// No description provided for @anDueOnly.
  ///
  /// In en, this message translates to:
  /// **'Overdue only'**
  String get anDueOnly;

  /// No description provided for @anHistory.
  ///
  /// In en, this message translates to:
  /// **'Historical trends'**
  String get anHistory;

  /// No description provided for @anSeries.
  ///
  /// In en, this message translates to:
  /// **'Submissions, repairs and reopenings use their own dates. Filters select by submission date. Weeks start Monday. Only recorded periods are shown.'**
  String get anSeries;

  /// No description provided for @anDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get anDay;

  /// No description provided for @anWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get anWeek;

  /// No description provided for @anMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get anMonth;

  /// No description provided for @anFiled.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get anFiled;

  /// No description provided for @anRepairEvents.
  ///
  /// In en, this message translates to:
  /// **'Repair events'**
  String get anRepairEvents;

  /// No description provided for @anReopenEvents.
  ///
  /// In en, this message translates to:
  /// **'Reopen events'**
  String get anReopenEvents;

  /// No description provided for @anDistribution.
  ///
  /// In en, this message translates to:
  /// **'Distribution'**
  String get anDistribution;

  /// No description provided for @anPerf.
  ///
  /// In en, this message translates to:
  /// **'Complaint performance'**
  String get anPerf;

  /// No description provided for @anSample.
  ///
  /// In en, this message translates to:
  /// **'Valid samples'**
  String get anSample;

  /// No description provided for @anHours.
  ///
  /// In en, this message translates to:
  /// **'hours'**
  String get anHours;

  /// No description provided for @anAverage.
  ///
  /// In en, this message translates to:
  /// **'Mean submission to resolution'**
  String get anAverage;

  /// No description provided for @anWork.
  ///
  /// In en, this message translates to:
  /// **'Mean acceptance to repair'**
  String get anWork;

  /// No description provided for @anPendingAge.
  ///
  /// In en, this message translates to:
  /// **'Pending age'**
  String get anPendingAge;

  /// No description provided for @anMeanAge.
  ///
  /// In en, this message translates to:
  /// **'Mean pending age'**
  String get anMeanAge;

  /// No description provided for @anOldest.
  ///
  /// In en, this message translates to:
  /// **'Longest pending age'**
  String get anOldest;

  /// No description provided for @anAges.
  ///
  /// In en, this message translates to:
  /// **'Pending by age'**
  String get anAges;

  /// No description provided for @anBuckets.
  ///
  /// In en, this message translates to:
  /// **'Under 1 day · 1–6 days · 7–29 days · 30+ days'**
  String get anBuckets;

  /// No description provided for @anDeadline.
  ///
  /// In en, this message translates to:
  /// **'Estimated completion'**
  String get anDeadline;

  /// No description provided for @anOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get anOverdue;

  /// No description provided for @anDeadlines.
  ///
  /// In en, this message translates to:
  /// **'Unresolved with valid deadlines'**
  String get anDeadlines;

  /// No description provided for @anRepairRate.
  ///
  /// In en, this message translates to:
  /// **'Currently repaired / synchronized'**
  String get anRepairRate;

  /// No description provided for @anReopened.
  ///
  /// In en, this message translates to:
  /// **'Unique reopened complaints'**
  String get anReopened;

  /// No description provided for @anReopenRate.
  ///
  /// In en, this message translates to:
  /// **'Reopened / ever repaired'**
  String get anReopenRate;

  /// No description provided for @anDefinition.
  ///
  /// In en, this message translates to:
  /// **'Eligible complaints are repaired now or have repair or reopen evidence. The rate counts each complaint once, including repeat reopenings.'**
  String get anDefinition;

  /// No description provided for @anMissingRepairs.
  ///
  /// In en, this message translates to:
  /// **'Repaired without a valid resolution date'**
  String get anMissingRepairs;

  /// No description provided for @anMissingReopens.
  ///
  /// In en, this message translates to:
  /// **'Reopen events without dates'**
  String get anMissingReopens;

  /// No description provided for @anCompare.
  ///
  /// In en, this message translates to:
  /// **'Authority comparison'**
  String get anCompare;

  /// No description provided for @anOnlyOne.
  ///
  /// In en, this message translates to:
  /// **'Only one authority is available. Cross-authority comparison is unavailable.'**
  String get anOnlyOne;

  /// No description provided for @anNoOfficial.
  ///
  /// In en, this message translates to:
  /// **'No synchronized records in this selection.'**
  String get anNoOfficial;

  /// No description provided for @anCompareNote.
  ///
  /// In en, this message translates to:
  /// **'Available synchronized samples only. Coverage varies. No ranking.'**
  String get anCompareNote;

  /// No description provided for @anMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly repairs'**
  String get anMonthly;

  /// No description provided for @anMonthNote.
  ///
  /// In en, this message translates to:
  /// **'Distinct reports repaired that month / synchronized reports submitted by month end. The mean uses each report’s last dated repair that month. Later reopenings retain historical repairs.'**
  String get anMonthNote;

  /// No description provided for @anUnique.
  ///
  /// In en, this message translates to:
  /// **'Distinct repaired reports'**
  String get anUnique;

  /// No description provided for @anRate.
  ///
  /// In en, this message translates to:
  /// **'Monthly repair rate'**
  String get anRate;

  /// No description provided for @anExport.
  ///
  /// In en, this message translates to:
  /// **'Export reports'**
  String get anExport;

  /// No description provided for @anPdf.
  ///
  /// In en, this message translates to:
  /// **'Share PDF'**
  String get anPdf;

  /// No description provided for @anCsv.
  ///
  /// In en, this message translates to:
  /// **'Share CSV'**
  String get anCsv;

  /// No description provided for @anExportNote.
  ///
  /// In en, this message translates to:
  /// **'PDF summarizes the selection. CSV lists matching records. Only share with authorized recipients.'**
  String get anExportNote;

  /// No description provided for @anExportError.
  ///
  /// In en, this message translates to:
  /// **'Could not prepare or share the file. Check the selection and try again.'**
  String get anExportError;

  /// No description provided for @anExporting.
  ///
  /// In en, this message translates to:
  /// **'Preparing report'**
  String get anExporting;

  /// No description provided for @anId.
  ///
  /// In en, this message translates to:
  /// **'Report ID'**
  String get anId;

  /// No description provided for @anSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Submitted on'**
  String get anSubmitted;

  /// No description provided for @anResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved on'**
  String get anResolved;

  /// No description provided for @anSource.
  ///
  /// In en, this message translates to:
  /// **'Sync state'**
  String get anSource;

  /// No description provided for @anMore.
  ///
  /// In en, this message translates to:
  /// **'Show more'**
  String get anMore;

  /// No description provided for @anRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh local calculations'**
  String get anRefresh;

  /// No description provided for @anMonthStart.
  ///
  /// In en, this message translates to:
  /// **'Period starting'**
  String get anMonthStart;

  /// No description provided for @anNoDates.
  ///
  /// In en, this message translates to:
  /// **'No valid dated observations in this selection.'**
  String get anNoDates;

  /// No description provided for @srTitle.
  ///
  /// In en, this message translates to:
  /// **'Smart routes'**
  String get srTitle;

  /// No description provided for @srStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get srStart;

  /// No description provided for @srEnd.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get srEnd;

  /// No description provided for @srSession.
  ///
  /// In en, this message translates to:
  /// **'Sign in again to plan a route.'**
  String get srSession;

  /// No description provided for @srFind.
  ///
  /// In en, this message translates to:
  /// **'Find routes'**
  String get srFind;

  /// No description provided for @srLoading.
  ///
  /// In en, this message translates to:
  /// **'Getting driving routes…'**
  String get srLoading;

  /// No description provided for @srPick.
  ///
  /// In en, this message translates to:
  /// **'Select an endpoint, then tap the map.'**
  String get srPick;

  /// No description provided for @srLocation.
  ///
  /// In en, this message translates to:
  /// **'Map point'**
  String get srLocation;

  /// No description provided for @srPrivate.
  ///
  /// In en, this message translates to:
  /// **'OSRM receives both points and may log them. Use public locations only.'**
  String get srPrivate;

  /// No description provided for @srSearch.
  ///
  /// In en, this message translates to:
  /// **'Place search'**
  String get srSearch;

  /// No description provided for @srPublic.
  ///
  /// In en, this message translates to:
  /// **'Public landmark or city'**
  String get srPublic;

  /// No description provided for @srSubmit.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get srSubmit;

  /// No description provided for @srNotice.
  ///
  /// In en, this message translates to:
  /// **'Search sends the place name to public Nominatim. Never enter personal details or a private address.'**
  String get srNotice;

  /// No description provided for @srDisabled.
  ///
  /// In en, this message translates to:
  /// **'Public search is off. Choose points on the map.'**
  String get srDisabled;

  /// No description provided for @srSearchError.
  ///
  /// In en, this message translates to:
  /// **'Enter only a public name in English or Bangla, without numbers or contact details.'**
  String get srSearchError;

  /// No description provided for @srSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching places…'**
  String get srSearching;

  /// No description provided for @srEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matching public places.'**
  String get srEmpty;

  /// No description provided for @srBack.
  ///
  /// In en, this message translates to:
  /// **'Back to map'**
  String get srBack;

  /// No description provided for @srOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline. New routes and place searches require internet. Map tiles may be missing.'**
  String get srOffline;

  /// No description provided for @srOld.
  ///
  /// In en, this message translates to:
  /// **'Previously retrieved route. Hazard estimates use current local reports.'**
  String get srOld;

  /// No description provided for @srTimeout.
  ///
  /// In en, this message translates to:
  /// **'Request timed out. Try again later.'**
  String get srTimeout;

  /// No description provided for @srBusy.
  ///
  /// In en, this message translates to:
  /// **'Service rate limit. Wait before trying again.'**
  String get srBusy;

  /// No description provided for @srProvider.
  ///
  /// In en, this message translates to:
  /// **'Service unavailable. Check your connection.'**
  String get srProvider;

  /// No description provided for @srInvalid.
  ///
  /// In en, this message translates to:
  /// **'The provider returned unusable data.'**
  String get srInvalid;

  /// No description provided for @srNoRoute.
  ///
  /// In en, this message translates to:
  /// **'No driving route found. Try different points.'**
  String get srNoRoute;

  /// No description provided for @srUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Alternatives unavailable. Retry for a single route.'**
  String get srUnsupported;

  /// No description provided for @srAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Local risk analysis failed. Retry the calculation.'**
  String get srAnalysis;

  /// No description provided for @srSame.
  ///
  /// In en, this message translates to:
  /// **'Choose two different points.'**
  String get srSame;

  /// No description provided for @srCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare routes'**
  String get srCompare;

  /// No description provided for @srDetails.
  ///
  /// In en, this message translates to:
  /// **'Route details'**
  String get srDetails;

  /// No description provided for @srOnly.
  ///
  /// In en, this message translates to:
  /// **'One route returned. No alternative available.'**
  String get srOnly;

  /// No description provided for @srRoutes.
  ///
  /// In en, this message translates to:
  /// **'Available routes'**
  String get srRoutes;

  /// No description provided for @srRoute.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get srRoute;

  /// No description provided for @srFast.
  ///
  /// In en, this message translates to:
  /// **'Fastest'**
  String get srFast;

  /// No description provided for @srShort.
  ///
  /// In en, this message translates to:
  /// **'Shortest'**
  String get srShort;

  /// No description provided for @srLeast.
  ///
  /// In en, this message translates to:
  /// **'Lowest estimated risk'**
  String get srLeast;

  /// No description provided for @srBalance.
  ///
  /// In en, this message translates to:
  /// **'Balanced choice'**
  String get srBalance;

  /// No description provided for @srReason.
  ///
  /// In en, this message translates to:
  /// **'Balances known exposure (60%), extra time (25%) and extra distance (15%).'**
  String get srReason;

  /// No description provided for @srSimilar.
  ///
  /// In en, this message translates to:
  /// **'No meaningful difference in estimated risk.'**
  String get srSimilar;

  /// No description provided for @srTrade.
  ///
  /// In en, this message translates to:
  /// **'Large detour. Review the extra travel before choosing.'**
  String get srTrade;

  /// No description provided for @srNone.
  ///
  /// In en, this message translates to:
  /// **'Insufficient hazard data'**
  String get srNone;

  /// No description provided for @srLow.
  ///
  /// In en, this message translates to:
  /// **'Lower known risk'**
  String get srLow;

  /// No description provided for @srMedium.
  ///
  /// In en, this message translates to:
  /// **'Moderate known risk'**
  String get srMedium;

  /// No description provided for @srHigh.
  ///
  /// In en, this message translates to:
  /// **'Higher known risk'**
  String get srHigh;

  /// No description provided for @srCoverage.
  ///
  /// In en, this message translates to:
  /// **'Based on available synced map reports only. Coverage may be incomplete. No route is guaranteed safe.'**
  String get srCoverage;

  /// No description provided for @srScore.
  ///
  /// In en, this message translates to:
  /// **'Exposure score'**
  String get srScore;

  /// No description provided for @srCount.
  ///
  /// In en, this message translates to:
  /// **'Known hazards'**
  String get srCount;

  /// No description provided for @srSevere.
  ///
  /// In en, this message translates to:
  /// **'High severity'**
  String get srSevere;

  /// No description provided for @srNear.
  ///
  /// In en, this message translates to:
  /// **'Nearest to route'**
  String get srNear;

  /// No description provided for @srNoHits.
  ///
  /// In en, this message translates to:
  /// **'No known matches in this corridor.'**
  String get srNoHits;

  /// No description provided for @srWithin.
  ///
  /// In en, this message translates to:
  /// **'Distance from route'**
  String get srWithin;

  /// No description provided for @srCorridor.
  ///
  /// In en, this message translates to:
  /// **'Analysis corridor on either side. Nearby reports may be on parallel roads.'**
  String get srCorridor;

  /// No description provided for @srExtraKm.
  ///
  /// In en, this message translates to:
  /// **'Beyond shortest'**
  String get srExtraKm;

  /// No description provided for @srExtraTime.
  ///
  /// In en, this message translates to:
  /// **'Beyond fastest'**
  String get srExtraTime;

  /// No description provided for @srKm.
  ///
  /// In en, this message translates to:
  /// **'km'**
  String get srKm;

  /// No description provided for @srMin.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get srMin;

  /// No description provided for @srWarnings.
  ///
  /// In en, this message translates to:
  /// **'Planning warnings'**
  String get srWarnings;

  /// No description provided for @srDrive.
  ///
  /// In en, this message translates to:
  /// **'Plan while stopped. These are not live driving instructions.'**
  String get srDrive;

  /// No description provided for @srSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get srSelected;

  /// No description provided for @srUse.
  ///
  /// In en, this message translates to:
  /// **'Select route'**
  String get srUse;

  /// No description provided for @srLegend.
  ///
  /// In en, this message translates to:
  /// **'Bold line · selected route'**
  String get srLegend;

  /// No description provided for @srOthers.
  ///
  /// In en, this message translates to:
  /// **'Show dotted alternatives'**
  String get srOthers;

  /// No description provided for @srFit.
  ///
  /// In en, this message translates to:
  /// **'Fit route on map'**
  String get srFit;

  /// No description provided for @srRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh routes'**
  String get srRefresh;

  /// No description provided for @srCredits.
  ///
  /// In en, this message translates to:
  /// **'Data sources and map corrections'**
  String get srCredits;

  /// No description provided for @srUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Comparison needs rated hazard data for all routes.'**
  String get srUnavailable;

  /// No description provided for @srDelta.
  ///
  /// In en, this message translates to:
  /// **'Exposure points vs fastest'**
  String get srDelta;

  /// No description provided for @srStopSearch.
  ///
  /// In en, this message translates to:
  /// **'Turn off public search for this session'**
  String get srStopSearch;

  /// No description provided for @srMapOnly.
  ///
  /// In en, this message translates to:
  /// **'Map selection works without sending a place name.'**
  String get srMapOnly;

  /// No description provided for @srAttribution.
  ///
  /// In en, this message translates to:
  /// **'© OpenStreetMap contributors · ODbL · OSRM'**
  String get srAttribution;

  /// No description provided for @srSources.
  ///
  /// In en, this message translates to:
  /// **'OSRM · FOSSGIS\nhttps://project-osrm.org/\nhttps://routing.openstreetmap.de/about.html\n\n© OpenStreetMap contributors · ODbL\nhttps://www.openstreetmap.org/copyright\nReport a map error\nhttps://www.openstreetmap.org/fixthemap\n\nNominatim\nhttps://operations.osmfoundation.org/policies/nominatim/'**
  String get srSources;

  /// No description provided for @offLink.
  ///
  /// In en, this message translates to:
  /// **'Network connected · internet not verified'**
  String get offLink;

  /// No description provided for @offBack.
  ///
  /// In en, this message translates to:
  /// **'Connection restored'**
  String get offBack;

  /// No description provided for @offDisabled.
  ///
  /// In en, this message translates to:
  /// **'Network disabled in app'**
  String get offDisabled;

  /// No description provided for @offWaiting.
  ///
  /// In en, this message translates to:
  /// **'Sync pending'**
  String get offWaiting;

  /// No description provided for @offRunning.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get offRunning;

  /// No description provided for @offRemote.
  ///
  /// In en, this message translates to:
  /// **'Sync service unreachable'**
  String get offRemote;

  /// No description provided for @offFailed.
  ///
  /// In en, this message translates to:
  /// **'Sync incomplete · showing local data'**
  String get offFailed;

  /// No description provided for @offNever.
  ///
  /// In en, this message translates to:
  /// **'No successful sync recorded'**
  String get offNever;

  /// No description provided for @offOld.
  ///
  /// In en, this message translates to:
  /// **'Data may be stale'**
  String get offOld;

  /// No description provided for @offJust.
  ///
  /// In en, this message translates to:
  /// **'Just now'**
  String get offJust;

  /// No description provided for @offMin.
  ///
  /// In en, this message translates to:
  /// **'minutes ago'**
  String get offMin;

  /// No description provided for @offHour.
  ///
  /// In en, this message translates to:
  /// **'hours ago'**
  String get offHour;

  /// No description provided for @offDays.
  ///
  /// In en, this message translates to:
  /// **'days ago'**
  String get offDays;

  /// No description provided for @offGIS.
  ///
  /// In en, this message translates to:
  /// **'Saved shared hazards only. Private drafts and demos excluded. Conditions may have changed.'**
  String get offGIS;

  /// No description provided for @offMap.
  ///
  /// In en, this message translates to:
  /// **'Basemap incomplete. Blank areas have no tiles.'**
  String get offMap;

  /// No description provided for @offClear.
  ///
  /// In en, this message translates to:
  /// **'Clear map cache'**
  String get offClear;

  /// No description provided for @offCache.
  ///
  /// In en, this message translates to:
  /// **'Only recently viewed map tiles, up to 32 MiB. Reports and photos are kept.'**
  String get offCache;

  /// No description provided for @offDone.
  ///
  /// In en, this message translates to:
  /// **'Map cache cleared'**
  String get offDone;

  /// No description provided for @offError.
  ///
  /// In en, this message translates to:
  /// **'Could not clear map cache'**
  String get offError;

  /// No description provided for @offPermission.
  ///
  /// In en, this message translates to:
  /// **'Notifications not allowed. Check system settings.'**
  String get offPermission;

  /// No description provided for @offAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow notifications'**
  String get offAllow;

  /// No description provided for @offNotice.
  ///
  /// In en, this message translates to:
  /// **'Open the app to review the update.'**
  String get offNotice;

  /// No description provided for @offReopen.
  ///
  /// In en, this message translates to:
  /// **'Report reopened'**
  String get offReopen;

  /// No description provided for @offNearby.
  ///
  /// In en, this message translates to:
  /// **'High risk nearby'**
  String get offNearby;

  /// No description provided for @offCaution.
  ///
  /// In en, this message translates to:
  /// **'May be on another road. Stay alert. Stop before using the phone.'**
  String get offCaution;

  /// No description provided for @offHint.
  ///
  /// In en, this message translates to:
  /// **'Also warn about saved high-risk hazards within 100 m with a recent GPS fix while the app is open. Refresh Reports near me while stopped. Ride mode uses its own alerts.'**
  String get offHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['bn', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'bn':
      return AppLocalizationsBn();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
