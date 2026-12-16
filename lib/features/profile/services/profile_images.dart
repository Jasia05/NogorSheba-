import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

enum PictureIssue { permission, invalid, storage }

const maxInputBytes = 16 * 1024 * 1024;

/// Rebuild from pixels only, never forwarding EXIF, GPS, text or color profiles.
Uint8List avatarJpeg(Uint8List bytes) {
  if (bytes.isEmpty || bytes.length > maxInputBytes) throw PictureIssue.invalid;
  try {
    final decoder = img.findDecoderForData(bytes);
    final info = decoder?.startDecode(bytes);
    if (info == null ||
        info.width <= 0 ||
        info.height <= 0 ||
        info.width * info.height > 20000000) {
      throw PictureIssue.invalid;
    }
    final frame = decoder!.decodeFrame(0);
    if (frame == null) throw PictureIssue.invalid;
    var image = img.bakeOrientation(frame);
    if (max(image.width, image.height) > 512) {
      image = image.width >= image.height
          ? img.copyResize(image, width: 512)
          : img.copyResize(image, height: 512);
    }
    final rgb = image
        .convert(format: img.Format.uint8, numChannels: 3)
        .getBytes(order: img.ChannelOrder.rgb);
    final clean = img.Image.fromBytes(
      width: image.width,
      height: image.height,
      bytes: rgb.buffer,
      bytesOffset: rgb.offsetInBytes,
      numChannels: 3,
    );
    return img.encodeJpg(clean, quality: 86);
  } catch (_) {
    throw PictureIssue.invalid;
  }
}

Future<Uint8List> processImage(Uint8List input) =>
    Isolate.run(() => avatarJpeg(input));

abstract interface class PictureSource {
  Future<Uint8List?> pick(ImageSource source);
  Future<Uint8List?> recover();
}

class DevicePictures implements PictureSource {
  final ImagePicker picker;
  DevicePictures(this.picker);
  Future<Uint8List?> _read(Future<XFile?> Function() select) async {
    try {
      final file = await select();
      if (file == null) return null;
      if (await file.length() > maxInputBytes) throw PictureIssue.invalid;
      return await file.readAsBytes();
    } on PlatformException catch (e) {
      if (e.code.contains('denied') || e.code.contains('restricted')) {
        throw PictureIssue.permission;
      }
      throw PictureIssue.invalid;
    }
  }

  @override
  Future<Uint8List?> pick(ImageSource source) => _read(
        () => picker.pickImage(
          source: source,
          maxWidth: 1600,
          maxHeight: 1600,
          requestFullMetadata: false,
        ),
      );
  @override
  Future<Uint8List?> recover() => _read(() async {
        final result = await picker.retrieveLostData();
        if (result.exception != null) throw result.exception!;
        final files = result.files;
        return files != null && files.length == 1 ? files.single : null;
      });
}

String uidToken(String uid) {
  if (uid.trim().isEmpty) throw ArgumentError();
  return utf8
      .encode(uid)
      .map((b) => b.toRadixString(16).padLeft(2, '0'))
      .join();
}

/// Only accepts an app-generated basename. Derive every parent from the owner,
/// never from a saved path, and disallow links in the managed directory tree.
class AvatarFiles {
  final Directory root;
  AvatarFiles(this.root);
  static final _valid = RegExp(r'^avatar_[0-9a-f]{32}\.jpg$');
  static bool valid(String file) => _valid.hasMatch(file);
  Directory directory(String uid, {bool create = false}) {
    final key = uidToken(uid);
    var d = root;
    for (final segment in [
      'profile_images',
      for (var i = 0; i < key.length; i += 100)
        'u_${key.substring(i, min(i + 100, key.length))}',
      'photos',
    ]) {
      d = Directory('${d.path}/$segment');
      final type = FileSystemEntity.typeSync(d.path, followLinks: false);
      if (type == FileSystemEntityType.notFound) {
        if (create) d.createSync();
      } else if (type != FileSystemEntityType.directory) {
        throw PictureIssue.storage;
      }
    }
    return d;
  }

  Future<Uint8List?> read(String uid, String? name) async {
    if (name == null || !valid(name)) return null;
    try {
      final file = File('${directory(uid).path}/$name');
      if (FileSystemEntity.typeSync(file.path, followLinks: false) !=
              FileSystemEntityType.file ||
          await file.length() > 2 * 1024 * 1024) {
        return null;
      }
      final data = await file.readAsBytes();
      return await _validJpeg(data) ? data : null;
    } catch (_) {
      return null;
    }
  }

  Future<String> stage(String uid, Uint8List bytes) async {
    final random = Random.secure();
    final token = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    final name = 'avatar_$token.jpg';
    final file = File('${directory(uid, create: true).path}/$name');
    await file.create(exclusive: true);
    try {
      await file.writeAsBytes(bytes, flush: true);
      if (await read(uid, name) == null) throw PictureIssue.invalid;
      return name;
    } catch (_) {
      try {
        await file.delete();
      } on FileSystemException {
        /* Retry on next sweep. */
      }
      rethrow;
    }
  }

  Future<bool> sweep(String uid, String? keep) async {
    try {
      final folder = directory(uid);
      if (!folder.existsSync()) return true;
      await for (final entry in folder.list(followLinks: false)) {
        final name = entry.uri.pathSegments.last;
        if (entry is File && valid(name) && name != keep) await entry.delete();
      }
      if (keep == null && await folder.list().isEmpty) await folder.delete();
      return true;
    } catch (_) {
      return false;
    }
  }
}

Future<bool> _validJpeg(Uint8List bytes) => Isolate.run(() {
      final decoder = img.JpegDecoder();
      final info = decoder.startDecode(bytes);
      return info != null &&
          info.width <= 512 &&
          info.height <= 512 &&
          decoder.decodeFrame(0) != null;
    });
