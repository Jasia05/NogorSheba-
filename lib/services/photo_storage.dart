import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

import '../config/app_constants.dart';

/// সব হ্যাজার্ড ছবি অ্যাপের documents/hazard_photos ফোল্ডারে
/// (cache নয়, তাই সিস্টেম cache পরিষ্কার করলেও মুছে যায় না)।
Future<Directory> hazardPhotoDirectory() async {
  final docs = await getApplicationDocumentsDirectory();
  final dir = Directory('${docs.path}/hazard_photos');
  await dir.create(recursive: true);
  return dir;
}

/// আগে থেকে এনকোড করা JPEG (যেমন ড্যাশক্যাম ফ্রেম) সংরক্ষণ।
Future<String> saveHazardPhoto(String name, Uint8List jpegBytes) async {
  final file = File('${(await hazardPhotoDirectory()).path}/$name.jpg');
  await file.writeAsBytes(jpegBytes, flush: true);
  return file.path;
}

/// image_picker-এর temp ফাইলকে স্থায়ী ফোল্ডারে আনা: EXIF ঘোরানো প্রয়োগ,
/// লম্বা দিক ≤ kPhotoMaxSide, JPEG quality kPhotoJpegQuality (আলাদা isolate-এ)।
/// ফাইলটি আগে থেকেই ফোল্ডারে থাকলে যেমন আছে তেমন ফেরত।
Future<String> storeHazardPhotoFile(String sourcePath, String name) async {
  final dir = await hazardPhotoDirectory();
  if (sourcePath.startsWith('${dir.path}/')) return sourcePath;
  final bytes = await File(sourcePath).readAsBytes();
  return saveHazardPhoto(name, await compressPhotoInBackground(bytes));
}

/// [compressPhoto] আলাদা isolate-এ। এটা অবশ্যই top-level ফাংশন থেকে ডাকতে হবে:
/// কোনো State-এর মেথডের ভেতরে `Isolate.run(() => …)` লিখলে closure-এর সাথে State
/// (ও তার Completer) চলে যায় এবং "object is unsendable" error হয়।
Future<Uint8List> compressPhotoInBackground(Uint8List bytes) =>
    Isolate.run(() => compressPhoto(bytes));

Uint8List compressPhoto(
  Uint8List bytes, {
  int maxSide = kPhotoMaxSide,
  int quality = kPhotoJpegQuality,
}) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw const FormatException('Unsupported image');
  var image = img.bakeOrientation(decoded);
  final longSide = max(image.width, image.height);
  if (longSide > maxSide) {
    image = image.width >= image.height
        ? img.copyResize(image, width: maxSide)
        : img.copyResize(image, height: maxSide);
  }
  return img.encodeJpg(image, quality: quality);
}

/// Firestore blob-এর সীমার (kPhotoBlobMaxBytes) মধ্যে আনা: দরকার হলে ধাপে ধাপে
/// ছোট ও কম quality-তে আবার এনকোড (আলাদা isolate-এ)।
Future<Uint8List> shrinkPhotoForUpload(Uint8List jpeg) async {
  if (jpeg.length <= kPhotoBlobMaxBytes) return jpeg;
  return Isolate.run(() {
    for (final (side, quality) in const [(1280, 70), (1024, 65), (800, 60)]) {
      final out = compressPhoto(jpeg, maxSide: side, quality: quality);
      if (out.length <= kPhotoBlobMaxBytes) return out;
    }
    return compressPhoto(jpeg, maxSide: 640, quality: 50);
  });
}
