import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../config/app_constants.dart';
import '../config/app_theme.dart';
import '../state/user_profile.dart';
import '../widgets/brand_logo.dart';

/// পরিচিতি (নির্দেশনা), ব্যবহারকারীর বাছাই করা ভাষায়।
/// নাগরিক: অ্যাপ কী করে, রিপোর্ট কীভাবে, ড্যাশক্যাম শুধু সতর্ক করে, গোপনীয়তা ও সম্মতি।
/// Officer: যাচাই, গ্রহণ, প্রমাণসহ মেরামত, ভুল রিপোর্ট ও গোপনীয়তা।
class OnboardingScreen extends StatefulWidget {
  /// Officer-দের আলাদা নির্দেশনা।
  final bool officer;

  /// সেটিংস থেকে "নির্দেশনা আবার দেখুন": সম্মতি লাগে না, শেষে ফিরে যায়।
  final bool review;

  const OnboardingScreen(
      {super.key, this.officer = false, this.review = false});

  static Future<void> openReview(BuildContext context,
          {required bool officer}) =>
      Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => OnboardingScreen(officer: officer, review: true)));

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pages = PageController();
  int _page = 0;
  bool _agreed = false;
  bool _showConsentError = false; // টিক না দিয়ে "শুরু করুন" চাপা হয়েছে

  static const _count = 4;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _go(int page) => _pages.animateToPage(page,
      duration: const Duration(milliseconds: 250), curve: Curves.easeOut);

  void _next() {
    if (_page < _count - 1) return _go(_page + 1);
    if (widget.review) {
      Navigator.of(context).pop();
      return;
    }
    if (!_agreed) {
      // বোতামের উপরে snackbar নয় — চেকবক্সের নিচেই স্পষ্ট বার্তা
      setState(() => _showConsentError = true);
      return;
    }
    profileController.completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final pages = widget.officer
        ? [
            (
              Icons.list_alt_rounded,
              pal.primary,
              l.offPage1Title,
              l.offPage1Body
            ),
            (
              Icons.fact_check_rounded,
              pal.warning,
              l.offPage2Title,
              l.offPage2Body
            ),
            (
              Icons.build_circle_rounded,
              pal.success,
              l.offPage3Title,
              l.offPage3Body(num0(kRepairProofMaxDistanceMeters.round()))
            ),
            (
              Icons.report_off_rounded,
              pal.danger,
              l.offPage4Title,
              l.offPage4Body
            ),
          ]
        : [
            (
              Icons.add_road_rounded,
              pal.primary,
              l.obPage1Title,
              l.obPage1Body
            ),
            (
              Icons.add_a_photo_rounded,
              pal.warning,
              l.obPage2Title,
              l.obPage2Body
            ),
            (Icons.videocam_rounded, pal.danger, l.obPage3Title, l.obPage3Body),
            (
              Icons.privacy_tip_rounded,
              pal.success,
              l.obPage4Title,
              l.obPage4Body
            ),
          ];
    final last = _page == _count - 1;
    final needsConsent = last && !widget.review;
    return Scaffold(
      appBar:
          widget.review ? AppBar(title: Text(l.viewInstructionsAgain)) : null,
      body: SafeArea(
        child: Column(children: [
          if (!widget.review)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    const BrandLogo(size: 32),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(l.appTitle,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              color: pal.text,
                              fontSize: 20,
                              fontWeight: FontWeight.bold)),
                    ),
                  ]),
                  // প্রথম পাতায়: ভুল ভাষা বেছে থাকলে ফিরে যাওয়া (দুই ভাষাতেই লেখা)
                  if (_page == 0)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: profileController.backToLanguage,
                        icon: const Icon(Icons.translate_rounded, size: 18),
                        label: Text(l.changeLanguageLink,
                            textAlign: TextAlign.end),
                        style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48)),
                      ),
                    ),
                ],
              ),
            ),
          Expanded(
            child: PageView(
              controller: _pages,
              onPageChanged: (p) => setState(() => _page = p),
              children: [
                for (final (icon, color, title, body) in pages)
                  ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 16),
                      Icon(icon, size: 72, color: color),
                      const SizedBox(height: 20),
                      Text(title,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: pal.text,
                              fontSize: 24,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      Text(body,
                          style: TextStyle(
                              color: pal.text, fontSize: 16, height: 1.45)),
                    ],
                  ),
              ],
            ),
          ),
          Semantics(
            label: l.obPageOf(num0(_page + 1), num0(_count)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _count; i++)
                  Container(
                    width: i == _page ? 22 : 8,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: i == _page ? pal.primary : pal.textMuted,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
          ),
          // শেষ পাতায় সম্মতি বোতামের ঠিক উপরে (সবসময় দেখা যায়)
          if (needsConsent)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                CheckboxListTile(
                  value: _agreed,
                  onChanged: (v) => setState(() => _agreed = v ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(widget.officer ? l.offConsent : l.obConsent,
                      style: TextStyle(
                          color: pal.text,
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                ),
                if (_showConsentError && !_agreed)
                  Semantics(
                    liveRegion: true,
                    child: Text(l.obConsentNeeded,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: pal.warning,
                            fontSize: 15,
                            fontWeight: FontWeight.bold)),
                  ),
              ]),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              if (_page > 0)
                Flexible(
                  child: TextButton(
                    onPressed: () => _go(_page - 1),
                    style:
                        TextButton.styleFrom(minimumSize: const Size(88, 52)),
                    child: Text(l.obBack),
                  ),
                ),
              const Spacer(),
              Flexible(
                flex: 3,
                child: ElevatedButton(
                  onPressed: _next,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(140, 52),
                    backgroundColor:
                        needsConsent && !_agreed ? pal.outline : pal.primary,
                    foregroundColor:
                        needsConsent && !_agreed ? pal.text : pal.onPrimary,
                  ),
                  child: Text(
                      last ? (widget.review ? l.done : l.obStart) : l.obNext,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
