import 'package:flutter/material.dart';

import '../models/hazard_model.dart';
import '../models/user_role.dart';
import '../state/app_navigation.dart';
import '../state/auth_controller.dart';
import '../state/hazard_store.dart';
import '../widgets/complaint_widgets.dart';
import '../widgets/sync_widgets.dart';
import 'report_details_screen.dart';
import '../widgets/accountability_widgets.dart';
import '../l10n/l10n.dart';
import '../config/app_theme.dart';

/// Citizen-এর নিজের জমা দেওয়া রিপোর্ট, অফলাইন সিঙ্ক এবং মেরামত স্ট্যাটাস ট্র্যাকিং।
class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  String _query = '';
  ComplaintStatus? _statusFilter;

  @override
  Widget build(BuildContext context) {
    final userId = authController.currentUser?.id ?? '';

    return Scaffold(
      appBar: AppBar(
        title: Text(tr.myReportsTitle),
        actions: [
          IconButton(
            tooltip: tr.logOut,
            icon: const Icon(Icons.logout_rounded),
            onPressed: authController.logout,
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([hazardStore, appNavigation]),
        builder: (context, _) {
          final reports = hazardStore.forReporter(userId);
          final query = _query.trim().toLowerCase();
          final visibleReports = reports.where((report) {
            if (_statusFilter != null && report.status != _statusFilter) {
              return false;
            }
            if (query.isEmpty) return true;
            return [
              report.id,
              report.type.label,
              report.placeLabel,
              report.address ?? '',
              report.streetName,
              report.ward,
            ].any((value) => value.toLowerCase().contains(query));
          }).toList();
          final highlight = appNavigation.highlightReportId;
          final resolved =
              reports.where((h) => h.status == ComplaintStatus.repaired).length;

          return Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                color: pal.surface,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr.myReportsSummary(
                          reports.length, num0(resolved), num0(reports.length)),
                      style: TextStyle(
                          color: pal.text, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    const SyncStatusPanel(),
                  ],
                ),
              ),
              Expanded(
                child: reports.isEmpty
                    ? Center(
                        child: Text(
                          tr.myReportsEmpty,
                          style: TextStyle(color: pal.textMuted),
                        ),
                      )
                    : Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                            child: TextField(
                              key: const Key('my-reports-search'),
                              onChanged: (value) =>
                                  setState(() => _query = value),
                              decoration: InputDecoration(
                                hintText: tr.myReportsSearchHint,
                                prefixIcon: const Icon(Icons.search_rounded),
                                suffixIcon: _query.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: tr.clearSearch,
                                        icon: const Icon(Icons.clear_rounded),
                                        onPressed: () => setState(() {
                                          _query = '';
                                        }),
                                      ),
                              ),
                            ),
                          ),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Row(
                              children: [
                                ChoiceChip(
                                  key: const ValueKey('my-reports-filter-all'),
                                  label: Text(tr.myReportsFilterAll),
                                  selected: _statusFilter == null,
                                  onSelected: (_) =>
                                      setState(() => _statusFilter = null),
                                ),
                                for (final status in ComplaintStatus.values)
                                  Padding(
                                    padding: const EdgeInsets.only(left: 8),
                                    child: ChoiceChip(
                                      key: ValueKey(
                                          'my-reports-filter-${status.name}'),
                                      label: Text(status.citizenLabel),
                                      selected: _statusFilter == status,
                                      onSelected: (_) => setState(
                                          () => _statusFilter = status),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: visibleReports.isEmpty
                                ? Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(24),
                                      child: Text(
                                        tr.myReportsNoResults,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(color: pal.textMuted),
                                      ),
                                    ),
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.all(12),
                                    itemCount: visibleReports.length,
                                    itemBuilder: (ctx, i) => _MyReportCard(
                                      report: visibleReports[i],
                                      highlighted:
                                          visibleReports[i].id == highlight,
                                    ),
                                  ),
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MyReportCard extends StatelessWidget {
  final HazardReport report;
  final bool highlighted;
  const _MyReportCard({required this.report, this.highlighted = false});

  @override
  Widget build(BuildContext context) {
    final h = report;
    final fmt = dateFmt('dd MMM, hh:mm a');

    return Card(
      color: pal.surface,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: highlighted
            ? BorderSide(color: pal.primary, width: 2)
            : BorderSide(color: h.status.color.withValues(alpha: 0.4)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => ReportDetailsScreen.open(context, h.id),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (highlighted)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(tr.justSubmitted,
                      style: TextStyle(
                          color: pal.primary,
                          fontSize: 12,
                          fontWeight: FontWeight.bold)),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ComplaintThumbnail(
                      photoPath: h.photoPath,
                      photoUrl: h.photoUrl,
                      fallbackIcon: h.typeIcon,
                      size: 56),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("${h.typeName} • ${h.id}",
                            style: TextStyle(
                                color: pal.text, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text("${h.placeLabel} • ${h.authority.shortName}",
                            style:
                                TextStyle(color: pal.textMuted, fontSize: 12)),
                        Text(fmt.format(h.timestamp),
                            style:
                                TextStyle(color: pal.textMuted, fontSize: 12)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      StatusChip(status: h.status, citizenView: true),
                      const SizedBox(height: 6),
                      SyncStatusIcon(report: h),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _StatusProgress(status: h.status),
              if (h.wasReopened)
                _note(Icons.replay_rounded,
                    tr.reopenedYouSaid(num0(h.reopenCount))),
              if (FixQuestionCard.shows(h)) ...[
                const SizedBox(height: 10),
                FixQuestionCard(report: h),
              ],
              if (h.status == ComplaintStatus.inProgress &&
                  h.estimatedCompletion != null)
                _note(
                    Icons.event_rounded,
                    tr.estimatedCompletion(
                        dateFmt('dd MMM yyyy').format(h.estimatedCompletion!))),
              if (h.status == ComplaintStatus.inProgress &&
                  (h.contractorNote?.isNotEmpty ?? false))
                _note(Icons.engineering_rounded, h.contractorNote!),
              if (h.status == ComplaintStatus.repaired && h.resolvedAt != null)
                _note(Icons.check_circle_rounded,
                    tr.resolvedOnThanks(fmt.format(h.resolvedAt!))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _note(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(icon, size: 14, color: pal.textMuted),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text,
                style: TextStyle(color: pal.textMuted, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

class _StatusProgress extends StatelessWidget {
  final ComplaintStatus status;
  const _StatusProgress({required this.status});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final s in ComplaintStatus.values) ...[
          Expanded(
            child: Column(
              children: [
                Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: s.index <= status.index ? status.color : pal.outline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  s.citizenLabel,
                  style: TextStyle(
                    fontSize: 12,
                    color:
                        s.index <= status.index ? pal.textMuted : pal.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (s != ComplaintStatus.values.last) const SizedBox(width: 6),
        ],
      ],
    );
  }
}
