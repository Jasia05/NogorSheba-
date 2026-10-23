import 'package:flutter/foundation.dart';

/// যেকোনো জায়গা থেকে নাগরিকের ট্যাব বদলানো (যেমন রিপোর্ট জমার পর My Reports খোলা)।
class AppNavigation extends ChangeNotifier {
  static const myReportsTab = 4;

  int? _tabRequest;

  /// My Reports-এ হাইলাইট করার রিপোর্ট।
  String? highlightReportId;

  void showMyReport(String reportId) {
    highlightReportId = reportId;
    _tabRequest = myReportsTab;
    notifyListeners();
  }

  /// নোটিফিকেশন চাপলে যে রিপোর্টের বিবরণ খুলতে হবে (MainNavigationScreen খোলে)।
  String? pendingReportId;

  void openReport(String reportId) {
    pendingReportId = reportId;
    notifyListeners();
  }

  String? takeReportRequest() {
    final id = pendingReportId;
    pendingReportId = null;
    return id;
  }

  /// MainNavigationScreen একবার পড়ে নেয়।
  int? takeTabRequest() {
    final t = _tabRequest;
    _tabRequest = null;
    return t;
  }
}

final AppNavigation appNavigation = AppNavigation();
