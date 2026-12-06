import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh_gradient/mesh_gradient.dart';

const _red = Color(0xFFFF0000);
const _blue = Color(0xFF0000FF);
const _green = Color(0xFF00FF00);

List<MeshGradientPoint> _initialPoints() => const [
      MeshGradientPoint(position: Offset(0, 0), color: _red),
      MeshGradientPoint(position: Offset(1, 1), color: _blue),
    ];

void main() {
  group('MeshGradientController.setPoints', () {
    test('stores an unmodifiable copy', () {
      final controller = MeshGradientController(
        points: _initialPoints(),
        vsync: const TestVSync(),
      );
      final source = _initialPoints();
      controller.setPoints(source);

      expect(
        () => controller.points.value.add(source.first),
        throwsUnsupportedError,
      );
      controller.dispose();
    });
  });

  group('MeshGradientController.animatePoint', () {
    testWidgets('interpolates to the target and toggles isAnimating',
        (tester) async {
      final controller = MeshGradientController(
        points: _initialPoints(),
        vsync: const TestVSync(),
      );
      final animatingStates = <bool>[];
      controller.isAnimating
          .addListener(() => animatingStates.add(controller.isAnimating.value));

      var completed = false;
      controller
          .animatePoint(
            0,
            const MeshGradientPoint(position: Offset(1, 0), color: _green),
            curve: Curves.linear,
            duration: const Duration(milliseconds: 100),
          )
          .then((_) => completed = true);

      expect(controller.isAnimating.value, isTrue);

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final mid = controller.points.value[0];
      expect(mid.position.dx, closeTo(0.5, 0.01));
      expect(mid.position.dy, 0);
      // The untouched point must stay where it was.
      expect(controller.points.value[1], _initialPoints()[1]);

      await tester.pump(const Duration(milliseconds: 60));
      await tester.pump();

      expect(completed, isTrue);
      expect(controller.points.value[0].position, const Offset(1, 0));
      expect(controller.points.value[0].color, _green);
      expect(controller.isAnimating.value, isFalse);
      expect(animatingStates, [true, false]);
      controller.dispose();
    });

    test('throws for out-of-range indices', () {
      final controller = MeshGradientController(
        points: _initialPoints(),
        vsync: const TestVSync(),
      );
      const target = MeshGradientPoint(position: Offset.zero, color: _red);

      expect(controller.animatePoint(-1, target), throwsArgumentError);
      expect(controller.animatePoint(2, target), throwsArgumentError);
      expect(controller.isAnimating.value, isFalse);
      controller.dispose();
    });
  });

  group('MeshGradientController.animateSequence', () {
    testWidgets('animates every sequenced point to its target',
        (tester) async {
      final controller = MeshGradientController(
        points: _initialPoints(),
        vsync: const TestVSync(),
      );

      var completed = false;
      controller.animateSequence(
        duration: const Duration(milliseconds: 200),
        sequences: [
          AnimationSequence(
            pointIndex: 0,
            newPoint:
                const MeshGradientPoint(position: Offset(0.5, 0.5), color: _green),
            interval: const Interval(0.0, 0.5),
          ),
          AnimationSequence(
            pointIndex: 1,
            newPoint:
                const MeshGradientPoint(position: Offset(0.2, 0.8), color: _red),
            interval: const Interval(0.5, 1.0),
          ),
        ],
      ).then((_) => completed = true);

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      // First interval is finished, second has barely started.
      expect(controller.points.value[0].position, const Offset(0.5, 0.5));
      expect(controller.points.value[1].position.dx, greaterThan(0.9));

      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();

      expect(completed, isTrue);
      expect(controller.points.value, const [
        MeshGradientPoint(position: Offset(0.5, 0.5), color: _green),
        MeshGradientPoint(position: Offset(0.2, 0.8), color: _red),
      ]);
      expect(controller.isAnimating.value, isFalse);
      controller.dispose();
    });

    test('rejects duplicate point indices', () {
      final controller = MeshGradientController(
        points: _initialPoints(),
        vsync: const TestVSync(),
      );
      const target = MeshGradientPoint(position: Offset.zero, color: _red);

      expect(
        controller.animateSequence(
          duration: const Duration(milliseconds: 10),
          sequences: [
            AnimationSequence(
                pointIndex: 0, newPoint: target, interval: const Interval(0, 1)),
            AnimationSequence(
                pointIndex: 0, newPoint: target, interval: const Interval(0, 1)),
          ],
        ),
        throwsArgumentError,
      );
      // A rejected sequence must not leave the controller stuck "animating".
      expect(controller.isAnimating.value, isFalse);
    });

    test('rejects out-of-range point indices', () {
      final controller = MeshGradientController(
        points: _initialPoints(),
        vsync: const TestVSync(),
      );
      const target = MeshGradientPoint(position: Offset.zero, color: _red);

      expect(
        controller.animateSequence(
          duration: const Duration(milliseconds: 10),
          sequences: [
            AnimationSequence(
                pointIndex: 5, newPoint: target, interval: const Interval(0, 1)),
          ],
        ),
        throwsArgumentError,
      );
      expect(controller.isAnimating.value, isFalse);
    });
  });

  group('MeshGradientController convenience animations', () {
    testWidgets('animateToColors keeps positions and pads missing colors',
        (tester) async {
      final controller = MeshGradientController(
        points: _initialPoints(),
        vsync: const TestVSync(),
      );

      controller.animateToColors([_green],
          duration: const Duration(milliseconds: 100));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      expect(controller.points.value[0],
          const MeshGradientPoint(position: Offset(0, 0), color: _green));
      // No color supplied for index 1: it keeps its original color.
      expect(controller.points.value[1], _initialPoints()[1]);
      expect(controller.isAnimating.value, isFalse);
      controller.dispose();
    });

    testWidgets('randomizePositions is deterministic for a seeded Random',
        (tester) async {
      Future<List<Offset>> run() async {
        final controller = MeshGradientController(
          points: _initialPoints(),
          vsync: const TestVSync(),
        );
        controller.randomizePositions(
          duration: const Duration(milliseconds: 100),
          random: Random(7),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        final positions = controller.points.value.map((p) => p.position).toList();
        // Colors are untouched by position randomization.
        expect(controller.points.value.map((p) => p.color), [_red, _blue]);
        controller.dispose();
        return positions;
      }

      final first = await run();
      final second = await run();
      expect(first, second);
      for (final p in first) {
        expect(p.dx, inInclusiveRange(-0.2, 1.2));
        expect(p.dy, inInclusiveRange(-0.2, 1.2));
      }
    });

    testWidgets('animateToPreset only animates overlapping points',
        (tester) async {
      final controller = MeshGradientController(
        points: _initialPoints(),
        vsync: const TestVSync(),
      );

      controller.animateToPreset(
        MeshGradientPreset.sunset,
        duration: const Duration(milliseconds: 100),
        layout: MeshGradientLayout.grid,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      final expected = MeshGradientPreset.sunset
          .toPoints(layout: MeshGradientLayout.grid)
          .take(2)
          .toList();
      expect(controller.points.value, expected);
      controller.dispose();
    });
  });
}
