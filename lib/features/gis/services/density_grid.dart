import 'dart:math' as math;
import 'dart:typed_data';

import 'dbscan_service.dart';

/// Viewport grid with one continuous, compact quadratic kernel per report.
/// The outer row and column let interpolation reach the viewport boundary.
class DensityGrid {
  final double step;
  final int cols, rows;
  final Float32List values;
  static const saturation = 5.0;

  factory DensityGrid(double width, double height) {
    final step = math.max(6.0, math.max(width, height) / 240);
    final cols = (width / step).ceil() + 1, rows = (height / step).ceil() + 1;
    return DensityGrid._(step, cols, rows, Float32List(cols * rows));
  }
  DensityGrid._(this.step, this.cols, this.rows, this.values);

  static double radius(double latitude, double zoom) {
    final scale = 256 * math.pow(2, zoom) / (2 * math.pi * earthMeters);
    final physical =
        50 * scale / math.cos(latitude.clamp(-85, 85) * math.pi / 180);
    return physical.clamp(24, 88).toDouble();
  }

  void add(double x, double y, double radius) {
    if (radius <= 0 || !radius.isFinite || !x.isFinite || !y.isFinite) return;
    if (x < -radius ||
        y < -radius ||
        x > (cols - 1) * step + radius ||
        y > (rows - 1) * step + radius) {
      return;
    }
    final left = math.max(0, ((x - radius) / step).ceil());
    final right = math.min(cols - 1, ((x + radius) / step).floor());
    final top = math.max(0, ((y - radius) / step).ceil());
    final bottom = math.min(rows - 1, ((y + radius) / step).floor());
    final squared = radius * radius;
    for (int j = top; j <= bottom; j++) {
      final dy = j * step - y;
      for (int i = left; i <= right; i++) {
        final dx = i * step - x;
        final weight = 1 - (dx * dx + dy * dy) / squared;
        if (weight > 0) {
          final index = j * cols + i;
          values[index] = math.min(saturation, values[index] + weight * weight);
        }
      }
    }
  }
}
