import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../features/analytics/screens/analytics_screen.dart';
import '../../features/gis/screens/hazard_intelligence_screen.dart';
import '../../models/hazard_model.dart';
import '../../models/user_role.dart';
import '../../services/report_integrity.dart';
import '../../state/auth_controller.dart';
import '../../state/hazard_store.dart';
import '../../widgets/complaint_widgets.dart';
import '../../widgets/demo_data_button.dart';
import '../../widgets/sync_widgets.dart';
import 'complaint_inspection_sheet.dart';
import '../../services/accountability.dart';
import '../city_scorecard_screen.dart';
import '../about_ai_screen.dart';
import '../../config/network_config.dart';
import '../../l10n/l10n.dart';
import '../../config/app_theme.dart';
import '../settings_screen.dart';

/// Municipality Officer-এর জন্য ডেডিকেটেড ড্যাশবোর্ড।
/// শুধুমাত্র officer-এর নিজের jurisdiction-এর complaint দেখায়।
class MunicipalDashboardScreen extends StatefulWidget {
  final AppUser officer;

  const MunicipalDashboardScreen({super.key, required this.officer});

  @override
  State<MunicipalDashboardScreen> createState() =>
      _MunicipalDashboardScreenState();
}

class _MunicipalDashboardScreenState extends State<MunicipalDashboardScreen> {
  int _currentIndex = 0;

  MunicipalityAuthority get _authority => widget.officer.authority!;

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr.logOutQuestion, style: TextStyle(color: pal.text)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: Text(tr.cancel)),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              authController.logout();
            },
            child: Text(tr.logOut, style: TextStyle(color: pal.danger)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titles = [tr.officerOverview, tr.complaintFeed, tr.hazardHeatmap];

    return ListenableBuilder(
      listenable: hazardStore,
      builder: (context, _) {
        final complaints = hazardStore.forAuthority(_authority)
          ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

        final pages = [
          _OverviewTab(
            officer: widget.officer,
            complaints: complaints,
            onViewAll: () => setState(() => _currentIndex = 1),
          ),
          _ComplaintFeedTab(complaints: complaints),
          _HeatmapTab(authority: _authority, complaints: complaints),
        ];

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titles[_currentIndex],
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                Text(_authority.fullName,
                    style: TextStyle(fontSize: 12, color: pal.textMuted)),
              ],
            ),
            actions: [
              IconButton(
                tooltip: tr.aboutAiTitle,
                icon: const Icon(Icons.smart_toy_outlined),
                onPressed: () => AboutAiScreen.open(context),
              ),
              IconButton(
                tooltip: tr.settingsTitle,
                icon: const Icon(Icons.settings_rounded),
                onPressed: () => SettingsScreen.open(context),
              ),
              const DemoDataButton(),
              const SyncNowIconButton(),
              IconButton(
                tooltip: tr.logOut,
                icon: const Icon(Icons.logout_rounded),
                onPressed: _confirmLogout,
              ),
            ],
          ),
          body: Column(children: [
            Expanded(
                child: IndexedStack(index: _currentIndex, children: pages)),
            const OfflineBanner(),
          ]),
          bottomNavigationBar: BottomNavigationBar(
            currentIndex: _currentIndex,
            onTap: (i) => setState(() => _currentIndex = i),
            type: BottomNavigationBarType.fixed,
            selectedItemColor: pal.primary,
            unselectedItemColor: pal.textMuted,
            items: [
              BottomNavigationBarItem(
                  icon: const Icon(Icons.analytics_rounded),
                  label: tr.tabOverview),
              BottomNavigationBarItem(
                  icon: const Icon(Icons.list_alt_rounded),
                  label: tr.tabComplaints),
              BottomNavigationBarItem(
                  icon: const Icon(Icons.map_rounded), label: tr.tabHeatmap),
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────── Overview ───────────────────────────

class _OverviewTab extends StatelessWidget {
  final AppUser officer;
  final List<HazardReport> complaints;
  final VoidCallback onViewAll;

  const _OverviewTab({
    required this.officer,
    required this.complaints,
    required this.onViewAll,
  });

  int _count(ComplaintStatus s) =>
      complaints.where((c) => c.status == s).length;

  @override
  Widget build(BuildContext context) {
    final urgent = complaints
        .where((c) => c.status == ComplaintStatus.pending && c.severity >= 4)
        .toList()
      ..sort((a, b) => b.severity.compareTo(a.severity));

    final byType = <HazardType, int>{
      for (final t in HazardType.values)
        t: complaints.where((c) => c.type == t && c.isActiveHazard).length,
    };
    final maxType = byType.values.fold<int>(1, (m, v) => v > m ? v : m);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(tr.welcomeName(officer.displayName),
            style: TextStyle(color: pal.textMuted, fontSize: 14)),
        const SizedBox(height: 12),
        // লেখার আকার অনুযায়ী বাড়ে (বড় লেখায় কেটে যায় না)
        LayoutBuilder(
          builder: (context, c) => Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final card in [
                _StatCard(tr.statTotal, complaints.length, Icons.report_rounded,
                    pal.primary),
                _StatCard(
                    tr.statPending,
                    _count(ComplaintStatus.pending),
                    ComplaintStatus.pending.icon,
                    ComplaintStatus.pending.color),
                _StatCard(
                    tr.statInProgress,
                    _count(ComplaintStatus.inProgress),
                    ComplaintStatus.inProgress.icon,
                    ComplaintStatus.inProgress.color),
                _StatCard(
                    tr.statResolved,
                    _count(ComplaintStatus.repaired),
                    ComplaintStatus.repaired.icon,
                    ComplaintStatus.repaired.color),
              ])
                SizedBox(width: (c.maxWidth - 12) / 2, child: card),
            ],
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => AnalyticsScreen.open(context),
          icon: const Icon(Icons.analytics_outlined),
          label: Text(tr.anTitle),
        ),
        const SizedBox(height: 24),
        Row(children: [
          Expanded(
            child: Text(tr.accountabilityTitle,
                style: TextStyle(
                    color: pal.text,
                    fontWeight: FontWeight.bold,
                    fontSize: 15)),
          ),
          TextButton(
              onPressed: () => CityScorecardScreen.open(context),
              child: Text(tr.allCities)),
        ]),
        const SizedBox(height: 6),
        AccountabilityPanel(
            score:
                scoreFor(officer.authority!, hazardStore.all, DateTime.now()),
            showTitle: false),
        const SizedBox(height: 24),
        Text(tr.activeByType,
            style: TextStyle(
                color: pal.text, fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: pal.surface, borderRadius: BorderRadius.circular(14)),
          child: Column(
            children: [
              for (final e in byType.entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 110,
                        child: Text(
                          e.key.label,
                          style: TextStyle(color: pal.textMuted, fontSize: 12),
                        ),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: e.value / maxType,
                            minHeight: 10,
                            backgroundColor: pal.outline,
                            color: pal.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: 20,
                        child: Text(num0(e.value),
                            textAlign: TextAlign.right,
                            style: TextStyle(
                                color: pal.text, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: Text(tr.urgentPending,
                  style: TextStyle(
                      color: pal.text,
                      fontWeight: FontWeight.bold,
                      fontSize: 15)),
            ),
            TextButton(onPressed: onViewAll, child: Text(tr.viewAll)),
          ],
        ),
        if (urgent.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(tr.noUrgent, style: TextStyle(color: pal.textMuted)),
          )
        else
          for (final c in urgent.take(5)) _ComplaintCard(complaint: c),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final int value;
  final IconData icon;
  final Color color;

  const _StatCard(this.title, this.value, this.icon, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(num0(value),
              style: TextStyle(
                  color: pal.text, fontSize: 24, fontWeight: FontWeight.bold)),
          Text(title, style: TextStyle(color: pal.textMuted, fontSize: 13)),
        ],
      ),
    );
  }
}

// ─────────────────────────── Complaint Feed ───────────────────────────

enum _SeverityFilter { all, critical, high, moderate, low }

extension on _SeverityFilter {
  String get label {
    switch (this) {
      case _SeverityFilter.all:
        return tr.sevFilterAll;
      case _SeverityFilter.critical:
        return tr.sevFilterCritical;
      case _SeverityFilter.high:
        return tr.sevFilterHigh;
      case _SeverityFilter.moderate:
        return tr.sevFilterModerate;
      case _SeverityFilter.low:
        return tr.sevFilterLow;
    }
  }

  bool matches(int s) {
    switch (this) {
      case _SeverityFilter.all:
        return true;
      case _SeverityFilter.critical:
        return s == 5;
      case _SeverityFilter.high:
        return s >= 4;
      case _SeverityFilter.moderate:
        return s == 3;
      case _SeverityFilter.low:
        return s <= 2;
    }
  }
}

class _ComplaintFeedTab extends StatefulWidget {
  final List<HazardReport> complaints;
  const _ComplaintFeedTab({required this.complaints});

  @override
  State<_ComplaintFeedTab> createState() => _ComplaintFeedTabState();
}

class _ComplaintFeedTabState extends State<_ComplaintFeedTab> {
  final _searchController = TextEditingController();
  String _query = '';
  String? _ward; // null = all
  ComplaintStatus? _status; // null = all
  _SeverityFilter _severity = _SeverityFilter.all;
  bool _byPriority = true; // false = নতুন আগে

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _hasFilters =>
      _query.isNotEmpty ||
      _ward != null ||
      _status != null ||
      _severity != _SeverityFilter.all;

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _ward = null;
      _status = null;
      _severity = _SeverityFilter.all;
    });
  }

  @override
  Widget build(BuildContext context) {
    final wards = widget.complaints.map((c) => c.ward).toSet().toList()..sort();
    // ward তালিকা বদলে গেলে stale selection রিসেট
    final ward = wards.contains(_ward) ? _ward : null;
    final q = _query.toLowerCase();

    final filtered = widget.complaints.where((c) {
      if (ward != null && c.ward != ward) return false;
      if (_status != null && c.status != _status) return false;
      if (!_severity.matches(c.severity)) return false;
      if (q.isEmpty) return true;
      return c.id.toLowerCase().contains(q) ||
          c.streetName.toLowerCase().contains(q) ||
          c.ward.toLowerCase().contains(q) ||
          c.typeName.toLowerCase().contains(q);
    }).toList();
    if (_byPriority) {
      final now = DateTime.now();
      filtered.sort((a, b) =>
          priorityScore(b, now: now).compareTo(priorityScore(a, now: now)));
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: TextField(
            controller: _searchController,
            style: TextStyle(color: pal.text),
            onChanged: (v) => setState(() => _query = v.trim()),
            decoration: InputDecoration(
              isDense: true,
              hintText: tr.searchComplaints,
              hintStyle: TextStyle(color: pal.textMuted, fontSize: 13),
              prefixIcon: Icon(Icons.search, color: pal.primary),
              filled: true,
              fillColor: pal.surface,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none),
            ),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            children: [
              _FilterDropdown<bool>(
                value: _byPriority,
                items: {
                  true: tr.sortPriority,
                  false: tr.sortNewest,
                },
                onChanged: (v) => setState(() => _byPriority = v ?? true),
              ),
              _FilterDropdown<String?>(
                value: ward,
                items: {null: tr.allWards, for (final w in wards) w: w},
                onChanged: (v) => setState(() => _ward = v),
              ),
              _FilterDropdown<ComplaintStatus?>(
                value: _status,
                items: {
                  null: tr.allStatus,
                  for (final s in ComplaintStatus.values) s: s.shortLabel,
                },
                onChanged: (v) => setState(() => _status = v),
              ),
              _FilterDropdown<_SeverityFilter>(
                value: _severity,
                items: {for (final s in _SeverityFilter.values) s: s.label},
                onChanged: (v) =>
                    setState(() => _severity = v ?? _SeverityFilter.all),
              ),
              if (_hasFilters)
                TextButton.icon(
                  onPressed: _clearFilters,
                  icon: const Icon(Icons.clear, size: 16),
                  label: Text(tr.clear),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
                tr.showingCount(
                    num0(filtered.length), num0(widget.complaints.length)),
                style: TextStyle(color: pal.textMuted, fontSize: 12)),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(tr.noFilterMatch,
                      style: TextStyle(color: pal.textMuted)))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  itemCount: filtered.length,
                  itemBuilder: (ctx, i) =>
                      _ComplaintCard(complaint: filtered[i]),
                ),
        ),
      ],
    );
  }
}

class _FilterDropdown<T> extends StatelessWidget {
  final T value;
  final Map<T, String> items;
  final ValueChanged<T?> onChanged;

  const _FilterDropdown({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: pal.primary.withValues(alpha: 0.3)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isDense: true,
          dropdownColor: pal.surface,
          style: TextStyle(color: pal.text, fontSize: 12),
          icon: Icon(Icons.arrow_drop_down, color: pal.primary),
          items: items.entries
              .map((e) =>
                  DropdownMenuItem<T>(value: e.key, child: Text(e.value)))
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _ComplaintCard extends StatelessWidget {
  final HazardReport complaint;
  const _ComplaintCard({required this.complaint});

  @override
  Widget build(BuildContext context) {
    final c = complaint;
    return Card(
      color: pal.surface,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: c.status.color.withValues(alpha: 0.35)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => showComplaintInspectionSheet(context, c),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ComplaintThumbnail(
                  photoPath: c.photoPath,
                  photoUrl: c.photoUrl,
                  fallbackIcon: c.typeIcon,
                  size: 72),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(c.typeName,
                              style: TextStyle(
                                  color: pal.text,
                                  fontWeight: FontWeight.bold)),
                        ),
                        StatusChip(status: c.status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        AiVerifiedBadge(confidence: c.confidence),
                        SeverityBadge(severity: c.severity),
                        if (c.witnessCount + c.confirmationCount > 1)
                          Text(
                              tr.peopleConfirmed(num0(
                                  c.witnessCount + c.confirmationCount - 1)),
                              style: TextStyle(color: pal.info, fontSize: 12)),
                        if (c.wasReopened)
                          Text(tr.reopenedTimes(num0(c.reopenCount)),
                              style: TextStyle(
                                  color: pal.danger,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold)),
                        if (c.duplicatePhotoOf != null)
                          Text(tr.reusedPhoto,
                              style: TextStyle(
                                  color: pal.caution,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text("📍 ${c.placeLabel} • ${c.ward}",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: pal.textMuted, fontSize: 12)),
                    Text(
                      '${c.latitude.toStringAsFixed(4)}, ${c.longitude.toStringAsFixed(4)}  •  ${dateFmt('dd MMM, hh:mm a').format(c.timestamp)}',
                      style: TextStyle(color: pal.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────── Heatmap ───────────────────────────

class _HeatmapTab extends StatelessWidget {
  final MunicipalityAuthority authority;
  final List<HazardReport> complaints;

  const _HeatmapTab({required this.authority, required this.complaints});

  @override
  Widget build(BuildContext context) {
    final boundary = authority.boundary;

    return Stack(
      children: [
        FlutterMap(
          options: MapOptions(
            initialCenter: authority.center,
            initialZoom: authority.defaultZoom,
          ),
          children: [
            osmTileLayer(),
            if (boundary.isNotEmpty)
              PolygonLayer(
                polygons: [
                  Polygon(
                    points: boundary,
                    color: pal.primary.withValues(alpha: 0.08),
                    borderColor: pal.primaryStrong,
                    borderStrokeWidth: 2.5,
                  ),
                ],
              ),
            MarkerLayer(
              markers: [
                for (final c in complaints)
                  Marker(
                    point: LatLng(c.latitude, c.longitude),
                    width: 38,
                    height: 38,
                    child: GestureDetector(
                      onTap: () => showComplaintInspectionSheet(context, c),
                      child: Container(
                        decoration: BoxDecoration(
                          color: c.status.strongColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: pal.onStrong, width: 2),
                          boxShadow: const [
                            BoxShadow(color: Colors.black45, blurRadius: 4)
                          ],
                        ),
                        child: Icon(c.typeIcon, color: pal.onStrong, size: 18),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        Positioned(
          top: 12,
          right: 12,
          child: IconButton.filled(
            tooltip: tr.gisTitle,
            icon: const Icon(Icons.layers_outlined),
            onPressed: () =>
                HazardIntelligenceScreen.open(context, authority: authority),
          ),
        ),
        Positioned(
          left: 12,
          bottom: 12,
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: pal.surface.withValues(alpha: 0.95),
              borderRadius: BorderRadius.circular(12),
              boxShadow: const [
                BoxShadow(color: Colors.black54, blurRadius: 8)
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(tr.gisAttribution,style:TextStyle(fontSize:11,color:pal.text)),
                for (final s in ComplaintStatus.values)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                              color: s.color, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${s.shortLabel} (${num0(complaints.where((c) => c.status == s).length)})',
                          style: TextStyle(color: pal.text, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
