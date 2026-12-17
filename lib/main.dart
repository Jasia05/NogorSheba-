import 'package:camera/camera.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'config/app_theme.dart';
import 'config/platform_features.dart';
import 'features/profile/services/account_security.dart';
import 'features/profile/services/firebase_account_security_backend.dart';
import 'features/profile/services/profile_store.dart';
import 'firebase_options.dart';
import 'l10n/l10n.dart';

import 'models/user_role.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/municipal/municipal_dashboard_screen.dart';
import 'services/address_service.dart';
import 'services/authority_locator.dart';
import 'services/backend_connection.dart';
import 'services/firebase_auth_backend.dart';
import 'services/firebase_sync_backend.dart';
import 'services/model_debug.dart';
import 'services/sync_service.dart';
import 'services/tflite_service.dart';
import 'state/app_settings.dart';
import 'state/auth_controller.dart';
import 'state/hazard_persistence.dart';
import 'state/hazard_store.dart';
import 'state/legacy_dashcam_migration.dart';
import 'state/recent_detections_store.dart';
import 'services/notification_service.dart';
import 'screens/language_choice_screen.dart';
import 'state/user_profile.dart';
import 'services/firebase_profile_backend.dart';

List<CameraDescription> availableCamerasList = [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  // ভাষা ও অন্যান্য সেটিং (বাংলা তারিখ/সংখ্যার জন্য সব locale-এর ডেটা)
  await appSettings.load();
  await initializeDateFormatting();
  // ক্যামেরা শুধু ফোনে (ডেস্কটপে camera প্লাগইন নেই)
  if (PlatformFeatures.camera) {
    try {
      availableCamerasList = await availableCameras();
    } catch (e) {
      debugPrint("Camera error: $e");
    }
  }
  // সিটি কর্পোরেশনের সীমানা (অফলাইন, GPS → authority)
  try {
    authorityLocator = await AuthorityLocator.loadAsset();
  } catch (e) {
    debugPrint("⚠️ Boundaries not loaded, using approximate areas: $e");
  }
  // ড্যাশক্যামের সাম্প্রতিক ডিটেকশন (লোকাল, রিপোর্ট নয়; ৭ দিনের পুরোনো মুছে যায়)
  try {
    await recentDetections.open();
  } catch (e) {
    debugPrint("⚠️ Recent detections unavailable: $e");
  }
  // সংরক্ষিত রিপোর্ট লোড (Hive); ব্যর্থ হলে অ্যাপ শুধু মেমরিতে চলে
  try {
    await hazardStore.attachPersistence(await HiveHazardPersistence.open());
  } catch (e) {
    debugPrint("⚠️ Local storage unavailable, running in memory only: $e");
  }
  // লোকাল নোটিফিকেশন: সার্ভার থেকে আমার রিপোর্টের status বদলালে (কোনো সার্ভার লাগে না)
  await NotificationService.instance.init();
  hazardStore.onRemoteChanges = (changes) => NotificationService.instance
      .handle(changes, uid: authController.currentUser?.id);
  // আগের ভার্সনের ড্যাশক্যাম-বানানো রিপোর্ট → Recent detections (একবারই কাজ করে)
  try {
    await moveLegacyDashcamReportsToRecent(hazardStore, recentDetections);
  } catch (e) {
    debugPrint("⚠️ Legacy dashcam migration failed: $e");
  }
  // Firebase: লগইন ও sync। ব্যর্থ হলেও ডিটেকশন/অ্যালার্ট/সেভ অফলাইনে চলে;
  // লগইন স্ক্রিন কারণসহ বার্তা ও "আবার চেষ্টা করুন" দেখায়।
  backendConnection.connector = _connectFirebase;
  await backendConnection.connect();
  // Consume only an outstanding avatar request before any other picker opens.
  final owner = authController.currentUser;
  try {
    await personalProfiles.recover(
        owner?.id,
        () =>
            owner != null &&
            identical(owner, authController.currentUser) &&
            accountSecurity?.backend.current?.uid == owner.id);
  } catch (_) {
    // An unavailable or invalid result leaves the previous avatar in place.
  }
  runApp(const RoadHazardApp());
  // মডেল আগেভাগে লোড (ড্যাশক্যাম/রিপোর্ট খোলার আগেই প্রস্তুত; ব্যর্থতা শুরুতেই লগে)
  if (PlatformFeatures.onDeviceAi) await TFLiteService().loadModel();
  // `flutter run --dart-define=NOGORSHEBA_SELFTEST=true`: চালুর সময় self-test লগে
  if (const bool.fromEnvironment('NOGORSHEBA_SELFTEST')) {
    runModelSelfTest().then((_) {},
        onError: (Object e) => debugPrint("🧪 Self-test failed: $e"));
  }
}

/// Firebase-এর সাথে যুক্ত হওয়া। "আবার চেষ্টা করুন"-এ আবার চলে, তাই আগে সফল
/// হওয়া অংশ (init, sync) দ্বিতীয়বার করে না। ব্যর্থ হলে ছোড়ে — কারণ
/// [backendConnection] ঠিক করে।
Future<void> _connectFirebase() async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
    // লোকাল সংরক্ষণ Hive-এ; Firestore-এর নিজস্ব offline cache দরকার নেই
    FirebaseFirestore.instance.settings =
        const Settings(persistenceEnabled: false);
  }
  accountSecurity ??=
      AccountSecurity(FirebaseAccountSecurityBackend(FirebaseAuth.instance));
  authController.attachBackend(FirebaseAuthBackend());
  // ব্যবহারকারী-ভিত্তিক ভাষা ও নির্দেশনার অবস্থা (users/{uid})
  profileController.backend = FirebaseProfileBackend();
  await authController.restoreSession();
  if (syncService == null) {
    final notifications = NotificationService.instance;
    final sync = SyncService(
      hazardStore,
      FirebaseSyncBackend(),
      sessionUid: () => authController.currentUser?.id,
      sessionChanges: accountSecurity!.backend.sessions,
      onSessionChanged: notifications.sessionChanged,
      onPulled: notifications.pulled,
      resolveAddress: (lat, lng) async =>
          (await AddressService.instance.reverseGeocode(lat, lng))?.address,
    );
    await sync.start();
    syncService = sync;
    // লগইন করলেই sync
    authController.addListener(sync.accountChanged);
  }
}

class RoadHazardApp extends StatefulWidget {
  const RoadHazardApp({super.key});

  @override
  State<RoadHazardApp> createState() => _RoadHazardAppState();
}

/// থিম/ভাষা/অঙ্ক বা ফোনের ডার্ক মোড বদলালে: বর্তমান রঙ ঠিক করে পুরো UI জায়গাতেই
/// আবার আঁকা হয় — খোলা স্ক্রিন, লেখা ও নেভিগেশন হারায় না, অ্যাপ রিস্টার্ট লাগে না।
class _RoadHazardAppState extends State<RoadHazardApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    appSettings.addListener(_refresh);
    _applyPalette();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    appSettings.removeListener(_refresh);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => _refresh();

  @override
  void didChangeLocales(List<Locale>? locales) => _refresh();

  void _applyPalette() {
    final brightness = switch (appSettings.themeMode) {
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
      ThemeMode.system =>
        WidgetsBinding.instance.platformDispatcher.platformBrightness,
    };
    pal = AppPalette.of(brightness);
  }

  void _refresh() {
    if (!mounted) return;
    _applyPalette();
    setState(() {});
    // global `pal` ও `tr` ব্যবহার করা উইজেটও (const সহ) নতুন রঙ/ভাষায় আঁকা
    void rebuild(Element e) {
      e.markNeedsBuild();
      e.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      locale: appSettings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: [
        AppL10nDelegate(appSettings.banglaDigits),
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: appSettings.themeMode,
      // app bar ছাড়া স্ক্রিনেও (লগইন, পরিচিতি) স্ট্যাটাস বারের আইকন পড়া যায়
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: systemBarsFor(Theme.of(context).brightness),
        child: child!,
      ),
      home: const _Root(),
    );
  }
}

/// লগইন → (নতুন অ্যাকাউন্টে) ভাষা বাছাই → নির্দেশনা → role অনুযায়ী হোম।
/// প্রতিটি ব্যবহারকারীর জন্য আলাদা (state/user_profile.dart)।
class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([authController, profileController]),
      builder: (context, _) {
        final user = authController.currentUser;
        if (user == null) return const AuthScreen();
        // প্রোফাইল এখনও এই ব্যবহারকারীর জন্য লোড হয়নি
        if (profileController.uid != user.id) return const _ProfileLoading();
        switch (profileController.stage) {
          case ProfileStage.loading:
            return const _ProfileLoading();
          case ProfileStage.chooseLanguage:
            return const LanguageChoiceScreen();
          case ProfileStage.onboarding:
            return OnboardingScreen(officer: user.isOfficer);
          case ProfileStage.ready:
            break;
        }
        switch (user.role) {
          case UserRole.citizen:
            return MainNavigationScreen(
              key: ValueKey(user.id),
              cameras: availableCamerasList,
            );
          case UserRole.municipality:
            return MunicipalDashboardScreen(
              key: ValueKey(user.id),
              officer: user,
            );
        }
      },
    );
  }
}

class _ProfileLoading extends StatelessWidget {
  const _ProfileLoading();

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(context.l10n.loadingProfile),
          ]),
        ),
      );
}
