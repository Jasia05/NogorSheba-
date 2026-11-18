import 'package:flutter/material.dart';

import '../config/app_theme.dart';
import '../l10n/l10n.dart';
import '../services/backend_connection.dart';
import 'ui/ui.dart';

/// সার্ভারে যুক্ত না হলে: কারণ (ইন্টারনেট নেই / সেটআপ নেই / সার্ভার), "আবার চেষ্টা
/// করুন" বোতাম, আর চাইলে কারিগরি বিবরণ। যুক্ত থাকলে কিছুই দেখায় না।
class BackendStatusBanner extends StatefulWidget {
  final BackendConnection? connection;
  const BackendStatusBanner({super.key, this.connection});

  @override
  State<BackendStatusBanner> createState() => _BackendStatusBannerState();
}

class _BackendStatusBannerState extends State<BackendStatusBanner> {
  bool _showDetails = false;

  BackendConnection get _c => widget.connection ?? backendConnection;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) {
        final c = _c;
        if (c.connected || (c.problem == null && !c.connecting)) {
          return const SizedBox.shrink();
        }
        final text = Theme.of(context).textTheme;
        final color = c.connecting ? pal.inProgress : pal.urgent;
        final icon = c.connecting
            ? Icons.cloud_sync_rounded
            : switch (c.problem!) {
                BackendProblem.noInternet => Icons.wifi_off_rounded,
                BackendProblem.notConfigured => Icons.settings_suggest_rounded,
                BackendProblem.server => Icons.cloud_off_rounded,
              };
        return Container(
          margin: const EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, Space.md),
          padding: const EdgeInsets.all(Space.md),
          decoration: BoxDecoration(
            color: pal.tint(color),
            borderRadius: Radii.mdAll,
            border: Border.all(color: color.withValues(alpha: 0.6)),
          ),
          child: Semantics(
            liveRegion: true,
            container: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(icon, color: color),
                  const SizedBox(width: Space.sm),
                  Expanded(
                      child: Text(c.message,
                          style: text.bodyMedium?.copyWith(color: pal.text))),
                ]),
                if (!c.connecting) ...[
                  const SizedBox(height: Space.sm),
                  Wrap(
                    spacing: Space.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      AppButton.secondary(
                          label: tr.tryAgain,
                          icon: Icons.refresh_rounded,
                          expand: false,
                          onPressed: c.connect),
                      if (c.detail != null)
                        TextButton(
                          onPressed: () =>
                              setState(() => _showDetails = !_showDetails),
                          child: Text(tr.technicalDetails),
                        ),
                    ],
                  ),
                  if (_showDetails && c.detail != null)
                    SelectableText(c.detail!, style: text.labelSmall),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
