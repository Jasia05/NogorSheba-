import 'package:flutter/material.dart';

/// নগরসেবার লোগো (স্বচ্ছ পটভূমির পিন) — হালকা ও গাঢ় দুই থিমেই পরিষ্কার দেখায়।
/// ছবিটি assets/branding/logo.png থেকে tools/make_brand_assets.py দিয়ে তৈরি।
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.size = 72});

  static const asset = 'assets/branding/logo_mark.png';

  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      // উৎস ছবি বড় (711px): ছোট করার সময় মসৃণ ও ধারালো রাখতে
      filterQuality: FilterQuality.medium,
      // পাশে সবসময় অ্যাপের নাম লেখা থাকে, তাই স্ক্রিন রিডার দুবার পড়বে না
      excludeFromSemantics: true,
    );
  }
}
