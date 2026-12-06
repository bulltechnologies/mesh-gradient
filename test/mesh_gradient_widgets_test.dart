import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh_gradient/mesh_gradient.dart';

const _pointShader = 'packages/mesh_gradient/shaders/point_mesh_gradient.frag';
const _fluidShader = 'packages/mesh_gradient/shaders/animated_mesh_gradient.frag';

const _points = [
  MeshGradientPoint(position: Offset(0, 0), color: Colors.red),
  MeshGradientPoint(position: Offset(1, 1), color: Colors.blue),
];

Future<void> _warmShaders(WidgetTester tester) async {
  await tester.runAsync(() async {
    await MeshGradientShaderCache().getProgram(_pointShader);
    await MeshGradientShaderCache().getProgram(_fluidShader);
  });
}

T _painterOf<T extends CustomPainter>(WidgetTester tester, Finder within) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(of: within, matching: find.byType(CustomPaint)).first,
  );
  return paint.painter! as T;
}

Widget _host(Widget child) => Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(width: 100, height: 100, child: child),
    );

void main() {
  group('MeshGradientShaderCache', () {
    tearDown(() => MeshGradientShaderCache().clear());

    test('is a singleton', () {
      expect(identical(MeshGradientShaderCache(), MeshGradientShaderCache()),
          isTrue);
    });

    testWidgets('createShaderSync is null until the program is loaded',
        (tester) async {
      MeshGradientShaderCache().clear();
      expect(MeshGradientShaderCache().createShaderSync(_pointShader), isNull);

      await tester.runAsync(
          () => MeshGradientShaderCache().getProgram(_pointShader));

      final a = MeshGradientShaderCache().createShaderSync(_pointShader);
      final b = MeshGradientShaderCache().createShaderSync(_pointShader);
      expect(a, isNotNull);
      // Each call yields a fresh shader so widgets can dispose their own.
      expect(identical(a, b), isFalse);
      a!.dispose();
      b!.dispose();
    });

    testWidgets('concurrent loads share one program', (tester) async {
      MeshGradientShaderCache().clear();
      final programs = await tester.runAsync(() => Future.wait([
            MeshGradientShaderCache().getProgram(_pointShader),
            MeshGradientShaderCache().getProgram(_pointShader),
          ]));
      expect(identical(programs![0], programs[1]), isTrue);
    });

    testWidgets('a failed load is not cached and can be retried',
        (tester) async {
      const missing = 'packages/mesh_gradient/shaders/missing.frag';
      Object? firstError;
      await tester.runAsync(() async {
        try {
          await MeshGradientShaderCache().getProgram(missing);
        } catch (e) {
          firstError = e;
        }
      });
      expect(firstError, isNotNull);
      expect(MeshGradientShaderCache().createShaderSync(missing), isNull);

      Object? secondError;
      await tester.runAsync(() async {
        try {
          await MeshGradientShaderCache().getProgram(missing);
        } catch (e) {
          secondError = e;
        }
      });
      // A second attempt hits the loader again rather than a stale future.
      expect(secondError, isNotNull);
    });
  });

  group('MeshGradient', () {
    test('asserts that exactly one of points or controller is given', () {
      expect(() => MeshGradient(), throwsAssertionError);
      expect(
        () => MeshGradient(
          points: _points,
          controller: MeshGradientController(
              points: _points, vsync: const TestVSync()),
        ),
        throwsAssertionError,
      );
    });

    testWidgets('shows only the child until the shader is ready',
        (tester) async {
      MeshGradientShaderCache().clear();
      await tester.pumpWidget(_host(MeshGradient(
        points: _points,
        child: const Text('child'),
      )));
      expect(find.text('child'), findsOneWidget);
      expect(
        find.descendant(
            of: find.byType(MeshGradient), matching: find.byType(CustomPaint)),
        findsNothing,
      );

      // Let the async shader load complete and the widget rebuild.
      await tester.runAsync(() =>
          MeshGradientShaderCache().getProgram(_pointShader));
      await tester.pump();
      expect(
        find.descendant(
            of: find.byType(MeshGradient), matching: find.byType(CustomPaint)),
        findsOneWidget,
      );
      expect(find.text('child'), findsOneWidget);
    });

    testWidgets('paints static points when the shader is cached',
        (tester) async {
      await _warmShaders(tester);
      await tester.pumpWidget(_host(MeshGradient(points: _points)));

      final painter =
          _painterOf<MeshGradientPainter>(tester, find.byType(MeshGradient));
      expect(painter.points, _points);
      expect(painter.options, const MeshGradientOptions());
    });

    testWidgets('repaints with controller updates', (tester) async {
      await _warmShaders(tester);
      final controller =
          MeshGradientController(points: _points, vsync: const TestVSync());
      await tester.pumpWidget(_host(MeshGradient(controller: controller)));

      const updated = [
        MeshGradientPoint(position: Offset(0.3, 0.3), color: Colors.green),
        MeshGradientPoint(position: Offset(0.7, 0.7), color: Colors.yellow),
      ];
      controller.setPoints(updated);
      await tester.pump();

      final painter =
          _painterOf<MeshGradientPainter>(tester, find.byType(MeshGradient));
      expect(painter.points, updated);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    });

    testWidgets('fromColors and preset factories generate points',
        (tester) async {
      await _warmShaders(tester);
      await tester.pumpWidget(_host(MeshGradient.preset(
        preset: MeshGradientPreset.aurora,
        layout: MeshGradientLayout.corners,
      )));
      final painter =
          _painterOf<MeshGradientPainter>(tester, find.byType(MeshGradient));
      expect(
        painter.points,
        MeshGradientPreset.aurora.toPoints(layout: MeshGradientLayout.corners),
      );
    });
  });

  group('MeshGradientPainter.shouldRepaint', () {
    testWidgets('only repaints when inputs change', (tester) async {
      await _warmShaders(tester);
      final shader = MeshGradientShaderCache().createShaderSync(_pointShader)!;
      MeshGradientPainter build(
              {List<MeshGradientPoint> points = _points,
              MeshGradientOptions options = const MeshGradientOptions()}) =>
          MeshGradientPainter(shader: shader, points: points, options: options);

      expect(build().shouldRepaint(build()), isFalse);
      expect(
        build().shouldRepaint(build(points: [
          _points[0],
          const MeshGradientPoint(position: Offset(1, 0), color: Colors.blue),
        ])),
        isTrue,
      );
      expect(
        build().shouldRepaint(
            build(options: const MeshGradientOptions(blend: 5))),
        isTrue,
      );
      expect(() => build(points: [_points[0]]), throwsAssertionError);
      expect(() => build(points: List.filled(7, _points[0])),
          throwsAssertionError);
      shader.dispose();
    });
  });

  group('AnimatedMeshGradient', () {
    test('asserts at least 2 colors', () {
      expect(() => AnimatedMeshGradient(colors: const [Colors.red]),
          throwsAssertionError);
    });

    testWidgets('advances time while running and freezes when stopped',
        (tester) async {
      await _warmShaders(tester);
      final controller = AnimatedMeshGradientController();
      await tester.pumpWidget(_host(AnimatedMeshGradient(
        colors: const [Colors.red, Colors.blue],
        controller: controller,
        options: const AnimatedMeshGradientOptions(speed: 1, targetFps: null),
      )));

      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 500));
      final afterRun = controller.time.value;
      expect(afterRun, closeTo(0.5, 0.05));

      controller.stop();
      await tester.pump(const Duration(milliseconds: 500));
      expect(controller.time.value, afterRun);

      controller.setSpeed(2);
      controller.start();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 500));
      // Options speed (1) * controller speed (2) over ~0.5s ≈ +1.0.
      expect(controller.time.value, closeTo(afterRun + 1.0, 0.1));

      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    });

    testWidgets('controller seek is reflected in the painter',
        (tester) async {
      await _warmShaders(tester);
      final controller = AnimatedMeshGradientController(initialPlay: false);
      await tester.pumpWidget(_host(AnimatedMeshGradient(
        colors: const [Colors.red, Colors.blue],
        controller: controller,
      )));

      controller.seek(12.5);
      await tester.pump();
      final painter = _painterOf<AnimatedMeshGradientPainter>(
          tester, find.byType(AnimatedMeshGradient));
      expect(painter.timeNotifier!.value, 12.5);

      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    });

    testWidgets('targetFps throttles time updates', (tester) async {
      await _warmShaders(tester);
      final controller = AnimatedMeshGradientController();
      await tester.pumpWidget(_host(AnimatedMeshGradient(
        colors: const [Colors.red, Colors.blue],
        controller: controller,
        options: const AnimatedMeshGradientOptions(speed: 1, targetFps: 10),
      )));

      await tester.pump(const Duration(milliseconds: 16));
      // 50ms is below the 100ms frame budget at 10 fps: no update yet.
      await tester.pump(const Duration(milliseconds: 50));
      expect(controller.time.value, 0);
      await tester.pump(const Duration(milliseconds: 60));
      expect(controller.time.value, greaterThan(0));

      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    });

    testWidgets('a seed renders a static frame without ticking',
        (tester) async {
      await _warmShaders(tester);
      await tester.pumpWidget(_host(AnimatedMeshGradient(
        colors: const [Colors.red, Colors.blue],
        seed: 3,
      )));
      final painter = _painterOf<AnimatedMeshGradientPainter>(
          tester, find.byType(AnimatedMeshGradient));
      expect(painter.seed, 3);
      expect(painter.timeNotifier, isNull);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('clearing the seed starts the animation', (tester) async {
      await _warmShaders(tester);
      final controller = AnimatedMeshGradientController();
      await tester.pumpWidget(_host(AnimatedMeshGradient(
        colors: const [Colors.red, Colors.blue],
        controller: controller,
        seed: 2,
        options: const AnimatedMeshGradientOptions(speed: 1, targetFps: null),
      )));

      await tester.pumpWidget(_host(AnimatedMeshGradient(
        colors: const [Colors.red, Colors.blue],
        controller: controller,
        options: const AnimatedMeshGradientOptions(speed: 1, targetFps: null),
      )));
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 500));

      expect(controller.time.value, greaterThan(2));

      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    });

    testWidgets('swapping controllers detaches the old one', (tester) async {
      await _warmShaders(tester);
      final first = AnimatedMeshGradientController(initialPlay: false);
      final second = AnimatedMeshGradientController(initialPlay: false);
      Widget build(AnimatedMeshGradientController c) => _host(
          AnimatedMeshGradient(
              colors: const [Colors.red, Colors.blue], controller: c));

      await tester.pumpWidget(build(first));
      await tester.pumpWidget(build(second));

      first.seek(99);
      await tester.pump();
      final painter = _painterOf<AnimatedMeshGradientPainter>(
          tester, find.byType(AnimatedMeshGradient));
      expect(painter.timeNotifier!.value, isNot(99));

      second.seek(7);
      await tester.pump();
      expect(painter.timeNotifier!.value, 7);

      await tester.pumpWidget(const SizedBox());
      first.dispose();
      second.dispose();
    });
  });

  group('StaticMeshGradient', () {
    testWidgets('paints fluid colors with the given seed', (tester) async {
      await _warmShaders(tester);
      await tester.pumpWidget(_host(StaticMeshGradient.preset(
        preset: MeshGradientPreset.candy,
        seed: 4,
      )));
      final painter = _painterOf<StaticMeshGradientPainter>(
          tester, find.byType(StaticMeshGradient));
      expect(painter.colors, MeshGradientPreset.candy.colors);
      expect(painter.seed, 4);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('auto delegates to a point-based MeshGradient',
        (tester) async {
      await _warmShaders(tester);
      await tester.pumpWidget(_host(StaticMeshGradient.auto(
        colors: const [Colors.red, Colors.green, Colors.blue],
        layout: MeshGradientLayout.grid,
        child: const Text('over'),
      )));
      expect(find.byType(MeshGradient), findsOneWidget);
      expect(find.text('over'), findsOneWidget);
      final painter =
          _painterOf<MeshGradientPainter>(tester, find.byType(MeshGradient));
      expect(painter.points.length, 3);
    });

    testWidgets('StaticMeshGradientPainter.shouldRepaint tracks inputs',
        (tester) async {
      await _warmShaders(tester);
      final shader = MeshGradientShaderCache().createShaderSync(_fluidShader)!;
      StaticMeshGradientPainter build({double seed = 0}) =>
          StaticMeshGradientPainter(
            shader: shader,
            colors: const [Colors.red, Colors.blue],
            options: const StaticMeshGradientOptions(),
            seed: seed,
          );
      expect(build().shouldRepaint(build()), isFalse);
      expect(build().shouldRepaint(build(seed: 1)), isTrue);
      shader.dispose();
    });
  });
}
