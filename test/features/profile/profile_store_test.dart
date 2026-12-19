import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:flutter_application_1/features/profile/models/personal_profile.dart';
import 'package:flutter_application_1/features/profile/services/profile_images.dart';
import 'package:flutter_application_1/features/profile/services/profile_store.dart';
import 'package:flutter_application_1/services/account_deletion.dart';
import 'package:flutter_application_1/state/hazard_store.dart';
import '../../privacy_test.dart' show FakePrivacy;

class _Source implements PictureSource {
  Uint8List? bytes = img.encodePng(img.Image(width: 12, height: 8));
  PictureIssue? issue;
  int recoveries = 0;
  final started = Completer<void>();
  Completer<void>? gate;
  ImageSource? last;
  @override
  Future<Uint8List?> pick(ImageSource source) async {
    last = source;
    if (!started.isCompleted) started.complete();
    if (gate != null) await gate!.future;
    if (issue != null) throw issue!;
    return bytes;
  }

  @override
  Future<Uint8List?> recover() async {
    recoveries++;
    return bytes;
  }
}

class _RemoteFailure extends FakePrivacy {
  @override
  Future<void> deleteAuthUser() async => throw StateError('remote');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late Box<Map> box;
  late AvatarFiles files;
  late HiveProfiles db;
  late _Source source;
  bool active() => true;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('profile-tests-');
    Hive.init(root.path);
    box = await Hive.openBox<Map>(HiveProfiles.boxName);
    files = AvatarFiles(root);
    source = _Source();
    db = HiveProfiles(
        open: () async => box,
        files: () async => files,
        picker: source,
        android: true);
  });
  tearDown(() async {
    await Hive.close();
    await root.delete(recursive: true);
  });
  Future<ProfileSnapshot> load([String uid = 'a']) => db.load(uid, active);
  Future<ProfileSnapshot?> pick([String uid = 'a']) =>
      db.picture(uid, active, ImageSource.gallery);
  Future<void> mark(String uid, {int minutes = 0}) => box.put(0, {
        'owner': uid,
        'time': DateTime.now()
            .subtract(Duration(minutes: minutes))
            .millisecondsSinceEpoch
      });
  test('record whitelist excludes identity, email, role and security data', () {
    final profile = PersonalProfile.fromMap({
      'name': 'Local',
      'role': 'citizen',
      'email': 'private',
      'verified': true
    });
    expect(profile.toMap().keys,
        unorderedEquals(['name', 'phone', 'address', 'avatar']));
  });
  test('legacy or empty personal map has safe defaults', () {
    final p = PersonalProfile.fromMap({});
    expect([p.name, p.phone, p.address, p.avatar], ['', '', '', null]);
  });
  test('phone accepts optional, international and Bangla numbers', () {
    for (final phone in ['', '+880 123-4567', '০১৭১২৩৪৫৬৭৮']) {
      expect(PersonalProfile.validPhone(phone), isTrue);
    }
  });
  test('phone rejects mixed letters, embedded plus and excessive length', () {
    for (final phone in ['phone', '123+45678', '123', '1' * 16]) {
      expect(PersonalProfile.validPhone(phone), isFalse);
    }
  });
  test('name required before writes', () async {
    await expectLater(
        db.edit('a', active, '  ', '', ''), throwsFormatException);
    expect(box.isEmpty, isTrue);
  });
  test('Hive survives close and reopen with local fields trimmed', () async {
    await db.edit('a', active, '  Name ', ' 1234567 ', ' Road ');
    await box.close();
    box = await Hive.openBox<Map>(HiveProfiles.boxName);
    final p = (await load()).profile;
    expect([p.name, p.phone, p.address], ['Name', '1234567', 'Road']);
  });
  test('UID boundaries preserve distinct personal data', () async {
    await db.edit('a', active, 'A', '', 'Road A');
    await db.edit('b', active, 'B', '', 'Road B');
    expect((await load()).profile.address, 'Road A');
    expect((await load('b')).profile.address, 'Road B');
  });
  test('empty or inactive UID refuses reads and writes', () async {
    await expectLater(load(''), throwsStateError);
    await expectLater(db.edit('a', () => false, 'N', '', ''), throwsStateError);
    expect(box.isEmpty, isTrue);
  });
  test('corrupt record fails closed and leaves other UID accessible', () async {
    await box.put('a', {'phone': 1});
    await expectLater(load(), throwsA(isA<TypeError>()));
    expect((await load('b')).profile.phone, isEmpty);
  });
  test('portrait orientation is baked and GPS metadata removed', () {
    final image = img.Image(width: 8, height: 12);
    image.exif.imageIfd.orientation = 6;
    image.exif.imageIfd.make = 'source';
    image.exif.gpsIfd.gpsLatitudeRef = 'N';
    final original = img.encodeJpg(image);
    expect(img.decodeJpg(original)!.exif.gpsIfd.gpsLatitudeRef, 'N');
    final result = img.decodeJpg(avatarJpeg(original))!;
    expect([result.width, result.height], [12, 8]);
    expect(result.exif.gpsIfd.gpsLatitudeRef, isNull);
    expect(result.exif.imageIfd.make, isNull);
    expect(result.exif.imageIfd.orientation, isNull);
  });
  test('large images are resized proportionally and encoded to JPEG', () {
    final result = img.decodeJpg(
        avatarJpeg(img.encodePng(img.Image(width: 1024, height: 512))))!;
    expect([result.width, result.height], [512, 256]);
  });
  test('non-image content is rejected', () {
    expect(() => avatarJpeg(Uint8List.fromList([1, 2, 3])),
        throwsA(PictureIssue.invalid));
  });
  test('unsafe filenames cannot escape app directory', () async {
    for (final path in [
      '../avatar.jpg',
      '/tmp/photo.jpg',
      'x/y',
      'avatar.jpg',
      '..'
    ]) {
      expect(AvatarFiles.valid(path), isFalse);
      expect(await files.read('a', path), isNull);
    }
    expect(uidToken('../a/b'), matches(RegExp('^[a-f0-9]+\$')));
    expect(uidToken('A'), isNot(uidToken('a')));
  });
  test('cross-account copied basename cannot read an avatar', () async {
    final name = (await pick())!.profile.avatar!;
    await box.put('b', {'avatar': name});
    expect((await load('b')).image, isNull);
    expect((await load()).image, isNotNull);
  });
  test('non-directory parents cannot access other directories', () async {
    final other = await Directory('${root.path}/outside').create();
    final path = '${root.path}/profile_images';
    if (Platform.isWindows) {
      // Windows symlink creation may require elevation. Exercise the same
      // fail-closed path with a regular file blocking the managed directory.
      await File(path).create();
    } else {
      await Link(path).create(other.path);
    }
    expect(() => files.directory('a'), throwsA(PictureIssue.storage));
    expect(await files.sweep('a', null), isFalse);
  });
  test('camera flow preserves reference across edits and restart', () async {
    final result = await db.picture('a', active, ImageSource.camera);
    expect(source.last, ImageSource.camera);
    expect(result!.image, isNotEmpty);
    await db.edit('a', active, 'Updated', '', '');
    await box.close();
    box = await Hive.openBox<Map>(HiveProfiles.boxName);
    expect((await load()).image, orderedEquals(result.image!));
  });
  test('gallery replacement sweeps old managed file only', () async {
    final original = File('${root.path}/original.png');
    await original.writeAsBytes(source.bytes!);
    final first = (await pick())!.profile.avatar!;
    final other = File('${files.directory("a").path}/unrelated.jpg');
    await other.writeAsString('keep');
    final next = (await pick())!.profile.avatar!;
    expect(next, isNot(first));
    expect(await files.read('a', first), isNull);
    expect(original.existsSync(), isTrue);
    expect(other.existsSync(), isTrue);
    expect(source.last, ImageSource.gallery);
  });
  test('cancelled image leaves old avatar and clears pending marker', () async {
    final first = await pick();
    source.bytes = null;
    expect(await pick(), isNull);
    expect((await load()).profile.avatar, first!.profile.avatar);
    expect(box.get(0), isNull);
  });
  test('denied camera keeps previous avatar', () async {
    final first = await pick();
    source.issue = PictureIssue.permission;
    await expectLater(db.picture('a', active, ImageSource.camera),
        throwsA(PictureIssue.permission));
    expect((await load()).profile.avatar, first!.profile.avatar);
  });
  test('invalid replacement preserves previous file and pointer', () async {
    final first = await pick();
    source.bytes = Uint8List(2);
    await expectLater(pick(), throwsA(PictureIssue.invalid));
    expect((await load()).image, orderedEquals(first!.image!));
  });
  test('remove only affects current UID', () async {
    final first = await pick();
    await pick('b');
    await db.picture('a', active, null);
    expect((await load()).profile.avatar, isNull);
    expect(await files.read('a', first!.profile.avatar), isNull);
    expect((await load('b')).image, isNotNull);
  });
  test('missing and corrupted files fall back safely', () async {
    final name = (await pick())!.profile.avatar;
    final file = File('${files.directory("a").path}/$name');
    await file.writeAsBytes([1]);
    expect((await load()).image, isNull);
    await file.delete();
    expect((await load()).image, isNull);
  });
  test('session switch while picker is open cannot attach image', () async {
    var valid = true;
    source.gate = Completer<void>();
    final request = db.picture('a', () => valid, ImageSource.camera);
    await source.started.future;
    valid = false;
    source.gate!.complete();
    await expectLater(request, throwsStateError);
    expect(box.isEmpty, isTrue);
  });
  test('other features lost picker data is untouched', () async {
    await db.recover('a', active);
    expect(source.recoveries, 0);
  });
  test('matching recovery consumed exactly once', () async {
    await mark('a');
    await db.recover('a', active);
    await db.recover('a', active);
    expect((await load()).image, isNotNull);
    expect(source.recoveries, 1);
  });
  test('mismatched and expired picker results cannot become avatars', () async {
    await mark('b');
    await db.recover('a', active);
    await mark('a', minutes: 31);
    await db.recover('a', active);
    expect(box.isEmpty, isTrue);
  });
  test('partial cleanup failure is reported even when record erased', () async {
    await db.edit('a', active, 'A', '', '');
    await File('${root.path}/profile_images').create();
    expect(await db.erase('a'), isFalse);
    expect(box.get('a'), isNull);
  });
  test('remote deletion failure preserves image and profile', () async {
    await pick();
    await expectLater(
        deleteAccountAndData(
            backend: _RemoteFailure(),
            store: HazardStore(),
            uid: 'a',
            password: '',
            wipePhoneFiles: false,
            afterAuthDeletion: (id) async {
              await db.erase(id);
            }),
        throwsStateError);
    expect((await load()).image, isNotNull);
  });
  test('successful account cleanup follows auth deletion and preserves B',
      () async {
    final backend = FakePrivacy();
    await pick();
    await pick('b');
    await deleteAccountAndData(
        backend: backend,
        store: HazardStore(),
        uid: 'a',
        password: '',
        wipePhoneFiles: false,
        afterAuthDeletion: (id) async {
          expect(backend.calls.last, 'auth');
          expect(await db.erase(id), isTrue);
        });
    expect(box.containsKey('a'), isFalse);
    expect((await load('b')).image, isNotNull);
  });
  test('session changed after reauthentication cannot delete or clean up',
      () async {
    final backend = FakePrivacy();
    await pick();
    await expectLater(
      deleteAccountAndData(
        backend: backend,
        store: HazardStore(),
        uid: 'a',
        password: '',
        sameOwner: () => backend.calls.isEmpty,
        afterAuthDeletion: (id) async {
          await db.erase(id);
        },
        wipePhoneFiles: false,
      ),
      throwsA(isA<DeletionSessionChanged>()),
    );
    expect(backend.calls, ['reauth']);
    expect((await load()).image, isNotNull);
  });
}
