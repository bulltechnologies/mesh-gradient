import 'package:flutter_test/flutter_test.dart';
import 'package:mesh_gradient/mesh_gradient.dart';

void main() {
  group('MeshGradientPreset', () {
    test('all presets are valid with at least 2 colors', () {
      expect(MeshGradientPreset.all.length, greaterThanOrEqualTo(10));
      for (final preset in MeshGradientPreset.all) {
        expect(preset.name, isNotEmpty);
        expect(preset.colors.length, greaterThanOrEqualTo(2));
      }
    });

    test('toPoints generates valid points', () {
      final points = MeshGradientPreset.sunset.toPoints();
      expect(points.length, MeshGradientPreset.sunset.colors.length);
    });

    test('preset equality', () {
      expect(MeshGradientPreset.sunset, equals(MeshGradientPreset.sunset));
      expect(MeshGradientPreset.sunset, isNot(equals(MeshGradientPreset.aurora)));
    });
  });
}
