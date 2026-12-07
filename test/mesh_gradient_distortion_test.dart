import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh_gradient/mesh_gradient.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/mesh_gradient_wave_painter.dart';

/// The distortion of [AnimatedMeshGradient]: a picture of the content behind
/// it, bent by a calm, broad copy of the gradient's own field.
///
/// Set MESH_WAVE_FRAMES to a folder to also write rendered frames there.
void main() {
  const style = MeshGradientDistortion();

  group('settings', () {
    test('defaults', () {
      expect(style.strength, 1);
      expect(style.opacity, 1);
      expect(style.flow, 40);
      expect(style.flowBreadth, 0.25);
      expect(style.flowPace, 0.15);
      expect(style.flowTwist, 0.35);
      expect(style.flowAberration, 0.2);
    });

    test('options compare and copy the distortion', () {
      const a = AnimatedMeshGradientOptions(distortion: MeshGradientDistortion());
      expect(a, const AnimatedMeshGradientOptions(distortion: MeshGradientDistortion()));
      expect(a, isNot(const AnimatedMeshGradientOptions()));
      expect(a.copyWith(speed: 1).distortion, a.distortion);
      expect(a.copyWith(clearDistortion: true).distortion, isNull);
      for (final changed in <MeshGradientDistortion>[
        style.copyWith(strength: 0.5),
        style.copyWith(opacity: 0.5),
        style.copyWith(flow: 3),
        style.copyWith(flowBreadth: 0.3),
        style.copyWith(flowPace: 1),
        style.copyWith(flowTwist: 1),
        style.copyWith(flowAberration: 0),
      ]) {
        expect(changed, isNot(style));
      }
      expect(style.copyWith(flow: 3).flow, 3);
      expect(style.copyWith(strength: 0.5).hashCode, style.copyWith(strength: 0.5).hashCode);
    });

    test('scaled multiplies the push and keeps the rest', () {
      final small = style.scaled(0.5);
      expect(small.flow, style.flow / 2);
      expect(small.flowBreadth, style.flowBreadth);
      expect(small.flowPace, style.flowPace);
      expect(small.flowTwist, style.flowTwist);
    });
  });

  group('bending the content behind', () {
    final boundary = GlobalKey();
    final backdrop = MeshGradientBackdropController();
    const colors = <Color>[Color(0xFFDB77FF), Color(0xFF827BFF), Color(0xFFFF7B91), Color(0x00000000)];
    const card = Size(240, 400);
    const phone = Size(390, 844);

    // Content with sharp edges everywhere, so any bend shows.
    Widget content(Size area) {
      final rows = (area.height / 20).ceil();
      final columns = (area.width / 20).ceil();
      return Column(
        children: [
          for (var i = 0; i < rows; i++)
            Container(
              height: 20,
              color: i.isEven ? const Color(0xFF203040) : const Color(0xFFF2EEE6),
              child: Row(children: [
                for (var j = 0; j < columns; j++)
                  Container(width: 20, color: (i + j) % 3 == 0 ? const Color(0xFF3AA0FF) : null),
              ]),
            ),
        ],
      );
    }

    Widget host(MeshGradientDistortion? distortion, {bool withBackdrop = true, double speed = 3, Size area = card}) {
      return Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(
            key: boundary,
            child: SizedBox.fromSize(
              size: area,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MeshGradientBackdrop(
                    controller: backdrop,
                    color: const Color(0xFFFFFFFF),
                    child: ClipRect(
                      child: OverflowBox(
                        alignment: Alignment.topLeft,
                        maxWidth: double.infinity,
                        maxHeight: double.infinity,
                        child: content(area),
                      ),
                    ),
                  ),
                  AnimatedMeshGradient(
                    colors: colors,
                    backdrop: withBackdrop ? backdrop : null,
                    options: AnimatedMeshGradientOptions(speed: speed, targetFps: 60, distortion: distortion),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Future<Uint8List> pixels(WidgetTester tester, [String? frame]) async {
      late Uint8List bytes;
      await tester.runAsync(() async {
        final ro = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await ro.toImage(pixelRatio: 1);
        bytes = (await image.toByteData())!.buffer.asUint8List();
        final dir = Platform.environment['MESH_WAVE_FRAMES'];
        if (frame != null && dir != null) {
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$dir/$frame.png').writeAsBytesSync(png!.buffer.asUint8List());
        }
        image.dispose();
      });
      return bytes;
    }

    int changed(Uint8List a, Uint8List b) {
      var count = 0;
      for (var i = 0; i < a.length; i += 4) {
        if ((a[i] - b[i]).abs() + (a[i + 1] - b[i + 1]).abs() + (a[i + 2] - b[i + 2]).abs() > 30) count++;
      }
      return count;
    }

    Future<void> loadShaders(WidgetTester tester) async {
      await tester.runAsync(() async {
        await MeshGradientShaderCache().getProgram('packages/mesh_gradient/shaders/animated_mesh_gradient.frag');
        await MeshGradientShaderCache().getProgram('packages/mesh_gradient/shaders/mesh_gradient_wave.frag');
      });
    }

    /// Shows [distortion] from a still start, lets the picture be taken, and
    /// runs it for [run].
    Future<void> show(WidgetTester tester, MeshGradientDistortion? distortion, Duration run,
        {bool withBackdrop = true, double speed = 3, Size area = card}) async {
      // The test view is 800 x 600: give the phone a phone-sized view (at
      // the test's ratio of 3).
      if (area.height > 600) {
        tester.view.physicalSize = const Size(1200, 2700);
        addTearDown(tester.view.resetPhysicalSize);
      }
      await loadShaders(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(host(distortion?.copyWith(strength: 0), withBackdrop: withBackdrop, speed: speed, area: area));
      await tester.pump();
      await tester.pumpWidget(host(distortion, withBackdrop: withBackdrop, speed: speed, area: area));
      await tester.pump();
      // The picture is read from the layer tree off the fake clock.
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      var elapsed = Duration.zero;
      const step = Duration(milliseconds: 50);
      while (elapsed < run) {
        await tester.pump(step);
        elapsed += step;
      }
    }

    MeshGradientWavePainter? painter(WidgetTester tester) {
      for (final paint in tester.widgetList<CustomPaint>(find.byType(CustomPaint))) {
        final painter = paint.painter;
        if (painter is MeshGradientWavePainter) return painter;
      }
      return null;
    }

    /// Changed pixels between frames 100 ms apart, summed over a second, at
    /// the phone's size and Kalo's pace, with no colour drawn.
    Future<int> motion(WidgetTester tester, MeshGradientDistortion distortion, String name,
        {Duration after = const Duration(seconds: 2), double speed = 2}) async {
      await show(tester, distortion.copyWith(opacity: 0.0001), after, speed: speed, area: phone);
      var total = 0;
      var previous = await pixels(tester, '${name}_0');
      for (var i = 1; i <= 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(const Duration(milliseconds: 50));
        final next = await pixels(tester, '${name}_$i');
        total += changed(previous, next);
        previous = next;
      }
      return total;
    }

    testWidgets('without a distortion the plain gradient is drawn, as before', (tester) async {
      await show(tester, null, const Duration(milliseconds: 200));
      expect(painter(tester), isNull);
      expect(
        tester.widgetList<CustomPaint>(find.byType(CustomPaint)).any((p) => p.painter is AnimatedMeshGradientPainter),
        isTrue,
      );
    });

    testWidgets('a picture of the backdrop is taken where the gradient covers it', (tester) async {
      await show(tester, style, const Duration(milliseconds: 100));
      final picture = painter(tester)!.picture;
      expect(picture, isNotNull);
      expect(picture!.rect, Offset.zero & card);
      expect(picture.sharp.width, card.width.round() * 3, reason: "at the test view's ratio, 3");
      expect(picture.fill, const Color(0xFFFFFFFF));
    });

    testWidgets('with no bend, the picture covers the live content exactly', (tester) async {
      await show(tester, null, Duration.zero);
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(
            key: boundary,
            child: SizedBox.fromSize(
              size: card,
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.topLeft,
                  maxWidth: double.infinity,
                  maxHeight: double.infinity,
                  child: content(card),
                ),
              ),
            ),
          ),
        ),
      ));
      final live = await pixels(tester, 'live');
      await show(tester, const MeshGradientDistortion(opacity: 0.0001, flow: 0), Duration.zero);
      final pictured = await pixels(tester, 'pictured');
      expect(changed(live, pictured), lessThan(card.width * card.height * 0.01));
    });

    testWidgets('with a fill, the picture lies on it past the content', (tester) async {
      const fill = Color(0xFFE04040);
      Widget inset(MeshGradientDistortion distortion) => Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: RepaintBoundary(
                key: boundary,
                child: SizedBox.fromSize(
                  size: card,
                  child: Stack(fit: StackFit.expand, children: [
                    const ColoredBox(color: Color(0xFF000000)),
                    Padding(
                      padding: const EdgeInsets.all(40),
                      child: MeshGradientBackdrop(
                        controller: backdrop,
                        color: fill,
                        child: const ColoredBox(color: Color(0xFF2040E0)),
                      ),
                    ),
                    AnimatedMeshGradient(
                      colors: colors,
                      backdrop: backdrop,
                      options: AnimatedMeshGradientOptions(distortion: distortion),
                    ),
                  ]),
                ),
              ),
            ),
          );
      const still = MeshGradientDistortion(opacity: 0.0001, flow: 0);
      await loadShaders(tester);
      await tester.pumpWidget(inset(still.copyWith(strength: 0)));
      await tester.pump();
      await tester.pumpWidget(inset(still));
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      expect(painter(tester)!.picture!.rect, const Rect.fromLTWH(40, 40, 160, 320));
      final bytes = await pixels(tester, 'fill_around');
      int red(int x, int y) => bytes[(y * card.width.round() + x) * 4];
      expect(red(10, 10), greaterThan(200), reason: 'outside the content: the fill, not the live black');
      expect(red(120, 200), lessThan(100), reason: 'inside: the content');
    });

    testWidgets('with no bend, the gradient looks as it does without a distortion', (tester) async {
      const opacity = 0.8;
      await show(tester, const MeshGradientDistortion(opacity: opacity, flow: 0), const Duration(seconds: 1), speed: 0);
      final distorted = await pixels(tester, 'no_bend');
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(
            key: boundary,
            child: SizedBox.fromSize(
              size: card,
              child: Stack(fit: StackFit.expand, children: [
                ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.topLeft,
                    maxWidth: double.infinity,
                    maxHeight: double.infinity,
                    child: content(card),
                  ),
                ),
                Opacity(
                  opacity: opacity,
                  child: AnimatedMeshGradient(colors: colors, options: const AnimatedMeshGradientOptions(speed: 0)),
                ),
              ]),
            ),
          ),
        ),
      ));
      await tester.pump();
      final plain = await pixels(tester, 'plain_reference');
      expect(changed(distorted, plain), lessThan(card.width * card.height * 0.005));
    });

    testWidgets('the bend moves the content, and keeps moving with the gradient', (tester) async {
      const bendOnly = MeshGradientDistortion(opacity: 0.0001);
      await show(tester, bendOnly.copyWith(flow: 0), const Duration(seconds: 2), area: phone);
      final straight = await pixels(tester);
      await show(tester, bendOnly, const Duration(seconds: 2), area: phone);
      final bent = await pixels(tester, 'bend_a');
      expect(changed(straight, bent), greaterThan(phone.width * phone.height * 0.1), reason: 'the content is bent');
      await show(tester, bendOnly, const Duration(seconds: 4), area: phone);
      final later = await pixels(tester, 'bend_b');
      expect(changed(bent, later), greaterThan(phone.width * phone.height * 0.05), reason: 'and the bend drifts');

      // Without the bend nothing moves.
      await show(tester, bendOnly.copyWith(flow: 0), const Duration(seconds: 4), area: phone);
      expect(changed(straight, await pixels(tester)), 0);
    });

    testWidgets('the bend is calmer than one that follows the mesh closely', (tester) async {
      // The defaults against the same push read over a short span, at the
      // gradient's own pace and twist, which wobbles with every turn of the
      // mesh (as the bend did before, 7 December 2026).
      final calm = await motion(tester, style, 'calm');
      final busy = await motion(tester, style.copyWith(flowBreadth: 0.01, flowPace: 1, flowTwist: 1), 'busy');
      // ignore: avoid_print
      print('changed pixels over 1 s at 100 ms steps: calm $calm, busy $busy');
      expect(calm, lessThan(busy * 0.35));
    });

    testWidgets('the bend keeps moving, as much late as early', (tester) async {
      // Each second of a long run, at both of Kalo's paces: the bend must not
      // settle once the picture is in. It did (7 December 2026): its only
      // motion was the mesh's noise turn, which fell from 155k changed pixels
      // in the first second to 15k by the fifteenth.
      for (final speed in [2.0, 3.0]) {
        final seconds = <int>[];
        for (final at in [1, 4, 8, 15]) {
          seconds.add(await motion(tester, style, 'steady_${speed}_$at', after: Duration(seconds: at), speed: speed));
        }
        // ignore: avoid_print
        print('speed $speed: changed pixels in the second after 1, 4, 8, 15 s: $seconds');
        final most = seconds.reduce(math.max);
        for (final s in seconds) {
          expect(s, greaterThan(phone.width * phone.height * 0.2), reason: 'moving every second');
          expect(s, greaterThan(most * 0.4), reason: 'never settling');
        }
      }
    });

    testWidgets('without a backdrop the gradient is drawn alone', (tester) async {
      await show(tester, style, const Duration(milliseconds: 500), withBackdrop: false);
      expect(painter(tester)!.picture, isNull);
      await pixels(tester, 'no_backdrop');
    });

    testWidgets('strength 0 draws nothing and releases the picture', (tester) async {
      await show(tester, style, const Duration(milliseconds: 300));
      expect(painter(tester)!.picture, isNotNull);
      await tester.pumpWidget(host(style.copyWith(strength: 0)));
      await tester.pump();
      expect(painter(tester)!.picture, isNull);
      final off = await pixels(tester);
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(
            key: boundary,
            child: SizedBox.fromSize(
              size: card,
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.topLeft,
                  maxWidth: double.infinity,
                  maxHeight: double.infinity,
                  child: content(card),
                ),
              ),
            ),
          ),
        ),
      ));
      expect(changed(off, await pixels(tester)), 0);
    });

    testWidgets('a new picture is taken each time the strength rises again', (tester) async {
      await show(tester, style, const Duration(milliseconds: 300));
      final first = painter(tester)!.picture;
      await tester.pumpWidget(host(style.copyWith(strength: 0)));
      await tester.pump();
      await tester.pumpWidget(host(style));
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      final second = painter(tester)!.picture;
      expect(second, isNotNull);
      expect(identical(first, second), isFalse);
    });

    testWidgets('frames with colour at the phone size and on a photo card, for review', (tester) async {
      for (final ms in <int>[2000, 2500, 3000, 3500, 4000]) {
        await show(tester, const MeshGradientDistortion(opacity: 0.8), Duration(milliseconds: ms), speed: 2, area: phone);
        await pixels(tester, 'phone_$ms');
        await show(tester, const MeshGradientDistortion(opacity: 0.7).scaled(0.6), Duration(milliseconds: ms),
            speed: 3, area: card);
        await pixels(tester, 'card_$ms');
      }
    });
  });
}
