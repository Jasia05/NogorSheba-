import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/main.dart';
import 'package:flutter_application_1/models/hazard_model.dart';
import 'package:flutter_application_1/models/user_role.dart';
import 'package:flutter_application_1/screens/auth/auth_screen.dart';
import 'package:flutter_application_1/screens/language_choice_screen.dart';
import 'package:flutter_application_1/screens/main_navigation_screen.dart';
import 'package:flutter_application_1/screens/municipal/municipal_dashboard_screen.dart';
import 'package:flutter_application_1/state/auth_controller.dart';
import 'package:flutter_application_1/state/app_settings.dart';
import 'package:flutter_application_1/state/hazard_store.dart';
import 'package:flutter_application_1/state/user_profile.dart';

HazardReport _report(String id,
        {MunicipalityAuthority authority = MunicipalityAuthority.dncc,
        String? reporterId}) =>
    HazardReport(
      id: id,
      type: HazardType.severePothole,
      severity: 4,
      confidence: 0.9,
      latitude: 23.8,
      longitude: 90.4,
      timestamp: DateTime.now(),
      authority: authority,
      reporterId: reporterId,
    );

/// Firebase-এর মতো আচরণ করা in-memory auth (টেস্টের জন্য)।
class FakeAuthBackend implements AuthBackend {
  /// createdAt null = এই সংস্করণের আগের (পুরোনো) অ্যাকাউন্ট।
  final _accounts = <String,
      ({String uid, String password, String name, DateTime? createdAt})>{
    'officer@dncc.gov.bd': (
      uid: 'u-dncc',
      password: 'officer123',
      name: '',
      createdAt: null
    ),
    'officer@dscc.gov.bd': (
      uid: 'u-dscc',
      password: 'officer123',
      name: '',
      createdAt: null
    ),
  };

  /// নতুন officer অ্যাকাউন্ট (প্রথম লগইনে ভাষা ও নির্দেশনা দেখবে)।
  void addNewOfficer(String email, String uid, MunicipalityAuthority a) {
    _accounts[email] =
        (uid: uid, password: 'officer123', name: '', createdAt: DateTime.now());
    _officers[uid] = OfficerProfile(authority: a, name: 'New Officer');
  }

  final Map<String, OfficerProfile> _officers = {
    'u-dncc': const OfficerProfile(
        authority: MunicipalityAuthority.dncc, name: 'DNCC Engineer'),
    'u-dscc': const OfficerProfile(
        authority: MunicipalityAuthority.dscc, name: 'DSCC Engineer'),
  };
  BackendUser? _current;

  @override
  BackendUser? get currentUser => _current;

  @override
  Future<BackendUser> signIn(String email, String password) async {
    final a = _accounts[email];
    if (a == null || a.password != password) {
      throw const AuthException('Invalid email or password.');
    }
    return _current = BackendUser(
        uid: a.uid, email: email, displayName: a.name, createdAt: a.createdAt);
  }

  @override
  Future<BackendUser> signUp(String name, String email, String password) async {
    if (_accounts.containsKey(email)) {
      throw const AuthException('An account already exists.');
    }
    final created = DateTime.now();
    _accounts[email] =
        (uid: 'u-$email', password: password, name: name, createdAt: created);
    return _current = BackendUser(
        uid: 'u-$email', email: email, displayName: name, createdAt: created);
  }

  @override
  Future<void> signOut() async => _current = null;

  @override
  Future<OfficerProfile?> fetchOfficerProfile(String uid) async =>
      _officers[uid];
}

AuthController _auth() => AuthController()..attachBackend(FakeAuthBackend());

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('AuthController', () {
    test('citizen signup then login keeps citizen role', () async {
      final auth = _auth();
      await auth.signupCitizen('Rahim', 'Rahim@Example.com', 'secret1');
      expect(auth.currentUser!.role, UserRole.citizen);
      expect(auth.currentUser!.displayName, 'Rahim');
      await auth.logout();
      expect(auth.isLoggedIn, isFalse);
      await auth.loginCitizen('rahim@example.com', 'secret1');
      expect(auth.currentUser!.displayName, 'Rahim');
    });

    test('wrong citizen password is rejected', () async {
      final auth = _auth();
      await auth.signupCitizen('A', 'a@example.com', 'secret1');
      await auth.logout();
      expect(() => auth.loginCitizen('a@example.com', 'nope12'),
          throwsA(isA<AuthException>()));
    });

    test('officer account cannot log in through the citizen tab', () async {
      final auth = _auth();
      expect(() => auth.loginCitizen('officer@dncc.gov.bd', 'officer123'),
          throwsA(isA<AuthException>()));
    });

    test('officer must match selected authority', () async {
      final auth = _auth();
      expect(
          () => auth.loginOfficer(
              'officer@dncc.gov.bd', 'officer123', MunicipalityAuthority.ccc),
          throwsA(isA<AuthException>()));

      await auth.loginOfficer(
          'officer@dncc.gov.bd', 'officer123', MunicipalityAuthority.dncc);
      expect(auth.currentUser!.role, UserRole.municipality);
      expect(auth.currentUser!.authority, MunicipalityAuthority.dncc);
    });

    test('a citizen account cannot log in as an officer', () async {
      final auth = _auth();
      await auth.signupCitizen('B', 'b@dncc.gov.bd', 'secret1');
      await auth.logout();
      expect(
          () => auth.loginOfficer(
              'b@dncc.gov.bd', 'secret1', MunicipalityAuthority.dncc),
          throwsA(isA<AuthException>()));
    });

    test('email validators', () {
      expect(AuthController.validateCitizenEmail('01712345678'), isNotNull);
      expect(AuthController.validateCitizenEmail('a@b.com'), isNull);
      expect(AuthController.validateOfficialEmail('a@gmail.com'), isNotNull);
      expect(AuthController.validateOfficialEmail('a@dncc.gov.bd'), isNull);
    });
  });

  group('HazardStore', () {
    test('repaired hazards drop off the active map and resolve for citizen',
        () {
      final r = _report('A', reporterId: 'u1');
      final store = HazardStore([r, _report('B')]);
      var notified = 0;
      store.addListener(() => notified++);

      store.updateStatus(r,
          status: ComplaintStatus.inProgress,
          estimatedCompletion: DateTime(2030),
          contractorNote: 'WO-1');
      expect(store.activeHazards, contains(r));
      expect(r.contractorNote, 'WO-1');

      store.updateStatus(r, status: ComplaintStatus.repaired);
      expect(store.activeHazards, isNot(contains(r)));
      expect(store.forReporter('u1').single.status.citizenLabel, 'Resolved');
      expect(r.resolvedAt, isNotNull);
      expect(notified, 2);
    });

    test('forAuthority scopes complaints to jurisdiction', () {
      final store = HazardStore([
        _report('A'),
        _report('B', authority: MunicipalityAuthority.ccc),
      ]);
      expect(store.forAuthority(MunicipalityAuthority.ccc).map((h) => h.id),
          ['B']);
    });
  });

  testWidgets('app root switches screens based on logged-in role',
      (tester) async {
    authController.attachBackend(FakeAuthBackend());
    await tester.pumpWidget(const RoadHazardApp());
    expect(find.byType(AuthScreen), findsOneWidget);

    Future<void> settle(Future<void> f) async {
      await tester.pump(const Duration(seconds: 1));
      await f;
      await tester.pump();
    }

    await settle(authController.loginOfficer(
        'officer@dscc.gov.bd', 'officer123', MunicipalityAuthority.dscc));
    expect(find.byType(MunicipalDashboardScreen), findsOneWidget);
    expect(find.text('Pending Inspections'), findsOneWidget);

    await settle(authController.logout());
    await tester.pump();
    expect(find.byType(AuthScreen), findsOneWidget);

    await settle(
        authController.signupCitizen('Demo', 'citizen@example.com', '123456'));
    // নতুন অ্যাকাউন্ট: আগে ভাষা ও নির্দেশনা
    expect(find.byType(LanguageChoiceScreen), findsOneWidget);
    await settle(profileController.chooseLanguage(LanguageMode.english));
    await settle(profileController.completeOnboarding());
    expect(find.byType(MainNavigationScreen), findsOneWidget);
    expect(find.text('My Reports'), findsOneWidget);

    await settle(authController.logout());
    await tester.pump();
  });
}
