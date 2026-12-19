import 'dart:async';
import 'package:flutter/material.dart';
import '../../../config/network_config.dart';
import '../../../services/sync_service.dart';
import '../../../l10n/l10n.dart';

String lastSuccess(AppLocalizations l, DateTime? last, DateTime now) {
  if (last == null || last.isAfter(now)) return l.offNever;
  final age = now.difference(last);
  final relative = age.inMinutes < 1
      ? l.offJust
      : age.inHours < 1
          ? '${num0(age.inMinutes)} ${l.offMin}'
          : age.inDays < 1
              ? '${num0(age.inHours)} ${l.offHour}'
              : '${num0(age.inDays)} ${l.offDays}';
  return '${l.syncLastSync(relative)} · ${dateFmt('dd MMM yyyy, HH:mm').format(last.toLocal())}';
}

class Freshness extends StatefulWidget {
  final SyncService? sync;
  const Freshness(this.sync, {super.key});
  @override
  State<Freshness> createState() => _FreshnessState();
}

class _FreshnessState extends State<Freshness> {
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sync = widget.sync;
    final l = context.l10n;
    return ListenableBuilder(
        listenable: Listenable.merge([AppNetwork.setting, sync]),
        builder: (context, _) {
          final now = sync?.clock() ?? DateTime.now();
          final last = sync?.lastSyncAt;
          final offline = sync?.isOnline != true;
          final status = [
            if (!AppNetwork.enabled)
              l.offDisabled
            else if (sync == null)
              l.syncUnavailable
            else if (offline)
              l.syncOffline
            else if (sync.restored)
              l.offBack
            else
              l.offLink,
            if (sync?.isSyncing == true)
              l.offRunning
            else if (sync?.lastError != null)
              sync!.unreachable ? l.offRemote : l.offFailed,
            if ((sync?.pendingCount ?? 0) > 0) l.offWaiting,
            if (offline ||
                last == null ||
                sync?.lastError != null ||
                now.difference(last) >= const Duration(hours: 24))
              l.offOld,
          ];
          return Text('${status.join(" · ")}\n${lastSuccess(l, last, now)}',
              style: Theme.of(context).textTheme.bodySmall);
        });
  }
}
