import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/config/network_config.dart';

/// Flutter এটি এই ফোল্ডারের প্রতিটি টেস্টের আগে চালায়।
/// টেস্ট কখনো নেটওয়ার্কে যায় না: ম্যাপ টাইল ও OSM/OSRM কল বন্ধ, আর কোনো কোড তবুও
/// HTTP চেষ্টা করলে (flutter_test-এর নীরব নকল 400-এর বদলে) স্পষ্ট error-এ টেস্ট ব্যর্থ হয়।
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AppNetwork.enabled = false;
  // binding নিজের নকল HTTP বসায়; তার পরে আমাদেরটা বসালে সেটাই কার্যকর থাকে
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = _NoNetwork();
  await testMain();
}

class _NoNetwork extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw StateError('Tests must not use the network — guard the call with '
          'AppNetwork.enabled (lib/config/network_config.dart).');
}
