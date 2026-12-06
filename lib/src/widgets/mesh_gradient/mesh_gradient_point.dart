import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:mesh_gradient/src/models/mesh_gradient_layout.dart';

/// Represents a single point in a mesh gradient, consisting of a position and a color.
///
/// This class is used to define the characteristics of a point within a mesh gradient,
/// where each point has a specific position and color. The position is defined within
/// a normalized coordinate space, with top-left being (0,0) and bottom-right being (1,1).
/// Coordinates outside the 0..1 range can be used to place points beyond the visible canvas.
class MeshGradientPoint {
  /// Creates a [MeshGradientPoint] with the given [position] and [color].
  const MeshGradientPoint({
    required this.position,
    required this.color,
  });

  /// The position of the point within the gradient mesh.
  /// Normalized coordinates: (0,0) is top-left, (1,1) is bottom-right.
  final Offset position;

  /// The color of the gradient at this point's position.
  final Color color;

  /// Creates a copy of this point with optional parameter overrides.
  MeshGradientPoint copyWith({
    Offset? position,
    Color? color,
  }) {
    return MeshGradientPoint(
      position: position ?? this.position,
      color: color ?? this.color,
    );
  }

  /// Linearly interpolates between two [MeshGradientPoint]s.
  static MeshGradientPoint? lerp(
    MeshGradientPoint? a,
    MeshGradientPoint? b,
    double t,
  ) {
    if (a == null && b == null) return null;
    if (a == null) return b;
    if (b == null) return a;
    return MeshGradientPoint(
      position: Offset.lerp(a.position, b.position, t) ?? a.position,
      color: Color.lerp(a.color, b.color, t) ?? a.color,
    );
  }

  /// Generates a 4-point corner layout from four corner colors.
  static List<MeshGradientPoint> corners({
    required Color topLeft,
    required Color topRight,
    required Color bottomLeft,
    required Color bottomRight,
    double inset = 0.0,
  }) {
    return [
      MeshGradientPoint(
        position: Offset(inset, inset),
        color: topLeft,
      ),
      MeshGradientPoint(
        position: Offset(1.0 - inset, inset),
        color: topRight,
      ),
      MeshGradientPoint(
        position: Offset(1.0 - inset, 1.0 - inset),
        color: bottomRight,
      ),
      MeshGradientPoint(
        position: Offset(inset, 1.0 - inset),
        color: bottomLeft,
      ),
    ];
  }

  /// Automatically generates a list of [MeshGradientPoint]s using the specified [layout] strategy.
  static List<MeshGradientPoint> generate({
    required List<Color> colors,
    MeshGradientLayout layout = MeshGradientLayout.organic,
    int? seed,
  }) {
    if (colors.isEmpty) {
      throw ArgumentError('Colors list cannot be empty.');
    }

    final rng = Random(seed);
    final count = colors.length.clamp(2, 6);
    // A single color is duplicated so every layout gets its minimum of 2 points.
    final effectiveColors =
        colors.length == 1 ? [colors[0], colors[0]] : colors.take(count).toList();

    switch (layout) {
      case MeshGradientLayout.corners:
        if (count == 2) {
          return [
            MeshGradientPoint(position: const Offset(0.0, 0.0), color: effectiveColors[0]),
            MeshGradientPoint(position: const Offset(1.0, 1.0), color: effectiveColors[1]),
          ];
        } else if (count == 3) {
          return [
            MeshGradientPoint(position: const Offset(0.0, 0.0), color: effectiveColors[0]),
            MeshGradientPoint(position: const Offset(1.0, 0.2), color: effectiveColors[1]),
            MeshGradientPoint(position: const Offset(0.5, 1.0), color: effectiveColors[2]),
          ];
        } else if (count == 4) {
          return corners(
            topLeft: effectiveColors[0],
            topRight: effectiveColors[1],
            bottomRight: effectiveColors[2],
            bottomLeft: effectiveColors[3],
          );
        } else if (count == 5) {
          return [
            MeshGradientPoint(position: const Offset(0.0, 0.0), color: effectiveColors[0]),
            MeshGradientPoint(position: const Offset(1.0, 0.0), color: effectiveColors[1]),
            MeshGradientPoint(position: const Offset(0.5, 0.5), color: effectiveColors[2]),
            MeshGradientPoint(position: const Offset(1.0, 1.0), color: effectiveColors[3]),
            MeshGradientPoint(position: const Offset(0.0, 1.0), color: effectiveColors[4]),
          ];
        } else {
          return [
            MeshGradientPoint(position: const Offset(0.0, 0.0), color: effectiveColors[0]),
            MeshGradientPoint(position: const Offset(0.5, 0.0), color: effectiveColors[1]),
            MeshGradientPoint(position: const Offset(1.0, 0.0), color: effectiveColors[2]),
            MeshGradientPoint(position: const Offset(0.0, 1.0), color: effectiveColors[3]),
            MeshGradientPoint(position: const Offset(0.5, 1.0), color: effectiveColors[4]),
            MeshGradientPoint(position: const Offset(1.0, 1.0), color: effectiveColors[5]),
          ];
        }

      case MeshGradientLayout.diagonal:
        final points = <MeshGradientPoint>[];
        for (int i = 0; i < count; i++) {
          final t = count == 1 ? 0.5 : i / (count - 1);
          final jitterX = (rng.nextDouble() - 0.5) * 0.15;
          final jitterY = (rng.nextDouble() - 0.5) * 0.15;
          points.add(MeshGradientPoint(
            position: Offset(
              (t + jitterX).clamp(-0.2, 1.2),
              (t + jitterY).clamp(-0.2, 1.2),
            ),
            color: effectiveColors[i],
          ));
        }
        return points;

      case MeshGradientLayout.radial:
        final points = <MeshGradientPoint>[];
        // Center point
        points.add(MeshGradientPoint(
          position: const Offset(0.5, 0.5),
          color: effectiveColors[0],
        ));
        // Orbiting points
        final orbitCount = count - 1;
        for (int i = 0; i < orbitCount; i++) {
          final angle = (i / orbitCount) * 2 * pi + (seed != null ? (seed % 100) * 0.1 : 0.0);
          final radius = 0.4 + (rng.nextDouble() * 0.2);
          points.add(MeshGradientPoint(
            position: Offset(
              0.5 + cos(angle) * radius,
              0.5 + sin(angle) * radius,
            ),
            color: effectiveColors[i + 1],
          ));
        }
        return points;

      case MeshGradientLayout.grid:
        final points = <MeshGradientPoint>[];
        if (count <= 4) {
          const positions = [
            Offset(0.15, 0.15),
            Offset(0.85, 0.15),
            Offset(0.15, 0.85),
            Offset(0.85, 0.85),
          ];
          for (int i = 0; i < count; i++) {
            points.add(MeshGradientPoint(
              position: positions[i],
              color: effectiveColors[i],
            ));
          }
        } else {
          const positions = [
            Offset(0.15, 0.2),
            Offset(0.85, 0.2),
            Offset(0.5, 0.5),
            Offset(0.15, 0.8),
            Offset(0.85, 0.8),
            Offset(0.5, 0.85),
          ];
          for (int i = 0; i < count; i++) {
            points.add(MeshGradientPoint(
              position: positions[i],
              color: effectiveColors[i],
            ));
          }
        }
        return points;

      case MeshGradientLayout.random:
        final points = <MeshGradientPoint>[];
        for (int i = 0; i < count; i++) {
          points.add(MeshGradientPoint(
            position: Offset(
              rng.nextDouble() * 1.2 - 0.1,
              rng.nextDouble() * 1.2 - 0.1,
            ),
            color: effectiveColors[i],
          ));
        }
        return points;

      case MeshGradientLayout.organic:
        // Fluid, organic placement with aesthetically tuned offsets
        if (count == 2) {
          return [
            MeshGradientPoint(position: const Offset(-0.1, 0.3), color: effectiveColors[0]),
            MeshGradientPoint(position: const Offset(1.1, 0.7), color: effectiveColors[1]),
          ];
        } else if (count == 3) {
          return [
            MeshGradientPoint(position: const Offset(-0.2, 0.2), color: effectiveColors[0]),
            MeshGradientPoint(position: const Offset(1.1, 0.4), color: effectiveColors[1]),
            MeshGradientPoint(position: const Offset(0.4, 1.1), color: effectiveColors[2]),
          ];
        } else if (count == 4) {
          return [
            MeshGradientPoint(position: const Offset(-0.2, 0.2), color: effectiveColors[0]),
            MeshGradientPoint(position: const Offset(1.2, 0.4), color: effectiveColors[1]),
            MeshGradientPoint(position: const Offset(0.7, 0.3), color: effectiveColors[2]),
            MeshGradientPoint(position: const Offset(0.4, 0.9), color: effectiveColors[3]),
          ];
        } else if (count == 5) {
          return [
            MeshGradientPoint(position: const Offset(-0.2, 0.1), color: effectiveColors[0]),
            MeshGradientPoint(position: const Offset(1.2, 0.2), color: effectiveColors[1]),
            MeshGradientPoint(position: const Offset(0.5, 0.5), color: effectiveColors[2]),
            MeshGradientPoint(position: const Offset(0.2, 1.1), color: effectiveColors[3]),
            MeshGradientPoint(position: const Offset(0.9, 0.9), color: effectiveColors[4]),
          ];
        } else {
          return [
            MeshGradientPoint(position: const Offset(-0.2, 0.1), color: effectiveColors[0]),
            MeshGradientPoint(position: const Offset(1.2, 0.2), color: effectiveColors[1]),
            MeshGradientPoint(position: const Offset(0.3, 0.4), color: effectiveColors[2]),
            MeshGradientPoint(position: const Offset(0.8, 0.6), color: effectiveColors[3]),
            MeshGradientPoint(position: const Offset(0.1, 1.1), color: effectiveColors[4]),
            MeshGradientPoint(position: const Offset(0.9, 1.0), color: effectiveColors[5]),
          ];
        }
    }
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MeshGradientPoint &&
          runtimeType == other.runtimeType &&
          position == other.position &&
          color == other.color;

  @override
  int get hashCode => Object.hash(position, color);

  @override
  String toString() => 'MeshGradientPoint(position: $position, color: $color)';
}
