import 'package:flutter_application_1/features/profile/models/personal_profile.dart';
import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_1/features/profile/controllers/profile_controller.dart';
import 'package:flutter_application_1/features/profile/services/account_security.dart';
import 'package:flutter_application_1/features/profile/services/firebase_account_security_backend.dart';
import 'package:flutter_application_1/features/profile/services/password_strength.dart';
import 'package:flutter_application_1/state/auth_controller.dart';
import 'fixtures.dart';

void main() {
  late FakeSecurity backend;
  late AccountSecurity security;
  late MemoryProfiles store;
  late Session auth;
  late DateTime time;
  setUp(() {
    time = DateTime.utc(2025);
    auth = Session();
    store = MemoryProfiles()..entries['a'] = snapshot('Only A');
    backend = FakeSecurity();
    security = AccountSecurity(backend, now: () => time);
  });
  tearDown(() async {
    await backend.events.close();
    auth.dispose();
  });
  ProfileController start() {
    final p = ProfileController(auth, security, store);
    addTearDown(p.dispose);
    return p;
  }

  Future<void> tick() => Future<void>.delayed(Duration.zero);
  test('signed out application cannot read Firebase details', () {
    auth.use(null);
    final p = start();
    expect(p.active(), isFalse);
    expect(p.identity, isNull);
    expect(store.reads, 0);
  });
  test('mismatch blocks reads and edits', () async {
    backend.switchTo('b');
    final p = start();
    expect(p.data, isNull);
    expect(p.fullName, isEmpty);
    expect(await p.edit('name', '', ''), isFalse);
    expect(store.reads, 0);
  });
  test('matching accounts expose email and actual creation time', () async {
    final p = start();
    await tick();
    expect(p.identity?.email, 'a@example.test');
    expect(p.identity?.joined, DateTime(2022, 3, 12));
    expect(p.fullName, 'Only A');
  });
  test('missing creation metadata stays missing', () {
    backend.switchTo('a');
    expect(start().identity?.joined, isNull);
  });
  test('logout immediately hides private data', () async {
    final p = start();
    await tick();
    auth.use(null);
    expect(p.data, isNull);
    expect(p.identity, isNull);
    expect(p.fullName, isEmpty);
  });
  test('Firebase-only logout invalidates route permanently', () async {
    final p = start();
    await tick();
    backend.switchTo(null);
    backend.switchTo('a');
    expect(p.active(), isFalse);
    expect(p.owner, isNull);
  });
  test('same UID replacement invalidates in-flight session', () async {
    final p = start();
    auth.use('a');
    await tick();
    expect(p.data, isNull);
  });
  test('delayed old read cannot replace a new user', () async {
    final wait = Completer<ProfileSnapshot>();
    store.delayed = wait;
    final a = start();
    auth.use('b');
    backend.switchTo('b');
    store.delayed = null;
    store.entries['b'] = snapshot('Only B');
    final b = start();
    wait.complete(snapshot('Private A'));
    await tick();
    expect(a.data, isNull);
    expect(b.fullName, 'Only B');
  });
  test('dispose while loading detaches all listeners', () async {
    store.delayed = Completer<ProfileSnapshot>();
    final p = ProfileController(auth, security, store);
    p.dispose();
    store.delayed!.complete(snapshot('late'));
    await tick();
    expect(p.data, isNull);
    expect(backend.events.hasListener, isFalse);
  });
  test('failed load supports retry', () async {
    store.fail = true;
    final p = start();
    await tick();
    expect(p.loadFailed, isTrue);
    store.fail = false;
    await p.load();
    expect(p.loadFailed, isFalse);
    expect(p.fullName, 'Only A');
  });
  test('editing personal name leaves authorized officer name intact', () async {
    auth.use('a', officer: true);
    final p = start();
    await tick();
    await p.edit('Alias', '', '');
    expect(p.fullName, 'Alias');
    expect(p.owner?.displayName, 'Official');
    expect(p.owner?.isOfficer, isTrue);
  });
  test('duplicate profile edits while loading are rejected', () async {
    final p = start();
    expect(await p.edit('ignored', '', ''), isFalse);
    await tick();
    expect(p.fullName, 'Only A');
  });
  test('password strength does not change six-character login validator', () {
    final sample = 'x' * 6;
    expect(strengthOf(sample), PasswordStrength.weak);
    expect(AuthController.validatePassword(sample), isNull);
  });
  test('repetition stays weak',
      () => expect(strengthOf('a' * 40), PasswordStrength.weak));
  test('short mixed string is weak',
      () => expect(strengthOf('A1b3'), PasswordStrength.weak));
  test('moderate and strong suggestions differ', () {
    expect(strengthOf('abcdefghij'), PasswordStrength.moderate);
    expect(strengthOf('aB42#' * 4), PasswordStrength.strong);
  });
  test('recovery trims email and ignores concurrent attempts', () async {
    backend.pause = Completer<void>();
    final sending = security.reset(' a@example.test ');
    await expectLater(
        security.reset('a@example.test'), throwsA(AccountIssue.throttled));
    backend.pause!.complete();
    await sending;
    expect(backend.calls, ['reset a@example.test']);
  });
  test('offline reset can be retried', () async {
    backend.error = AccountIssue.offline;
    await expectLater(
        security.reset('a@example.test'), throwsA(AccountIssue.offline));
    backend.error = null;
    await security.reset('a@example.test');
    expect(backend.calls.length, 2);
  });
  Future<void> change([bool Function()? active]) =>
      security.change('a', active ?? () => true, 'x' * 7, 'y' * 9);
  test('reauthentication must precede update', () async {
    await change();
    expect(backend.calls, ['reauth a', 'update a']);
  });
  test('failed reauthentication never updates', () async {
    backend.error = AccountIssue.credentials;
    await expectLater(change(), throwsA(AccountIssue.credentials));
    expect(backend.calls, ['reauth a']);
  });
  test('Firebase UID change while reauthenticating prevents update', () async {
    backend.pause = Completer<void>();
    final result = change();
    backend.switchTo('b');
    backend.pause!.complete();
    await expectLater(result, throwsA(AccountIssue.unavailable));
    expect(backend.calls, ['reauth a']);
  });
  test('route invalidation before reauth returns prevents update', () async {
    var valid = true;
    final result = change(() => valid);
    valid = false;
    await expectLater(result, throwsA(AccountIssue.unavailable));
    expect(backend.calls, ['reauth a']);
  });
  test('concurrent change and verification actions excluded', () async {
    backend.pause = Completer<void>();
    final first = change();
    await expectLater(
        security.send('a', () => true), throwsA(AccountIssue.throttled));
    await expectLater(change(), throwsA(AccountIssue.throttled));
    backend.pause!.complete();
    await first;
  });
  test('verification is voluntary and reload reads refreshed user', () async {
    final p = start();
    await tick();
    expect(p.active(), isTrue);
    expect(backend.calls, isEmpty);
    await security.refresh('a', p.active);
    expect(p.identity!.verified, isTrue);
    await security.send('a', p.active);
    expect(backend.calls, ['refresh a']);
  });
  test('cooldown follows UID across route rebuilds and permits later resend',
      () async {
    await security.send('a', () => true);
    expect(security.seconds('a'), 60);
    expect(security.seconds('b'), 0);
    time = time.add(const Duration(seconds: 59));
    expect(security.seconds('a'), 1);
    await expectLater(
        security.send('a', () => true), throwsA(AccountIssue.throttled));
    time = time.add(const Duration(seconds: 1));
    await security.send('a', () => true);
    expect(backend.calls, ['send a', 'send a']);
  });
  test('failed email request does not pretend a message was sent', () async {
    backend.error = AccountIssue.throttled;
    await expectLater(
        security.send('a', () => true), throwsA(AccountIssue.throttled));
    expect(security.sent('a'), isFalse);
  });
  for (final entry in {
    'wrong-password': AccountIssue.credentials,
    'requires-recent-login': AccountIssue.expired,
    'weak-password': AccountIssue.policy,
    'network-request-failed': AccountIssue.offline,
    'too-many-requests': AccountIssue.throttled,
    'unknown': AccountIssue.failed
  }.entries) {
    test('security maps ${entry.key} without raw provider messages',
        () => expect(mapAuthError(entry.key), entry.value));
  }
}
