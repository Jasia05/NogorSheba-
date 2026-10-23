import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Perceptual hash (dHash, 64 bit) — একই বা প্রায় একই ছবি (আবার তোলা স্ক্রিনশট,
/// রিসাইজ, হালকা কম্প্রেশন) একই/কাছাকাছি hash দেয়।
///
/// ছবিকে 9×8 ধূসর করে প্রতিটি সারিতে পাশাপাশি পিক্সেল তুলনা: বাঁ > ডান হলে 1।
/// ফলাফল 16-অক্ষরের hex।
String dHashJpeg(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw const FormatException('Unsupported image');
  final small = img.copyResize(img.bakeOrientation(decoded),
      width: 9, height: 8, interpolation: img.Interpolation.average);
  var hash = BigInt.zero;
  for (var y = 0; y < 8; y++) {
    for (var x = 0; x < 8; x++) {
      final left = img.getLuminance(small.getPixel(x, y));
      final right = img.getLuminance(small.getPixel(x + 1, y));
      hash = (hash << 1) | (left > right ? BigInt.one : BigInt.zero);
    }
  }
  return hash.toRadixString(16).padLeft(16, '0');
}

/// [dHashJpeg] আলাদা isolate-এ (top-level, তাই কোনো State ধরে না)।
Future<String> dHashInBackground(Uint8List bytes) =>
    Isolate.run(() => dHashJpeg(bytes));

/// দুটি hash-এ কয়টি বিট আলাদা (0 = হুবহু একই)।
int hammingDistance(String a, String b) {
  var x = BigInt.parse(a, radix: 16) ^ BigInt.parse(b, radix: 16);
  var count = 0;
  while (x > BigInt.zero) {
    if (x & BigInt.one == BigInt.one) count++;
    x >>= 1;
  }
  return count;
}

/// সার্ভারে খোঁজার জন্য hash-কে ৪টি ১৬-বিটের অংশে ভাগ ("0:ab12", "1:…")।
/// ≤ ৩ বিট আলাদা দুটি hash-এ অন্তত একটি অংশ হুবহু মিলবে, তাই Firestore-এর
/// `array-contains-any` দিয়ে প্রার্থী খুঁজে তারপর পুরো দূরত্ব যাচাই করা যায়।
List<String> hashBands(String hash) => [
      for (var i = 0; i < 4; i++) '$i:${hash.substring(i * 4, i * 4 + 4)}',
    ];
