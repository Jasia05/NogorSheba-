import '../features/offline/widgets/freshness.dart';
import 'package:flutter/material.dart';

import '../config/network_config.dart';
import '../l10n/l10n.dart';
import '../models/hazard_model.dart';
import '../services/sync_service.dart';
import '../config/app_theme.dart';

String _lastSyncText(SyncService sync) =>
    lastSuccess(tr, sync.lastSyncAt, sync.clock());

/// Pending/synced সংখ্যা, শেষ sync-এর সময় ও "Sync now" বাটন।
class SyncStatusPanel extends StatelessWidget {
  const SyncStatusPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final sync = syncService;
    if (sync == null) {
      return Text(l.syncUnavailable,
          style: TextStyle(color: pal.textMuted, fontSize: 13));
    }
    return ListenableBuilder(
      listenable: sync,
      builder: (context, _) {
        final failed = sync.failedCount;
        return Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  [
                    l.syncCounts(
                        num0(sync.pendingCount), num0(sync.syncedCount)),
                    if (failed > 0) l.syncFailedCount(num0(failed)),
                  ].join(' · '),
                  style: TextStyle(
                      color: failed > 0 ? pal.warning : pal.textMuted,
                      fontSize: 13),
                ),
                Freshness(sync),
                if (sync.lastError != null)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 260),
                    child: Text(sync.lastError!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: pal.warning, fontSize: 12)),
                  ),
              ],
            ),
            ElevatedButton.icon(
              onPressed: sync.isSyncing || !sync.isOnline
                  ? null
                  : () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final ok = await sync.syncNow();
                      messenger.showSnackBar(SnackBar(
                        content: Text(ok
                            ? l.syncComplete
                            : sync.lastError ?? l.syncFailedRetry),
                      ));
                    },
              icon: sync.isSyncing
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync),
              label: Text(l.syncNow),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(48, 48),
                backgroundColor: pal.primary,
                foregroundColor: pal.onPrimary,
              ),
            ),
          ],
        );
      },
    );
  }
}

/// App bar-এর জন্য ছোট sync বাটন (pending সংখ্যার badge সহ)।
class SyncNowIconButton extends StatelessWidget {
  const SyncNowIconButton({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final sync = syncService;
    if (sync == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: sync,
      builder: (context, _) => IconButton(
        tooltip: sync.isOnline
            ? l.syncNowPending(num0(sync.pendingCount))
            : l.syncOfflinePending(num0(sync.pendingCount)),
        onPressed: sync.isSyncing || !sync.isOnline ? null : sync.syncNow,
        icon: Badge(
          isLabelVisible: sync.pendingCount > 0,
          label: Text(num0(sync.pendingCount)),
          child: Icon(sync.isSyncing
              ? Icons.cloud_sync_rounded
              : sync.isOnline
                  ? Icons.cloud_done_rounded
                  : Icons.cloud_off_rounded),
        ),
      ),
    );
  }
}

/// একটি রিপোর্টের sync অবস্থার আইকন।
class SyncStatusIcon extends StatelessWidget {
  final HazardReport report;
  const SyncStatusIcon({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final (icon, color, tip) = switch (report.syncStatus) {
      SyncStatus.synced => (Icons.cloud_done, pal.success, l.syncStatusSynced),
      SyncStatus.failed => (Icons.cloud_off, pal.danger, l.syncFailedRetry),
      SyncStatus.pending => (
          Icons.cloud_upload_outlined,
          pal.caution,
          l.syncStatusWaiting
        ),
    };
    return Tooltip(
        message: tip,
        child:
            Semantics(label: tip, child: Icon(icon, size: 18, color: color)));
  }
}

/// অফলাইন/বাকি থাকলে নিচে একটি স্পষ্ট ব্যানার: "Offline — N reports waiting to send"
/// ও শেষ sync-এর সময়। সব পাঠানো ও অনলাইন হলে কিছু দেখায় না।
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final sync = syncService;
    if (sync == null) return const SizedBox.shrink();
    return ListenableBuilder(
      listenable: sync,
      builder: (context, _) {
        final l = context.l10n;
        final n = sync.pendingCount;
        if (sync.isOnline &&
            n == 0 &&
            sync.lastError == null &&
            !sync.restored) {
          return const SizedBox.shrink();
        }
        final offline = !sync.isOnline;
        final text = !AppNetwork.enabled
            ? l.offDisabled
            : sync.unreachable
                ? l.offRemote
                : sync.lastError != null && !offline
                    ? l.offFailed
                    : sync.restored && n == 0
                        ? l.offBack
                        : offline
                            ? l.bannerOffline(n, num0(n))
                            : sync.isSyncing
                                ? l.bannerSending(num0(n))
                                : l.bannerWaiting(n, num0(n));
        return Semantics(
          liveRegion: true,
          child: Material(
            color: offline ? AppPalette.strongOffline : AppPalette.strongInfo,
            child: SafeArea(
              top: false,
              bottom: false,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(children: [
                  Icon(
                      offline
                          ? Icons.cloud_off_rounded
                          : Icons.cloud_upload_rounded,
                      color: pal.onStrong,
                      size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(text,
                            style: TextStyle(
                                color: pal.onStrong,
                                fontSize: 14,
                                fontWeight: FontWeight.bold)),
                        Text(_lastSyncText(sync),
                            style:
                                TextStyle(color: pal.onStrong, fontSize: 12)),
                      ],
                    ),
                  ),
                ]),
              ),
            ),
          ),
        );
      },
    );
  }
}
