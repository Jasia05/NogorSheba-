import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../../config/app_theme.dart';
import '../../../config/design_tokens.dart';
import '../../../l10n/l10n.dart';
import '../models/gis_analysis.dart';
import '../services/density_grid.dart';
import 'hazard_layers.dart';

List<Color> get _ramp => [pal.info, pal.primary, pal.caution, pal.warning];

class HazardHeatmapLayer extends StatelessWidget {
  final List<RatedSite> points;
  final double opacity;
  const HazardHeatmapLayer(this.points, this.opacity, {super.key});
  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    return IgnorePointer(
        child: RepaintBoundary(
            child: CustomPaint(
                painter: _DensityPainter(camera, points, opacity, pal),
                child: const SizedBox.expand())));
  }
}

class _DensityPainter extends CustomPainter {
  final MapCamera camera;
  final List<RatedSite> points;
  final double opacity;
  final AppPalette palette;
  _DensityPainter(this.camera, this.points, this.opacity, this.palette);

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty || size.isEmpty) return;
    final grid = DensityGrid(size.width, size.height);
    for (final item in points) {
      final ll = pointLocation(item);
      final p = camera.latLngToScreenPoint(ll);
      grid.add(p.x, p.y, DensityGrid.radius(ll.latitude, camera.zoom));
    }
    final positions = <Offset>[], colors = <Color>[], indices = <int>[];
    final ramp = _ramp;
    for (int y = 0; y < grid.rows; y++) {
      for (int x = 0; x < grid.cols; x++) {
        final i = y * grid.cols + x;
        final t = grid.values[i] / DensityGrid.saturation;
        final interval = t * (ramp.length - 1);
        final lower = interval.floor(), upper = interval.ceil();
        final color = Color.lerp(ramp[lower], ramp[upper], interval - lower)!;
        colors.add(color.withValues(alpha: opacity * (t * 3).clamp(0.0, 1.0)));
        positions.add(Offset(x * grid.step, y * grid.step));
        if (x > 0 && y > 0) {
          final above = i - grid.cols;
          if (t > 0 ||
              grid.values[i - 1] > 0 ||
              grid.values[above] > 0 ||
              grid.values[above - 1] > 0) {
            indices.addAll([above - 1, above, i, i, i - 1, above - 1]);
          }
        }
      }
    }
    if (indices.isEmpty) return;
    final mesh = ui.Vertices(ui.VertexMode.triangles, positions,
        colors: colors, indices: indices);
    canvas.drawVertices(mesh, BlendMode.src, Paint());
    mesh.dispose();
  }

  @override
  bool shouldRepaint(_DensityPainter old) =>
      old.camera != camera ||
      old.points != points ||
      old.opacity != opacity ||
      old.palette != palette;
}

class DensityLegend extends StatelessWidget {
  const DensityLegend({super.key});
  @override
  Widget build(BuildContext context) => Row(children: [
        Text(tr.gisSparse),
        Expanded(
            child: Container(
                height: Space.sm,
                margin: const EdgeInsets.symmetric(horizontal: Space.sm),
                decoration: BoxDecoration(
                    borderRadius: Radii.pillAll,
                    gradient: LinearGradient(colors: _ramp)))),
        Text(tr.gisDense),
      ]);
}
