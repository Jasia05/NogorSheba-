import 'dart:io';
import 'dart:typed_data';

import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../models/personal_profile.dart';
import 'profile_images.dart';

abstract interface class ProfileStore {
  Future<ProfileSnapshot> load(String uid, SessionCheck active);
  Future<ProfileSnapshot> edit(
    String uid,
    SessionCheck active,
    String name,
    String phone,
    String address,
  );
  Future<ProfileSnapshot?> picture(
    String uid,
    SessionCheck active,
    ImageSource? source,
  );
  Future<bool> erase(String uid);
}

class HiveProfiles implements ProfileStore {
  static const boxName = 'personal_profiles_v1';
  // Hive string keys belong to Firebase UIDs. Integer 0 is reserved for
  // the one outstanding Android picker request.
  static const _pending = 0;
  final Future<Box<Map>> Function() open;
  final Future<AvatarFiles> Function() files;
  final PictureSource picker;
  final bool android;
  HiveProfiles({
    required this.open,
    required this.files,
    required this.picker,
    required this.android,
  });

  Future<void> _tail = Future.value();
  bool _selecting = false;
  Future<T> _serial<T>(Future<T> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  void _require(String uid, SessionCheck active) {
    if (uid.trim().isEmpty || !active()) throw StateError('Inactive session');
  }

  PersonalProfile _get(Box<Map> box, String uid) =>
      PersonalProfile.fromMap(box.get(uid) ?? {});

  Future<ProfileSnapshot> _snapshot(
    String uid,
    PersonalProfile profile,
    SessionCheck active,
  ) async {
    _require(uid, active);
    final fs = await files();
    final image = await fs.read(uid, profile.avatar);
    final cleaned = await fs.sweep(uid, profile.avatar);
    _require(uid, active);
    return (profile: profile, image: image, cleanupPending: !cleaned);
  }

  @override
  Future<ProfileSnapshot> load(String uid, SessionCheck active) =>
      _serial(() async {
        _require(uid, active);
        final box = await open();
        return _snapshot(uid, _get(box, uid), active);
      });
  @override
  Future<ProfileSnapshot> edit(
    String uid,
    SessionCheck active,
    String name,
    String phone,
    String address,
  ) =>
      _serial(() async {
        _require(uid, active);
        if (name.trim().isEmpty || !PersonalProfile.validPhone(phone)) {
          throw const FormatException();
        }
        final box = await open();
        final next = _get(box, uid).edited(name, phone, address);
        _require(uid, active);
        await box.put(uid, next.toMap());
        return _snapshot(uid, next, active);
      });

  Future<ProfileSnapshot> _replace(
    String uid,
    SessionCheck active,
    Uint8List? bytes,
  ) async {
    _require(uid, active);
    final jpeg = bytes == null ? null : await processImage(bytes);
    return _serial(() async {
      final box = await open();
      final fs = await files();
      final old = _get(box, uid);
      _require(uid, active);
      final name = jpeg == null ? null : await fs.stage(uid, jpeg);
      final next = old.withAvatar(name);
      try {
        _require(uid, active);
        await box.put(uid, next.toMap());
      } catch (_) {
        await fs.sweep(uid, old.avatar);
        rethrow;
      }
      final cleaned = await fs.sweep(uid, name);
      _require(uid, active);
      return (profile: next, image: jpeg, cleanupPending: !cleaned);
    });
  }

  @override
  Future<ProfileSnapshot?> picture(
    String uid,
    SessionCheck active,
    ImageSource? source,
  ) async {
    _require(uid, active);
    if (_selecting) throw PictureIssue.storage;
    if (source == null) return _replace(uid, active, null);
    _selecting = true;
    try {
      final box = await open();
      _require(uid, active);
      if (android) {
        await box.put(_pending, {
          'owner': uid,
          'time': DateTime.now().millisecondsSinceEpoch,
        });
      }
      try {
        _require(uid, active);
        final bytes = await picker.pick(source);
        return bytes == null ? null : await _replace(uid, active, bytes);
      } finally {
        if (android) await box.delete(_pending);
      }
    } finally {
      _selecting = false;
    }
  }

  /// Called once, before the first UI. Never consume another feature's picker
  /// unless a profile request was recorded. Ignore expired or mismatched data.
  Future<void> recover(String? uid, SessionCheck active) async {
    if (!android || _selecting) return;
    final box = await open();
    final marker = box.get(_pending);
    if (marker == null) return;
    await box.delete(_pending);
    final bytes = await picker.recover();
    if (uid == null || !active() || marker['owner'] != uid || bytes == null) {
      return;
    }
    final at = marker['time'];
    if (at is! int) return;
    final age = DateTime.now().millisecondsSinceEpoch - at;
    if (age < 0 || age > const Duration(minutes: 30).inMilliseconds) return;
    await _replace(uid, active, bytes);
  }

  @override
  Future<bool> erase(String uid) => _serial(() async {
        if (uid.trim().isEmpty) return false;
        bool ok = true;
        try {
          final box = await open();
          await box.delete(uid);
          if (box.get(_pending)?['owner'] == uid) await box.delete(_pending);
        } catch (_) {
          ok = false;
        }
        try {
          return await (await files()).sweep(uid, null) && ok;
        } catch (_) {
          return false;
        }
      });
}

final personalProfiles = HiveProfiles(
  open: () => Hive.openBox<Map>(HiveProfiles.boxName),
  files: () async => AvatarFiles(await getApplicationSupportDirectory()),
  picker: DevicePictures(ImagePicker()),
  android: Platform.isAndroid,
);
