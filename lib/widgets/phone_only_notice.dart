import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../l10n/l10n.dart';
import 'ui/ui.dart';

/// ডেস্কটপে ফোন-নির্ভর ফিচারের জায়গায়: কেন নেই, আর এখানে কী করা যায়।
class PhoneOnlyNotice extends StatelessWidget {
  final IconData icon;

  /// কোন ফিচার ও কেন ফোন লাগে।
  final String message;

  const PhoneOnlyNotice({super.key, required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: EmptyState(
              icon: icon,
              title: tr.phoneOnlyTitle,
              message: '$message\n\n${tr.phoneOnlyWhatWorks}',
            ),
          ),
        ),
      ),
    );
  }
}

/// ছোট আকারে (কার্ড/শিটের ভেতরে): ফোন আইকন + এক লাইনের ব্যাখ্যা।
class PhoneOnlyNote extends StatelessWidget {
  final String message;
  const PhoneOnlyNote(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(Space.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.phone_iphone_rounded, color: pal.textMuted),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text(message,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: pal.textMuted)),
          ),
        ],
      ),
    );
  }
}
