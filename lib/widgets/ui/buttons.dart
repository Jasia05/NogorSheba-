import 'package:flutter/material.dart';

import '../../config/design_tokens.dart';

/// প্রধান ও গৌণ বোতাম — সবসময় লেখাসহ (শুধু আইকন নয়), অন্তত ৪৮dp উঁচু।
///
/// [AppButton.primary]: পাতার মূল কাজ (জমা দিন, রিপোর্ট)।
/// [AppButton.secondary]: বিকল্প কাজ (আবার ছবি তুলুন, বাতিল)।
class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// পুরো প্রস্থ জুড়ে (ডিফল্ট) নাকি লেখার মাপে।
  final bool expand;

  /// ৫৬dp উঁচু বড় বোতাম (পাতার নিচের স্থায়ী "জমা দিন" ইত্যাদি)।
  final bool large;

  /// কাজ চলছে: ঘূর্ণায়মান চিহ্ন দেখায় ও চাপা যায় না।
  final bool loading;

  final bool _primary;

  const AppButton.primary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = true,
    this.large = false,
    this.loading = false,
  }) : _primary = true;

  const AppButton.secondary({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = true,
    this.large = false,
    this.loading = false,
  }) : _primary = false;

  @override
  Widget build(BuildContext context) {
    final height = large ? Sizes.largeButton : Sizes.minTap;
    final style = ButtonStyle(
      minimumSize: WidgetStatePropertyAll(
          Size(expand ? double.infinity : Sizes.minTap, height)),
      padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: Space.xl, vertical: Space.sm)),
      textStyle: WidgetStatePropertyAll(TextStyle(
          fontFamily: kFontFamily,
          fontSize: large ? TypeScale.title : TypeScale.label,
          fontWeight: FontWeight.w600)),
    );
    final child = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          const SizedBox.square(
              dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
        else if (icon != null)
          Icon(icon, size: large ? 24 : 22),
        if (loading || icon != null) const SizedBox(width: Space.sm),
        Flexible(
          child: Text(label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
        ),
      ],
    );
    final pressed = loading ? null : onPressed;
    return _primary
        ? FilledButton(onPressed: pressed, style: style, child: child)
        : OutlinedButton(onPressed: pressed, style: style, child: child);
  }
}
