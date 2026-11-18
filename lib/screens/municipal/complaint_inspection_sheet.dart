import 'dart:io';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

import '../../config/app_constants.dart';
import '../../models/hazard_model.dart';
import '../../models/user_role.dart';
import '../../services/accountability.dart';
import '../../services/location_service.dart';
import '../../services/photo_storage.dart';
import '../../services/report_integrity.dart';
import '../../state/auth_controller.dart';
import '../../state/hazard_store.dart';
import '../../widgets/complaint_widgets.dart';
import '../../widgets/detection_photo.dart';
import '../../widgets/remote_photo.dart';
import '../../widgets/accountability_widgets.dart';
import '../../widgets/ai_info.dart';
import '../../l10n/l10n.dart';
import 'package:path_provider/path_provider.dart';
import '../../services/photo_privacy.dart';
import '../blur_editor_screen.dart';
import '../../config/app_theme.dart';
import '../../config/platform_features.dart';
import '../../widgets/phone_only_notice.dart';

/// "Complaint Inspection & Resolution Modal" খোলে।
Future<void> showComplaintInspectionSheet(
    BuildContext context, HazardReport report) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (ctx, scrollController) => _ComplaintInspectionSheet(
          report: report, scrollController: scrollController),
    ),
  );
}

class _ComplaintInspectionSheet extends StatefulWidget {
  final HazardReport report;
  final ScrollController scrollController;

  const _ComplaintInspectionSheet(
      {required this.report, required this.scrollController});

  @override
  State<_ComplaintInspectionSheet> createState() =>
      _ComplaintInspectionSheetState();
}

class _ComplaintInspectionSheetState extends State<_ComplaintInspectionSheet> {
  late ComplaintStatus _status;
  DateTime? _estimatedCompletion;
  late final TextEditingController _contractorController;
  String? _proofPhotoPath;
  String? _remoteProofUrl; // অন্য ডিভাইসে তোলা প্রমাণের ছবি

  // নতুন মেরামতের প্রমাণ: ঘটনাস্থলে তোলা ছবির সময় ও GPS
  DateTime? _proofAt;
  Position? _proofFix;
  bool _locatingProof = false;
  String? _proofGpsStatus;

  // টাইপ/severity (AI-র ফল; officer বদলাতে পারেন — manual review-এ বাধ্যতামূলক)
  HazardType? _type;
  int? _severity;

  final _dateFmt = dateFmt('dd MMM yyyy');
  final _dateTimeFmt = dateFmt('dd MMM yyyy, hh:mm a');

  HazardReport get r => widget.report;

  @override
  void initState() {
    super.initState();
    _status = r.status;
    _estimatedCompletion = r.estimatedCompletion;
    _contractorController = TextEditingController(text: r.contractorNote);
    _proofPhotoPath = r.afterRepairPhotoPath;
    _remoteProofUrl = r.afterRepairPhotoUrl;
    _type = r.type == HazardType.unknown ? null : r.type;
    _severity = r.severity > 0 ? r.severity : null;
  }

  @override
  void dispose() {
    _contractorController.dispose();
    super.dispose();
  }

  Future<void> _pickEstimatedDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _estimatedCompletion ?? now.add(const Duration(days: 3)),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _estimatedCompletion = picked);
  }

  /// মেরামত শেষে ঘটনাস্থলে প্রমাণের ছবি — শুধু ক্যামেরা; সাথে সাথে GPS (≤ ২০ সে.)।
  Future<void> _takeProofPhoto() async {
    final XFile? file;
    try {
      file = await ImagePicker().pickImage(
          source: ImageSource.camera,
          maxWidth: kPhotoMaxSide.toDouble(),
          maxHeight: kPhotoMaxSide.toDouble(),
          imageQuality: kPhotoJpegQuality);
    } catch (e) {
      _snack(tr.cameraOpenFailed('$e'));
      return;
    }
    if (file == null) return;
    final takenAt = DateTime.now();
    var path = file.path;
    try {
      path = await storeHazardPhotoFile(
          path, "${r.id}-repair-${takenAt.millisecondsSinceEpoch}");
      // প্রমাণের ছবিতেও মুখ ঝাপসা (মূলটি রাখা হয় না)
      await autoBlurFacesInPlace(path);
    } catch (e) {
      debugPrint("Proof photo store failed, using original: $e");
    }
    if (!mounted) return;
    setState(() {
      _proofPhotoPath = path;
      _proofAt = takenAt;
      _proofFix = null;
      _locatingProof = true;
      _proofGpsStatus = tr.gettingGps;
    });
    if (await ensureLocationPermission()) {
      try {
        await for (final p in Geolocator.getPositionStream(
                locationSettings: const LocationSettings(
                    accuracy: LocationAccuracy.best, distanceFilter: 0))
            .timeout(const Duration(seconds: 20))) {
          if (!mounted || _proofAt != takenAt) return;
          if (_proofFix == null || p.accuracy < _proofFix!.accuracy) {
            setState(() {
              _proofFix = p;
              _proofGpsStatus = tr.gpsAccProgress(num0(p.accuracy.round()));
            });
          }
          if (p.accuracy <= kReportMaxGpsAccuracyMeters) break;
        }
      } catch (_) {
        // timeout: যা পাওয়া গেছে তা দিয়েই যাচাই
      }
    }
    if (mounted && _proofAt == takenAt) {
      setState(() {
        _locatingProof = false;
        _proofGpsStatus = null;
      });
    }
  }

  bool _blurring = false;

  /// Officer: রিপোর্টের ছবির কোনো জায়গা (যেমন নম্বর প্লেট) ঝাপসা করা। নতুন ছবি
  /// আপলোড হয়, পুরোনোটি সার্ভার থেকে মুছে যায়।
  Future<void> _officerBlur() async {
    setState(() => _blurring = true);
    try {
      var path = r.photoPath;
      if (path == null || !File(path).existsSync()) {
        final url = r.photoUrl;
        final bytes = url == null ? null : await RemotePhotoCache.load(url);
        if (bytes == null) {
          _snack(tr.photoNotAvailable);
          return;
        }
        final tmp = File('${(await getTemporaryDirectory()).path}/'
            'officer_blur_${DateTime.now().microsecondsSinceEpoch}.jpg');
        await tmp.writeAsBytes(bytes, flush: true);
        path = tmp.path;
      }
      if (!mounted) return;
      final regions = await BlurEditorScreen.open(context, imagePath: path);
      if (regions == null || regions.isEmpty || !mounted) return;
      final redacted = await writeRedactedTemp(path, regions);
      final stored = await storeHazardPhotoFile(
          redacted, '${r.id}-v${r.photoVersion + 1}');
      hazardStore.replacePhoto(r, stored, areas: regions.length);
      _snack(tr.officerBlurSaved);
    } catch (e) {
      _snack(tr.errorDetail('$e'));
    } finally {
      if (mounted) setState(() => _blurring = false);
    }
  }

  /// নতুন মেরামতের প্রমাণে সমস্যা থাকলে কারণ (null = ঠিক আছে)।
  String? get _proofProblem => repairProofProblem(r,
      latitude: _proofFix?.latitude,
      longitude: _proofFix?.longitude,
      accuracy: _proofFix?.accuracy,
      photoAt: _proofAt,
      now: DateTime.now());

  /// এই সেভে নতুন মেরামতের প্রমাণ লাগবে কি না (আগে থেকে Repaired হলে আগের প্রমাণই থাকে)।
  bool get _needsNewProof =>
      _status == ComplaintStatus.repaired &&
      r.status != ComplaintStatus.repaired;

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  void _save() {
    if (_type == null || _severity == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr.setTypeSeverityFirst)));
      return;
    }
    if (_status == ComplaintStatus.inProgress && _estimatedCompletion == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(tr.setEstimatedDate)));
      return;
    }

    final RepairProof? proof;
    if (_needsNewProof) {
      final problem = _locatingProof ? tr.stillGettingGps : _proofProblem;
      if (problem != null) {
        _snack(problem);
        return;
      }
      proof = RepairProof(
        photoPath: _proofPhotoPath!,
        photoAt: _proofAt!,
        latitude: _proofFix!.latitude,
        longitude: _proofFix!.longitude,
        accuracy: _proofFix!.accuracy,
      );
    } else {
      proof = null;
    }

    hazardStore.correctClassification(r,
        type: _type!,
        severity: _severity!,
        officerId: authController.currentUser?.id);
    hazardStore.updateStatus(
      r,
      status: _status,
      estimatedCompletion: _estimatedCompletion,
      contractorNote: _contractorController.text.trim().isEmpty
          ? null
          : _contractorController.text.trim(),
      proof: proof,
      officerId: authController.currentUser?.id,
    );

    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(SnackBar(
      backgroundColor: _status.color.withValues(alpha: 0.9),
      content: Text(
        _status == ComplaintStatus.repaired
            ? tr.resolvedSnack(r.id)
            : tr.updatedSnack(r.id, _status.officerLabel),
        style: TextStyle(color: pal.onPrimary),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: widget.scrollController,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Center(
          child: Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
                color: pal.outline, borderRadius: BorderRadius.circular(2)),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Text(tr.inspectionTitle(r.id),
                  style: TextStyle(
                      color: pal.text,
                      fontSize: 17,
                      fontWeight: FontWeight.bold)),
            ),
            StatusChip(status: r.status),
          ],
        ),
        const SizedBox(height: 12),

        // Evidence photo (AI-র বক্সসহ)
        Stack(
          children: [
            if (r.photoPath != null || r.photoUrl != null)
              PhotoWithDetections(
                path: r.photoPath,
                url: r.photoUrl,
                detections: r.allDetections,
                maxHeight: 260,
              )
            else
              ComplaintThumbnail(
                  photoPath: null,
                  fallbackIcon: r.typeIcon,
                  size: 160,
                  width: double.infinity),
            Positioned(
                top: 10,
                left: 10,
                child: AiVerifiedBadge(confidence: r.aiConfidence ?? 0)),
          ],
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _blurring ? null : _officerBlur,
            icon: const Icon(Icons.blur_on_rounded),
            label: Text(tr.officerBlurButton),
          ),
        ),
        const SizedBox(height: 12),

        _aiSummary(),
        AiInfoLine(confidence: r.aiConfidence, modelVersion: r.modelVersion),
        _classificationEditor(),
        const SizedBox(height: 4),
        _detailRow(Icons.location_on_rounded, tr.rowLocation,
            r.address ?? "${r.streetName}, ${r.ward}"),
        _detailRow(Icons.gps_fixed_rounded, tr.rowGps,
            "${r.latitude.toStringAsFixed(4)}, ${r.longitude.toStringAsFixed(4)}"),
        _detailRow(Icons.schedule_rounded, tr.rowReported,
            _dateTimeFmt.format(r.timestamp)),
        _detailRow(Icons.account_balance_rounded, tr.rowJurisdiction,
            r.authority.fullName),
        if (r.description != null)
          _detailRow(Icons.notes_rounded, tr.rowComplaint, r.description),
        if (r.wasReopened) _reopenInfo(),
        const SizedBox(height: 8),
        ReportTimeline(report: r),

        Divider(color: pal.outline, height: 28),
        Text(tr.updateRepairStatus,
            style: TextStyle(
                color: pal.text, fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 8),
        for (final s in ComplaintStatus.values) _statusOption(s),

        if (_status == ComplaintStatus.inProgress) ..._inProgressFields(),
        if (_status == ComplaintStatus.repaired) ..._repairedFields(),

        const SizedBox(height: 20),
        SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save_rounded),
            label: Text(tr.saveStatusUpdate,
                style: const TextStyle(fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: pal.primary,
              foregroundColor: pal.onPrimary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _aiSummary() {
    final ai = r.aiClass;
    final text = ai == null
        ? tr.aiManualReviewNote
        : [
              tr.aiSummaryLine(
                  hazardTypeFromModelLabel(ai)?.label ?? ai,
                  num0(((r.aiConfidence ?? 0) * 100).round()),
                  r.aiSeverity == null ? '-' : num0(r.aiSeverity!)),
              if (r.allDetections.length > 1)
                tr.aiDetectionsCount(num0(r.allDetections.length))
            ].join(' · ') +
            (r.modelVersion == null
                ? ''
                : '\n${tr.modelLine(r.modelVersion!)}');
    final checks = [
      if (r.capturedAt != null)
        tr.photoTakenLine(dateFmt('dd MMM, hh:mm a').format(r.capturedAt!),
            num0(r.timestamp.difference(r.capturedAt!).inMinutes)),
      if (r.gpsAccuracy != null) tr.gpsAccLine(num0(r.gpsAccuracy!.round())),
      if (r.witnessCount > 0) tr.witnessesLine(num0(r.witnessCount)),
      if (r.confirmationCount > 1) tr.mergedLine(num0(r.confirmationCount - 1)),
      if (r.duplicatePhotoOf != null) tr.samePhotoLine(r.duplicatePhotoOf!),
      if (r.photoCheck == 'local') tr.offlineCheckLine,
      if (r.facesBlurred + r.areasBlurred > 0)
        tr.blurredLine(num0(r.facesBlurred), num0(r.areasBlurred)),
      if (r.aiTrainingConsent) tr.aiConsentLine,
    ];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: (ai == null ? pal.warning : pal.primary).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text([text, ...checks].join('\n'),
          style: TextStyle(color: pal.textMuted, fontSize: 12)),
    );
  }

  /// Officer টাইপ ও severity ঠিক করতে পারেন; বদলালে "officer correction" হিসেবে রেকর্ড হয়।
  Widget _classificationEditor() {
    final changed = _type != null &&
        _severity != null &&
        (_type != r.type || _severity != r.severity);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Icon(Icons.category_rounded, size: 16, color: pal.primary),
          const SizedBox(width: 8),
          SizedBox(
              width: 92,
              child: Text(tr.hazardType,
                  style: TextStyle(color: pal.textMuted, fontSize: 12))),
          Expanded(
            child: DropdownButton<HazardType>(
              value: _type,
              isExpanded: true,
              hint: Text(tr.selectType,
                  style: TextStyle(color: pal.warning, fontSize: 13)),
              dropdownColor: pal.surface,
              style: TextStyle(color: pal.text, fontSize: 13),
              items: [
                for (final t in HazardType.values)
                  if (t != HazardType.unknown)
                    DropdownMenuItem(
                        value: t, child: Text("${t.emoji} ${t.label}")),
              ],
              onChanged: (t) => setState(() => _type = t),
            ),
          ),
        ]),
        Row(children: [
          Icon(Icons.speed_rounded, size: 16, color: pal.primary),
          const SizedBox(width: 8),
          SizedBox(
              width: 92,
              child: Text(tr.severityWord,
                  style: TextStyle(color: pal.textMuted, fontSize: 12))),
          Expanded(
            child: Wrap(spacing: 6, children: [
              for (var s = 1; s <= 5; s++)
                ChoiceChip(
                  label: Text(num0(s)),
                  selected: _severity == s,
                  visualDensity: VisualDensity.compact,
                  selectedColor: severityColor(s),
                  onSelected: (_) => setState(() => _severity = s),
                ),
            ]),
          ),
        ]),
        if (changed)
          Padding(
            padding: const EdgeInsets.only(left: 24, top: 2),
            child: Text(tr.correctionNote,
                style: TextStyle(color: pal.caution, fontSize: 12)),
          )
        else if (r.wasCorrectedByOfficer)
          Padding(
            padding: const EdgeInsets.only(left: 24, top: 2),
            child: Text(tr.correctedOn(_dateTimeFmt.format(r.correctedAt!)),
                style: TextStyle(color: pal.textMuted, fontSize: 12)),
          ),
      ],
    );
  }

  /// নাগরিক "ঠিক হয়নি" বলে আবার খুলেছেন — মন্তব্য ও ছবি।
  Widget _reopenInfo() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: pal.danger.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: pal.danger.withValues(alpha: 0.5)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
            [
              tr.reopenedByReporter(num0(r.reopenCount)),
              if (r.reopenedAt != null)
                tr.lastAt(_dateTimeFmt.format(r.reopenedAt!))
            ].join(' · '),
            style: TextStyle(color: pal.danger, fontWeight: FontWeight.bold)),
        if ((r.reopenComment ?? '').isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text("“${r.reopenComment}”",
                style: TextStyle(color: pal.textMuted, fontSize: 13)),
          ),
        if (r.reopenPhotoPath != null || r.reopenPhotoUrl != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: ComplaintThumbnail(
                photoPath: r.reopenPhotoPath,
                photoUrl: r.reopenPhotoUrl,
                fallbackIcon: Icons.photo_rounded,
                size: 120,
                width: double.infinity),
          ),
      ]),
    );
  }

  Widget _detailRow(IconData icon, String label, String? value,
      {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: pal.primary),
          const SizedBox(width: 8),
          SizedBox(
            width: 92,
            child: Text(label,
                style: TextStyle(color: pal.textMuted, fontSize: 12)),
          ),
          Expanded(
            child: trailing ??
                Text(value ?? '',
                    style: TextStyle(color: pal.text, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Widget _statusOption(ComplaintStatus s) {
    final selected = _status == s;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _status = s),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? s.color.withValues(alpha: 0.15) : pal.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: selected ? s.color : Colors.transparent, width: 1.5),
          ),
          child: Row(
            children: [
              Icon(s.icon, color: s.color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(s.officerLabel,
                    style: TextStyle(
                        color: pal.text,
                        fontWeight:
                            selected ? FontWeight.bold : FontWeight.normal)),
              ),
              Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: selected ? s.color : pal.textMuted),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _inProgressFields() {
    return [
      const SizedBox(height: 4),
      ListTile(
        tileColor: pal.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Icon(Icons.event_rounded, color: pal.warning),
        title: Text(tr.estimatedDate,
            style: TextStyle(color: pal.textMuted, fontSize: 13)),
        subtitle: Text(
          _estimatedCompletion == null
              ? tr.tapToSelect
              : _dateFmt.format(_estimatedCompletion!),
          style: TextStyle(color: pal.text, fontWeight: FontWeight.bold),
        ),
        onTap: _pickEstimatedDate,
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _contractorController,
        maxLines: 2,
        style: TextStyle(color: pal.text),
        decoration: InputDecoration(
          labelText: tr.contractorNote,
          labelStyle: TextStyle(color: pal.textMuted, fontSize: 13),
          hintText: tr.contractorHint,
          hintStyle: TextStyle(color: pal.textMuted, fontSize: 12),
          filled: true,
          fillColor: pal.surface,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none),
        ),
      ),
    ];
  }

  List<Widget> _repairedFields() {
    // আগে থেকেই Repaired: আগের প্রমাণ দেখানো (বদলানো যায় না)
    if (!_needsNewProof) {
      return [
        if (_proofPhotoPath != null || _remoteProofUrl != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 170,
              width: double.infinity,
              child: _proofPhotoPath != null
                  ? Image.file(File(_proofPhotoPath!), fit: BoxFit.cover)
                  : RemotePhoto(_remoteProofUrl!,
                      error: Icon(Icons.broken_image_outlined,
                          color: pal.textMuted)),
            ),
          ),
        if (r.resolvedAt != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
                [
                  tr.repairedAtLine(_dateTimeFmt.format(r.resolvedAt!)),
                  if (r.repairAccuracy != null)
                    tr.proofGpsLine(num0(r.repairAccuracy!.round()))
                ].join(' · '),
                style: TextStyle(color: pal.textMuted, fontSize: 12)),
          ),
      ];
    }
    final problem = _proofAt == null || _locatingProof ? null : _proofProblem;
    return [
      const SizedBox(height: 4),
      Container(
        height: 170,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: pal.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: (problem == null ? pal.success : pal.danger)
                  .withValues(alpha: 0.5)),
        ),
        child: _proofAt != null && _proofPhotoPath != null
            ? Stack(fit: StackFit.expand, children: [
                Image.file(File(_proofPhotoPath!), fit: BoxFit.cover),
                Positioned(
                  top: 6,
                  right: 6,
                  child: IconButton.filled(
                    style:
                        IconButton.styleFrom(backgroundColor: Colors.black54),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    tooltip: tr.retake,
                    onPressed: _takeProofPhoto,
                  ),
                ),
              ])
            : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.camera_alt_rounded, color: pal.success, size: 34),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                      tr.proofRequired(
                          num0(kRepairProofMaxDistanceMeters.round())),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: pal.textMuted, fontSize: 12)),
                ),
                const SizedBox(height: 8),
                if (PlatformFeatures.camera)
                  ElevatedButton.icon(
                    onPressed: _takeProofPhoto,
                    icon: const Icon(Icons.camera_alt_rounded),
                    label: Text(tr.takeProofPhoto),
                    style: ElevatedButton.styleFrom(
                        backgroundColor: pal.success,
                        foregroundColor: pal.onPrimary),
                  )
                else
                  PhoneOnlyNote(tr.phoneOnlyProof),
              ]),
      ),
      const SizedBox(height: 8),
      if (_proofAt != null)
        Text(
          _locatingProof
              ? (_proofGpsStatus ?? tr.gettingGps)
              : problem ??
                  tr.proofOk(
                      _dateTimeFmt.format(_proofAt!),
                      num0(_proofFix!.accuracy.round()),
                      num0(metersBetween(_proofFix!.latitude,
                              _proofFix!.longitude, r.latitude, r.longitude)
                          .round())),
          style: TextStyle(
              color: _locatingProof
                  ? pal.textMuted
                  : (problem == null ? pal.success : pal.danger),
              fontSize: 12),
        ),
      const SizedBox(height: 8),
      Text(
        tr.proofExplain,
        style: TextStyle(color: pal.textMuted, fontSize: 12),
      ),
    ];
  }
}
