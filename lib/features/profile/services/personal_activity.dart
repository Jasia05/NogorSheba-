import '../../../models/hazard_model.dart';
import '../../../state/demo_data.dart';

/// Aggregate the current device snapshot. A confirmation does not transfer ownership.
class PersonalActivity {
  int authored = 0,
      pending = 0,
      inProgress = 0,
      repaired = 0,
      supported = 0,
      witnessed = 0,
      waiting = 0,
      failed = 0,
      accepted = 0,
      assessed = 0,
      confirmed = 0;
  PersonalActivity(String uid, Iterable<HazardReport> reports) {
    if (uid.trim().isEmpty) return;
    final seen = <String>{};
    for (final r in reports) {
      if (!r.isUserSubmitted ||
          isDemoReport(r) ||
          r.id.trim().isEmpty ||
          !seen.add(r.id)) {
        continue;
      }
      if (r.reporterId != uid) {
        if (r.confirmedBy.contains(uid)) supported++;
        if (r.witnessUids.contains(uid)) witnessed++;
        continue;
      }
      authored++;
      switch (r.status) {
        case ComplaintStatus.pending:
          pending++;
        case ComplaintStatus.inProgress:
          inProgress++;
        case ComplaintStatus.repaired:
          repaired++;
          if (r.fixVerdict == 'confirmed') confirmed++;
      }
      if (r.syncStatus == SyncStatus.failed) {
        failed++;
      } else if (r.syncStatus == SyncStatus.pending || r.hasPendingChanges) {
        waiting++;
      }
      if (r.acceptedAt != null ||
          r.history.any((e) => e.kind == StatusEvent.accepted)) {
        accepted++;
      }
      if ((r.aiConfidence ?? 0) > 0) assessed++;
    }
  }
}
