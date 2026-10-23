import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// অ্যাপের রঙের টোকেন (হার্ডকোড রঙের বদলে)। দুই মোডেই একই অর্থ:
/// danger = Pending/গুরুতর, warning = গৃহীত/চলমান, success = মেরামত।
/// লেখার রঙগুলো নিজের পটভূমিতে WCAG AA (≥ 4.5:1) — test/theme_test.dart যাচাই করে।
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.brightness,
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.text,
    required this.textMuted,
    required this.outline,
    required this.primary,
    required this.onPrimary,
    required this.primaryStrong,
    required this.danger,
    required this.warning,
    required this.caution,
    required this.success,
    required this.info,
    required this.accent,
  });

  final Brightness brightness;

  /// পাতার পটভূমি, কার্ড/বার, কার্ডের ভেতরের গভীর অংশ।
  final Color bg, surface, surfaceAlt;

  /// প্রধান লেখা, গৌণ লেখা, সীমারেখা/বিভাজক/নিষ্ক্রিয়।
  final Color text, textMuted, outline;

  /// প্রধান রঙ (বোতাম, লিংক), তার উপরের লেখা, গাঢ় প্রধান (বড় বোতাম)।
  final Color primary, onPrimary, primaryStrong;

  /// অর্থবহ রঙ — লেখা হিসেবেও পড়ার মতো।
  final Color danger, warning, caution, success, info, accent;

  /// রঙিন জমিনের (লাল সতর্কতা কার্ড, সবুজ ব্যাজ, ব্যানার) উপরের লেখা — দুই মোডেই সাদা।
  Color get onStrong => Colors.white;

  /// কার্ড/চিপের হালকা রঙিন পটভূমি।
  Color tint(Color c, [double alpha = 0.12]) => c.withValues(alpha: alpha);

  bool get isDark => brightness == Brightness.dark;

  /// গাঢ় রঙিন জমিন (সাদা লেখাসহ, দুই মোডেই ≥ 4.5:1): সতর্কতা কার্ড, ব্যাজ, ব্যানার।
  static const strongDanger = Color(0xFFC62828),
      strongWarning = Color(0xFFB45309),
      strongSuccess = Color(0xFF2E7D32),
      strongInfo = Color(0xFF1E3A8A),
      strongOffline = Color(0xFF7C2D12);

  static const dark = AppPalette(
    brightness: Brightness.dark,
    bg: Color(0xFF0F172A),
    surface: Color(0xFF1E293B),
    surfaceAlt: Color(0xFF0B1222),
    text: Color(0xFFFFFFFF),
    textMuted: Color(0xFFCBD5E1),
    outline: Color(0x33FFFFFF),
    primary: Color(0xFF22D3EE),
    onPrimary: Color(0xFF042F36),
    primaryStrong: Color(0xFF0E7490),
    danger: Color(0xFFFF8A8A),
    warning: Color(0xFFFFA94D),
    caution: Color(0xFFFFD43B),
    success: Color(0xFF51CF66),
    info: Color(0xFF4DABF7),
    accent: Color(0xFFDA77F2),
  );

  static const light = AppPalette(
    brightness: Brightness.light,
    bg: Color(0xFFF4F6FA),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFE9EEF5),
    text: Color(0xFF0F172A),
    textMuted: Color(0xFF475569),
    outline: Color(0x1F0F172A),
    primary: Color(0xFF0E7490),
    onPrimary: Color(0xFFFFFFFF),
    primaryStrong: Color(0xFF0E7490),
    danger: Color(0xFFB71C1C),
    warning: Color(0xFFA04A07),
    caution: Color(0xFF8A5A00),
    success: Color(0xFF2B6E2F),
    info: Color(0xFF0B63A8),
    accent: Color(0xFF8E24AA),
  );

  static AppPalette of(Brightness b) => b == Brightness.dark ? dark : light;

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(AppPalette? other, double t) =>
      t < 0.5 ? this : (other ?? this);
}

/// বর্তমান থিমের রঙ — main.dart থিম বদলালে হালনাগাদ করে এবং পুরো UI আবার আঁকে।
AppPalette pal = AppPalette.dark;

/// এক মোডের পূর্ণ Material 3 থিম (সব স্ক্রিন, ডায়ালগ, শিট, বোতাম)।
ThemeData buildTheme(Brightness brightness) {
  final p = AppPalette.of(brightness);
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF06B6D4),
    brightness: brightness,
  ).copyWith(
    primary: p.primary,
    onPrimary: p.onPrimary,
    surface: p.surface,
    onSurface: p.text,
    onSurfaceVariant: p.textMuted,
    surfaceContainerLowest: p.bg,
    surfaceContainer: p.surface,
    surfaceContainerHigh: p.surface,
    outline: p.textMuted,
    outlineVariant: p.outline,
    error: p.danger,
  );
  final overlay = systemBarsFor(brightness);
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.bg,
    canvasColor: p.bg,
    dividerColor: p.outline,
    extensions: [p],
    appBarTheme: AppBarTheme(
      backgroundColor: p.surface,
      foregroundColor: p.text,
      surfaceTintColor: Colors.transparent,
      systemOverlayStyle: overlay,
    ),
    cardTheme:
        CardThemeData(color: p.surface, surfaceTintColor: Colors.transparent),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      titleTextStyle:
          TextStyle(color: p.text, fontSize: 20, fontWeight: FontWeight.bold),
      contentTextStyle: TextStyle(color: p.textMuted, fontSize: 15),
    ),
    bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.bg, surfaceTintColor: Colors.transparent),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: p.surface,
      selectedItemColor: p.primary,
      unselectedItemColor: p.textMuted,
      type: BottomNavigationBarType.fixed,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: brightness == Brightness.dark
          ? const Color(0xFFE2E8F0)
          : const Color(0xFF1E293B),
      contentTextStyle: TextStyle(
          color: brightness == Brightness.dark
              ? const Color(0xFF0F172A)
              : Colors.white,
          fontSize: 15),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      labelStyle: TextStyle(color: p.textMuted),
      hintStyle: TextStyle(color: p.textMuted),
    ),
    listTileTheme: ListTileThemeData(textColor: p.text, iconColor: p.textMuted),
    iconTheme: IconThemeData(color: p.text),
  );
}

final ThemeData lightTheme = buildTheme(Brightness.light);
final ThemeData darkTheme = buildTheme(Brightness.dark);

/// আগের নাম (টেস্ট ও পুরোনো কোড) — গাঢ় থিম।
ThemeData get appTheme => darkTheme;

extension AppPaletteContext on BuildContext {
  /// এই জায়গার থিমের রঙ (ক্যামেরা স্ক্রিনে সবসময় গাঢ়)।
  AppPalette get palette => Theme.of(this).extension<AppPalette>() ?? pal;
}

/// severity ১–৫-এর রঙ (থিম অনুযায়ী): ৪–৫ লাল, ৩ কমলা, ১–২ হলুদাভ; ০ = রেটিং নেই।
Color severityColor(int severity) => severity >= 4
    ? pal.danger
    : severity == 3
        ? pal.warning
        : severity >= 1
            ? pal.caution
            : pal.textMuted;

/// স্ট্যাটাস বার ও নেভিগেশন বারের আইকন — পটভূমির উল্টো রঙে, যাতে দুই মোডেই পড়া যায়।
SystemUiOverlayStyle systemBarsFor(Brightness brightness) {
  final p = AppPalette.of(brightness);
  return brightness == Brightness.dark
      ? SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: p.bg,
          systemNavigationBarIconBrightness: Brightness.light)
      : SystemUiOverlayStyle.dark.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: p.bg,
          systemNavigationBarIconBrightness: Brightness.dark);
}
