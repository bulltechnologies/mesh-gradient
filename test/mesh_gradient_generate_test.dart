import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh_gradient/mesh_gradient.dart';

List<Color> _colors(int count) =>
    List.generate(count, (i) => Color.fromARGB(255, i * 40, 255 - i * 40, i * 10));

void main() {
  group('MeshGradientPoint.generate', () {
    test('throws on an empty color list', () {
      expect(
        () => MeshGradientPoint.generate(colors: const []),
        throwsArgumentError,
      );
    });

    test('a single color produces a valid two-point mesh for every layout', () {
      for (final layout in MeshGradientLayout.values) {
        final points = MeshGradientPoint.generate(
          colors: const [Colors.red],
          layout: layout,
          seed: 1,
        );
        expect(points.length, 2, reason: '$layout');
        expect(points.every((p) => p.color == Colors.red), isTrue,
            reason: '$layout');
      }
    });

    test('more than 6 colors are truncated to the first 6', () {
      final colors = _colors(9);
      for (final layout in MeshGradientLayout.values) {
        final points =
            MeshGradientPoint.generate(colors: colors, layout: layout, seed: 3);
        expect(points.length, 6, reason: '$layout');
        expect(points.map((p) => p.color), colors.take(6), reason: '$layout');
      }
    });

    test('every layout supports 2..6 colors and preserves color order', () {
      for (final layout in MeshGradientLayout.values) {
        for (var count = 2; count <= 6; count++) {
          final colors = _colors(count);
          final points = MeshGradientPoint.generate(
              colors: colors, layout: layout, seed: 11);
          expect(points.length, count, reason: '$layout/$count');
          expect(points.map((p) => p.color), colors, reason: '$layout/$count');
        }
      }
    });

    test('seeded layouts are deterministic', () {
      for (final layout in MeshGradientLayout.values) {
        final a =
            MeshGradientPoint.generate(colors: _colors(5), layout: layout, seed: 42);
        final b =
            MeshGradientPoint.generate(colors: _colors(5), layout: layout, seed: 42);
        expect(a, b, reason: '$layout');
      }
    });

    test('random layout varies with the seed and stays within bounds', () {
      final a = MeshGradientPoint.generate(
          colors: _colors(4), layout: MeshGradientLayout.random, seed: 1);
      final b = MeshGradientPoint.generate(
          colors: _colors(4), layout: MeshGradientLayout.random, seed: 2);
      expect(a, isNot(b));
      for (final p in [...a, ...b]) {
        expect(p.position.dx, inInclusiveRange(-0.1, 1.1));
        expect(p.position.dy, inInclusiveRange(-0.1, 1.1));
      }
    });

    test('corners layout with 4 colors maps to TL, TR, BR, BL', () {
      final colors = _colors(4);
      final points = MeshGradientPoint.generate(
          colors: colors, layout: MeshGradientLayout.corners);
      expect(points.map((p) => p.position), const [
        Offset(0, 0),
        Offset(1, 0),
        Offset(1, 1),
        Offset(0, 1),
      ]);
      expect(points.map((p) => p.color), colors);
    });

    test('radial layout centers the first color and orbits the rest', () {
      final points = MeshGradientPoint.generate(
          colors: _colors(5), layout: MeshGradientLayout.radial, seed: 9);
      expect(points.first.position, const Offset(0.5, 0.5));
      for (final p in points.skip(1)) {
        final distance = (p.position - const Offset(0.5, 0.5)).distance;
        expect(distance, inInclusiveRange(0.4, 0.6));
      }
    });

    test('diagonal layout runs from top-left to bottom-right', () {
      final points = MeshGradientPoint.generate(
          colors: _colors(4), layout: MeshGradientLayout.diagonal, seed: 5);
      for (final p in points) {
        expect(p.position.dx, inInclusiveRange(-0.2, 1.2));
        // Jitter is at most ±0.075 per axis, so points stay near the diagonal.
        expect((p.position.dx - p.position.dy).abs(), lessThanOrEqualTo(0.15));
      }
      expect(points.first.position.dx, lessThan(points.last.position.dx));
    });

    test('grid layout uses the four inset quadrants for up to 4 colors', () {
      final points = MeshGradientPoint.generate(
          colors: _colors(4), layout: MeshGradientLayout.grid);
      expect(points.map((p) => p.position), const [
        Offset(0.15, 0.15),
        Offset(0.85, 0.15),
        Offset(0.15, 0.85),
        Offset(0.85, 0.85),
      ]);
    });
  });

  group('MeshGradientPoint.corners', () {
    test('applies the inset to every corner', () {
      final points = MeshGradientPoint.corners(
        topLeft: Colors.red,
        topRight: Colors.green,
        bottomLeft: Colors.blue,
        bottomRight: Colors.yellow,
        inset: 0.1,
      );
      expect(points.map((p) => p.position), const [
        Offset(0.1, 0.1),
        Offset(0.9, 0.1),
        Offset(0.9, 0.9),
        Offset(0.1, 0.9),
      ]);
    });
  });

  group('MeshGradientPoint.lerp', () {
    const a = MeshGradientPoint(position: Offset(0, 0), color: Colors.black);
    const b = MeshGradientPoint(position: Offset(1, 1), color: Colors.white);

    test('handles null operands', () {
      expect(MeshGradientPoint.lerp(null, null, 0.5), isNull);
      expect(MeshGradientPoint.lerp(null, b, 0.5), b);
      expect(MeshGradientPoint.lerp(a, null, 0.5), a);
    });

    test('returns the endpoints at t = 0 and t = 1', () {
      expect(MeshGradientPoint.lerp(a, b, 0), a);
      expect(MeshGradientPoint.lerp(a, b, 1), b);
    });
  });

  group('MeshGradientPreset', () {
    test('preset names are unique', () {
      final names = MeshGradientPreset.all.map((p) => p.name).toSet();
      expect(names.length, MeshGradientPreset.all.length);
    });

    test('equal presets share a hashCode', () {
      const copy = MeshGradientPreset(
        name: 'Sunset',
        colors: [
          Color(0xFFFF5E3A),
          Color(0xFFFF2A68),
          Color(0xFFFFD200),
          Color(0xFF9013FE),
        ],
      );
      expect(copy, MeshGradientPreset.sunset);
      expect(copy.hashCode, MeshGradientPreset.sunset.hashCode);
    });

    test('same name with different colors is not equal', () {
      const other = MeshGradientPreset(
          name: 'Sunset', colors: [Colors.red, Colors.blue]);
      expect(other, isNot(MeshGradientPreset.sunset));
    });

    test('toPoints forwards layout and seed', () {
      expect(
        MeshGradientPreset.ocean
            .toPoints(layout: MeshGradientLayout.random, seed: 4),
        MeshGradientPoint.generate(
          colors: MeshGradientPreset.ocean.colors,
          layout: MeshGradientLayout.random,
          seed: 4,
        ),
      );
    });
  });

  group('AnimatedMeshGradient.normalizeColors', () {
    test('rejects fewer than 2 colors', () {
      expect(() => AnimatedMeshGradient.normalizeColors(const [Colors.red]),
          throwsArgumentError);
    });

    test('mirrors 2 colors into a quad', () {
      expect(
        AnimatedMeshGradient.normalizeColors(const [Colors.red, Colors.blue]),
        const [Colors.red, Colors.blue, Colors.blue, Colors.red],
      );
    });

    test('fills the 4th slot with a blend of the 1st and 3rd for 3 colors', () {
      const colors = [Colors.red, Colors.green, Colors.blue];
      expect(AnimatedMeshGradient.normalizeColors(colors), [
        Colors.red,
        Colors.green,
        Colors.blue,
        Color.lerp(Colors.red, Colors.blue, 0.5),
      ]);
    });

    test('keeps 4 colors and truncates more', () {
      final four = _colors(4);
      expect(AnimatedMeshGradient.normalizeColors(four), four);
      expect(AnimatedMeshGradient.normalizeColors(_colors(6)), _colors(4));
    });
  });

  group('Options validation', () {
    test('AnimatedMeshGradientOptions enforces targetFps range', () {
      expect(() => AnimatedMeshGradientOptions(targetFps: 5),
          throwsAssertionError);
      expect(() => AnimatedMeshGradientOptions(targetFps: 240),
          throwsAssertionError);
      expect(const AnimatedMeshGradientOptions(targetFps: null).targetFps,
          isNull);
    });

    test('StaticMeshGradientOptions rejects invalid values', () {
      expect(() => StaticMeshGradientOptions(grain: -0.1), throwsAssertionError);
      expect(() => StaticMeshGradientOptions(frequency: 0), throwsAssertionError);
      expect(() => StaticMeshGradientOptions(amplitude: 0), throwsAssertionError);
    });
  });
}
