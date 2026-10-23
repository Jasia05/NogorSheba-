import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../config/app_constants.dart';
import '../l10n/l10n.dart';
import '../services/photo_privacy.dart';
import '../config/app_theme.dart';

/// ক্যামেরা/ছবি সম্পাদনার স্ক্রিন দুই মোডেই গাঢ়।
const _dark = AppPalette.dark;

/// নম্বর প্লেট/মুখ হাতে ঝাপসা করা: টেনে বক্স আঁকুন বা ট্যাপ করুন। নিজে থেকে পাওয়া মুখ
/// তালাবদ্ধ (সরানো যায় না)। "Done" চাপলে সব জায়গার তালিকা ফেরত দেয়।
class BlurEditorScreen extends StatefulWidget {
  final String imagePath;
  final List<BlurRegion> initial;
  const BlurEditorScreen(
      {super.key, required this.imagePath, this.initial = const []});

  static Future<List<BlurRegion>?> open(BuildContext context,
          {required String imagePath, List<BlurRegion> initial = const []}) =>
      Navigator.of(context).push<List<BlurRegion>>(MaterialPageRoute(
          builder: (_) =>
              BlurEditorScreen(imagePath: imagePath, initial: initial)));

  @override
  State<BlurEditorScreen> createState() => _BlurEditorScreenState();
}

class _BlurEditorScreenState extends State<BlurEditorScreen> {
  late final List<BlurRegion> _regions = [...widget.initial];
  Offset? _dragStart, _dragNow; // 0..1
  double? _aspect;

  @override
  void initState() {
    super.initState();
    _readAspect();
  }

  Future<void> _readAspect() async {
    final buffer = await ui.ImmutableBuffer.fromFilePath(widget.imagePath);
    final d = await ui.ImageDescriptor.encoded(buffer);
    if (mounted) setState(() => _aspect = d.width / d.height);
    d.dispose();
    buffer.dispose();
  }

  Offset _norm(Offset local, Size size) => Offset(
      (local.dx / size.width).clamp(0.0, 1.0),
      (local.dy / size.height).clamp(0.0, 1.0));

  BlurRegion _fromDrag(Offset a, Offset b) => BlurRegion(min(a.dx, b.dx),
      min(a.dy, b.dy), (a.dx - b.dx).abs(), (a.dy - b.dy).abs());

  void _addAtTap(Offset p) {
    // বর্গাকার বক্স (ছবির অনুপাত অনুযায়ী উচ্চতা ঠিক করা)
    final w = kTapBlurSize, h = kTapBlurSize * (_aspect ?? 1);
    setState(() => _regions.add(BlurRegion((p.dx - w / 2).clamp(0.0, 1 - w),
        (p.dy - h / 2).clamp(0.0, 1 - h), w, h)));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final manual = _regions.where((r) => !r.auto).length;
    final faces = _regions.length - manual;
    // ক্যামেরা/ছবির স্ক্রিন: দুই মোডেই গাঢ়, বোতাম/লেখা গাঢ় থিমের স্টাইলে
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: systemBarsFor(Brightness.dark),
      child: Theme(
        data: darkTheme,
        child: Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            title: Text(l.blurTitle),
            backgroundColor: _dark.surface,
            actions: [
              IconButton(
                tooltip: l.blurUndo,
                onPressed: manual == 0
                    ? null
                    : () => setState(() => _regions
                        .removeAt(_regions.lastIndexWhere((r) => !r.auto))),
                icon: const Icon(Icons.undo_rounded),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(l.blurHint,
                    style: TextStyle(color: _dark.text, fontSize: 14)),
              ),
              Expanded(
                child: Center(
                  child: _aspect == null
                      ? const CircularProgressIndicator()
                      : AspectRatio(
                          aspectRatio: _aspect!,
                          child: LayoutBuilder(builder: (context, c) {
                            final size = c.biggest;
                            Rect px(BlurRegion r) => Rect.fromLTWH(
                                r.x * size.width,
                                r.y * size.height,
                                r.w * size.width,
                                r.h * size.height);
                            final drag = _dragStart != null && _dragNow != null
                                ? _fromDrag(_dragStart!, _dragNow!)
                                : null;
                            return GestureDetector(
                              onTapUp: (d) =>
                                  _addAtTap(_norm(d.localPosition, size)),
                              onPanStart: (d) => setState(() => _dragStart =
                                  _dragNow = _norm(d.localPosition, size)),
                              onPanUpdate: (d) => setState(() =>
                                  _dragNow = _norm(d.localPosition, size)),
                              onPanEnd: (_) => setState(() {
                                final r = drag;
                                if (r != null && r.w > 0.02 && r.h > 0.02) {
                                  _regions.add(r);
                                }
                                _dragStart = _dragNow = null;
                              }),
                              child: Stack(fit: StackFit.expand, children: [
                                Image.file(File(widget.imagePath),
                                    fit: BoxFit.fill),
                                // ঝাপসার আগাম দৃশ্য (সংরক্ষণে আরও জোরালো, অপরিবর্তনীয় মোজাইক)
                                for (final (i, r) in _regions.indexed) ...[
                                  Positioned.fromRect(
                                    rect: px(r.padded()),
                                    child: ClipRect(
                                      child: BackdropFilter(
                                        filter: ui.ImageFilter.blur(
                                            sigmaX: 14, sigmaY: 14),
                                        child: Container(
                                          decoration: BoxDecoration(
                                            border: Border.all(
                                                color: r.auto
                                                    ? _dark.caution
                                                    : _dark.primary,
                                                width: 2),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: px(r.padded()).left,
                                    top: px(r.padded()).top,
                                    child: r.auto
                                        ? Tooltip(
                                            message: l.blurFaceLocked,
                                            child: Icon(Icons.lock_rounded,
                                                color: _dark.caution, size: 22),
                                          )
                                        : IconButton(
                                            tooltip: l.blurRemove,
                                            visualDensity:
                                                VisualDensity.compact,
                                            style: IconButton.styleFrom(
                                                backgroundColor:
                                                    Colors.black54),
                                            icon: Icon(Icons.close_rounded,
                                                color: _dark.text, size: 20),
                                            onPressed: () => setState(
                                                () => _regions.removeAt(i)),
                                          ),
                                  ),
                                ],
                                if (drag != null)
                                  Positioned.fromRect(
                                    rect: px(drag),
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: _dark.primary
                                            .withValues(alpha: 0.2),
                                        border: Border.all(
                                            color: _dark.primary, width: 2),
                                      ),
                                    ),
                                  ),
                              ]),
                            );
                          }),
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Expanded(
                    child: Text(l.blurCounts(num0(faces), num0(manual)),
                        style: TextStyle(color: _dark.textMuted, fontSize: 13)),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context, _regions),
                    icon: const Icon(Icons.check_rounded),
                    label: Text(l.blurDone),
                    style: ElevatedButton.styleFrom(
                        minimumSize: const Size(120, 48),
                        backgroundColor: _dark.primary,
                        foregroundColor: _dark.onPrimary),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
