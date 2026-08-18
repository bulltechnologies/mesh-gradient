import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh_gradient/mesh_gradient.dart';

void main() {
  group('MeshGradientPoint', () {
    test('creation and equality', () {
      const p1 = MeshGradientPoint(
        position: Offset(0.2, 0.4),
        color: Colors.red,
      );
      const p2 = MeshGradientPoint(
        position: Offset(0.2, 0.4),
        color: Colors.red,
      );
      const p3 = MeshGradientPoint(
        position: Offset(0.3, 0.4),
        color: Colors.red,
      );

      expect(p1, equals(p2));
      expect(p1.hashCode, equals(p2.hashCode));
      expect(p1, isNot(equals(p3)));
    });

    test('copyWith works', () {
      const p1 = MeshGradientPoint(
        position: Offset(0.1, 0.1),
        color: Colors.blue,
      );
      final p2 = p1.copyWith(color: Colors.green);
      expect(p2.position, const Offset(0.1, 0.1));
      expect(p2.color, Colors.green);
    });

    test('lerp interpolates position and color', () {
      const p1 = MeshGradientPoint(
        position: Offset(0.0, 0.0),
        color: Color(0xFF000000),
      );
      const p2 = MeshGradientPoint(
        position: Offset(1.0, 1.0),
        color: Color(0xFFFFFFFF),
      );

      final mid = MeshGradientPoint.lerp(p1, p2, 0.5);
      expect(mid?.position, const Offset(0.5, 0.5));
      expect(mid?.color, Color.lerp(p1.color, p2.color, 0.5));
    });

    test('corners generator creates 4 points', () {
      final points = MeshGradientPoint.corners(
        topLeft: Colors.red,
        topRight: Colors.green,
        bottomLeft: Colors.blue,
        bottomRight: Colors.yellow,
      );

      expect(points.length, 4);
      expect(points[0].position, const Offset(0.0, 0.0));
      expect(points[0].color, Colors.red);
      expect(points[1].position, const Offset(1.0, 0.0));
      expect(points[1].color, Colors.green);
      expect(points[2].position, const Offset(1.0, 1.0));
      expect(points[2].color, Colors.yellow);
      expect(points[3].position, const Offset(0.0, 1.0));
      expect(points[3].color, Colors.blue);
    });

    test('generate supports all layout modes', () {
      const colors = [
        Colors.red,
        Colors.blue,
        Colors.green,
        Colors.yellow,
      ];

      for (final layout in MeshGradientLayout.values) {
        final points = MeshGradientPoint.generate(
          colors: colors,
          layout: layout,
          seed: 42,
        );
        expect(points.length, 4);
        for (final p in points) {
          expect(p.position, isNotNull);
          expect(p.color, isNotNull);
        }
      }
    });

    test('generate with 2 to 6 colors', () {
      for (int count = 2; count <= 6; count++) {
        final colors = List.generate(
          count,
          (i) => Color.fromARGB(255, i * 40, i * 30, i * 20),
        );
        final points = MeshGradientPoint.generate(
          colors: colors,
          layout: MeshGradientLayout.organic,
        );
        expect(points.length, count);
      }
    });
  });
}
