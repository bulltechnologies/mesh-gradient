import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh_gradient/mesh_gradient.dart';

class _TestTickerProvider extends TickerProvider {
  @override
  Ticker createTicker(TickerCallback onTick) => Ticker(onTick);
}

void main() {
  group('AnimatedMeshGradientController', () {
    test('initial state and controls', () {
      final controller = AnimatedMeshGradientController(
        initialPlay: false,
        initialSpeed: 1.5,
        initialTime: 2.0,
      );

      expect(controller.isAnimating.value, isFalse);
      expect(controller.speed.value, 1.5);
      expect(controller.time.value, 2.0);

      controller.start();
      expect(controller.isAnimating.value, isTrue);

      controller.stop();
      expect(controller.isAnimating.value, isFalse);

      controller.toggle();
      expect(controller.isAnimating.value, isTrue);

      controller.reset();
      expect(controller.time.value, 0.0);

      controller.seek(10.5);
      expect(controller.time.value, 10.5);

      controller.setSpeed(3.0);
      expect(controller.speed.value, 3.0);

      controller.dispose();
    });
  });

  group('MeshGradientController', () {
    test('points initialization and setPoints', () {
      final vsync = _TestTickerProvider();
      final initialPoints = [
        const MeshGradientPoint(position: Offset(0, 0), color: Colors.red),
        const MeshGradientPoint(position: Offset(1, 1), color: Colors.blue),
      ];

      final controller = MeshGradientController(
        points: initialPoints,
        vsync: vsync,
      );

      expect(controller.points.value.length, 2);

      controller.setPoints([
        const MeshGradientPoint(position: Offset(0.5, 0.5), color: Colors.green),
        const MeshGradientPoint(position: Offset(1, 0), color: Colors.yellow),
      ]);

      expect(controller.points.value.first.color, Colors.green);
      controller.dispose();
    });
  });
}
