import 'package:flutter_test/flutter_test.dart';
import 'package:mesh_gradient/mesh_gradient.dart';

void main() {
  group('AnimatedMeshGradientOptions', () {
    test('default values', () {
      const options = AnimatedMeshGradientOptions();
      expect(options.frequency, 5.0);
      expect(options.amplitude, 30.0);
      expect(options.speed, 2.0);
      expect(options.grain, 0.0);
      expect(options.targetFps, 60);
    });

    test('copyWith updates properties', () {
      const options = AnimatedMeshGradientOptions();
      final updated = options.copyWith(
        frequency: 8.0,
        amplitude: 40.0,
        speed: 3.5,
        grain: 0.25,
        targetFps: 30,
      );

      expect(updated.frequency, 8.0);
      expect(updated.amplitude, 40.0);
      expect(updated.speed, 3.5);
      expect(updated.grain, 0.25);
      expect(updated.targetFps, 30);
    });

    test('equality and hashCode', () {
      const opt1 = AnimatedMeshGradientOptions(frequency: 6.0);
      const opt2 = AnimatedMeshGradientOptions(frequency: 6.0);
      const opt3 = AnimatedMeshGradientOptions(frequency: 7.0);

      expect(opt1, equals(opt2));
      expect(opt1.hashCode, equals(opt2.hashCode));
      expect(opt1, isNot(equals(opt3)));
    });

    test('assertions for invalid values', () {
      expect(
        () => AnimatedMeshGradientOptions(grain: 1.5),
        throwsAssertionError,
      );
      expect(
        () => AnimatedMeshGradientOptions(speed: -1.0),
        throwsAssertionError,
      );
      expect(
        () => AnimatedMeshGradientOptions(frequency: 0.0),
        throwsAssertionError,
      );
    });
  });

  group('StaticMeshGradientOptions', () {
    test('default values', () {
      const options = StaticMeshGradientOptions();
      expect(options.frequency, 5.0);
      expect(options.amplitude, 30.0);
      expect(options.grain, 0.0);
      expect(options.speed, 1.0);
    });

    test('copyWith updates properties', () {
      const options = StaticMeshGradientOptions();
      final updated = options.copyWith(
        frequency: 7.0,
        grain: 0.5,
      );

      expect(updated.frequency, 7.0);
      expect(updated.amplitude, 30.0);
      expect(updated.grain, 0.5);
    });

    test('equality and hashCode', () {
      const opt1 = StaticMeshGradientOptions(grain: 0.2);
      const opt2 = StaticMeshGradientOptions(grain: 0.2);
      const opt3 = StaticMeshGradientOptions(grain: 0.3);

      expect(opt1, equals(opt2));
      expect(opt1.hashCode, equals(opt2.hashCode));
      expect(opt1, isNot(equals(opt3)));
    });
  });

  group('MeshGradientOptions', () {
    test('default values', () {
      const options = MeshGradientOptions();
      expect(options.blend, 3.0);
      expect(options.noiseIntensity, 0.2);
    });

    test('copyWith and equality', () {
      const opt1 = MeshGradientOptions(blend: 4.0);
      final opt2 = const MeshGradientOptions().copyWith(blend: 4.0);
      expect(opt1, equals(opt2));
      expect(opt1.hashCode, equals(opt2.hashCode));
    });

    test('assertions', () {
      expect(
        () => MeshGradientOptions(blend: 0.0),
        throwsAssertionError,
      );
      expect(
        () => MeshGradientOptions(noiseIntensity: 1.5),
        throwsAssertionError,
      );
    });
  });
}
