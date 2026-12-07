import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh_gradient/mesh_gradient.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/mesh_gradient_wave_front.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/mesh_gradient_wave_painter.dart';

/// The distortion wave of [AnimatedMeshGradient], ported from Libraries.dev
/// distortion-waves: its model, and the picture of the content behind it
/// that it bends.
///
/// Set MESH_WAVE_FRAMES to a folder to also write rendered frames there.
void main() {
  const style = MeshGradientDistortion.vertical();
  const size = Size(390, 844);
  final source = MeshGradientWaveFront.sourceRect(style, size);

  group('wave model', () {
    test('the vertical wave lasts as the library computes it', () {
      // anticipation + max(travel * 0.6, linger + rimFade, linger + hairlineLinger + hairlineFade)
      expect(style.duration, closeTo(0.5 + (-0.35 + 0.47 + 3.0), 1e-9));
      expect(const MeshGradientDistortion.center().duration, closeTo(0.25 + (-0.35 + 0.96 + 3.0), 1e-9));
    });

    test('the source is a pill at the origin, spanning the width less 16 a side', () {
      expect(source.width, 390 - 32);
      expect(source.height, 52);
      expect(source.center, const Offset(195, 844));
    });

    test('nothing acts at either end, so the loop has no seam', () {
      for (final seconds in <double>[0, style.duration]) {
        final front = MeshGradientWaveFront.at(seconds, source: source, size: size, style: style);
        expect(front.energy, closeTo(0, 1e-9), reason: 'energy at $seconds');
        expect(front.gravity, closeTo(0, 1e-9), reason: 'gravity at $seconds');
        expect(front.glow, closeTo(0, 1e-9), reason: 'glow at $seconds');
        expect(front.rim, closeTo(0, 1e-9), reason: 'rim at $seconds');
      }
    });

    test('gravity pulls in the anticipation and lets go after the launch', () {
      final gathered = MeshGradientWaveFront.at(style.anticipation, source: source, size: size, style: style);
      expect(gathered.gravity, closeTo(style.pull, 1e-6));
      expect(gathered.launched, isFalse);
      final gone = MeshGradientWaveFront.at(style.anticipation + 0.3, source: source, size: size, style: style);
      expect(gone.gravity, 0);
      expect(gone.launched, isTrue);
    });

    test('the front leaves the source, crosses the area and clears it', () {
      var last = -double.infinity;
      for (var t = style.anticipation; t <= style.anticipation + style.travel; t += 0.05) {
        final front = MeshGradientWaveFront.at(t, source: source, size: size, style: style);
        expect(front.radius, greaterThanOrEqualTo(last));
        last = front.radius;
      }
      final start = MeshGradientWaveFront.at(style.anticipation, source: source, size: size, style: style);
      expect(start.radius, closeTo(26, 1e-6), reason: 'the source outline: half its height');
      expect(start.spine, closeTo((390 - 32) / 2 - 26, 1e-6));
      final end = MeshGradientWaveFront.at(style.anticipation + style.travel, source: source, size: size, style: style);
      expect(end.hasCleared, isTrue);
      expect(end.spine, 0, reason: 'the pill has opened into an arc');
    });

    test('the swell peaks in flight', () {
      final flying = MeshGradientWaveFront.at(style.anticipation + 0.2, source: source, size: size, style: style);
      expect(flying.energy, greaterThan(0.9));
      expect(flying.glow, greaterThan(0.9));
    });

    test('the field is packed in the library order, padded to 20', () {
      final front = MeshGradientWaveFront.at(1, source: source, size: size, style: style);
      final packed = front.packed;
      expect(packed, hasLength(20));
      expect(packed.sublist(0, 4), <double>[front.origin.dx, front.origin.dy, front.spine, front.radius]);
      expect(packed[8], size.width);
      expect(packed[9], size.height);
      expect(packed[12], front.clearRadius);
      expect(packed[18], front.hairClearRadius);
    });

    test('the edge lumps are seven fixed triplets', () {
      final a = MeshGradientWaveFront.rimLumps(1.5, size, 62, 0.6);
      expect(a, hasLength(21));
      expect(MeshGradientWaveFront.rimLumps(1.5, size, 62, 0.6), a);
      for (var i = 0; i < 7; i++) {
        expect(a[i * 3 + 1], greaterThan(0), reason: 'length');
        expect(a[i * 3 + 2], greaterThan(0), reason: 'depth');
      }
    });

    test('easing matches CSS cubic-bezier at its ends and midpoint', () {
      const linear = MeshGradientWaveEasing(0, 0, 1, 1);
      expect(linear.transform(0.5), closeTo(0.5, 1e-4));
      expect(style.easing.transform(0), 0);
      expect(style.easing.transform(1), 1);
      expect(style.easing.transform(0.3), greaterThan(0.6), reason: 'leaves at full speed');
    });

    test('options compare and copy the distortion', () {
      const a = AnimatedMeshGradientOptions(distortion: MeshGradientDistortion.vertical());
      expect(a, const AnimatedMeshGradientOptions(distortion: MeshGradientDistortion.vertical()));
      expect(a, isNot(const AnimatedMeshGradientOptions()));
      expect(a.copyWith(speed: 1).distortion, a.distortion);
      expect(a.copyWith(clearDistortion: true).distortion, isNull);
      expect(style.copyWith(aberration: 0).aberration, 0);
      expect(style.copyWith(strength: 0.5), isNot(style));
      expect(style.repeat, isFalse, reason: 'one wave by default');
      expect(style.tint, 1, reason: 'the gradient keeps its own look by default');
      expect(style.copyWith(repeat: true).repeat, isTrue);
      expect(style.copyWith(flow: 3, flowAberration: 0).flow, 3);
      expect(style.copyWith(flow: 3), isNot(style));
      expect(style.copyWith(flowAberration: 0), isNot(style));
      expect(style.copyWith(strength: 0.5).hashCode, style.copyWith(strength: 0.5).hashCode);
    });

    test('scaled multiplies lengths and keeps times and the area', () {
      final half = style.scaled(0.5);
      expect(half.amplitude, style.amplitude / 2);
      expect(half.tail, style.tail / 2);
      expect(half.rimSoftness, style.rimSoftness / 2);
      expect(half.flow, style.flow / 2);
      expect(half.travel, style.travel);
      expect(half.cornerRadius, style.cornerRadius);
      expect(half.sourceSize, style.sourceSize);
    });
  });

  group('bending the content behind', () {
    final boundary = GlobalKey();
    final backdrop = MeshGradientBackdropController();
    const colors = <Color>[Color(0xFFDB77FF), Color(0xFF827BFF), Color(0xFFFF7B91), Color(0x00000000)];
    const area = Size(240, 400);

    // Content with sharp edges everywhere, so any bend shows.
    Widget content() {
      return Column(
        children: [
          for (var i = 0; i < 20; i++)
            Container(
              height: 20,
              color: i.isEven ? const Color(0xFF203040) : const Color(0xFFF2EEE6),
              child: Row(children: [
                for (var j = 0; j < 12; j++)
                  Container(width: 20, color: (i + j) % 3 == 0 ? const Color(0xFF3AA0FF) : null),
              ]),
            ),
        ],
      );
    }

    Widget host(MeshGradientDistortion? distortion, {bool withBackdrop = true, double speed = 3}) {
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
                  MeshGradientBackdrop(controller: backdrop, color: const Color(0xFFFFFFFF), child: content()),
                  AnimatedMeshGradient(
                    colors: colors,
                    backdrop: withBackdrop ? backdrop : null,
                    options: AnimatedMeshGradientOptions(speed: speed, targetFps: 24, distortion: distortion),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Future<ui.Image> grab(WidgetTester tester) async {
      late ui.Image image;
      await tester.runAsync(() async {
        final ro = boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        image = await ro.toImage(pixelRatio: 1);
      });
      return image;
    }

    Future<Uint8List> pixels(WidgetTester tester, [String? frame]) async {
      final image = await grab(tester);
      late Uint8List bytes;
      await tester.runAsync(() async {
        bytes = (await image.toByteData())!.buffer.asUint8List();
        final dir = Platform.environment['MESH_WAVE_FRAMES'];
        if (frame != null && dir != null) {
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          File('$dir/$frame.png').writeAsBytesSync(png!.buffer.asUint8List());
        }
      });
      image.dispose();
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
    /// runs the wave for [run].
    Future<void> show(WidgetTester tester, MeshGradientDistortion? distortion, Duration run,
        {bool withBackdrop = true, double speed = 3}) async {
      await loadShaders(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(host(distortion?.copyWith(strength: 0), withBackdrop: withBackdrop, speed: speed));
      await tester.pump();
      await tester.pumpWidget(host(distortion, withBackdrop: withBackdrop, speed: speed));
      await tester.pump();
      // The picture is read from the layer tree off the fake clock.
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      var elapsed = Duration.zero;
      const step = Duration(milliseconds: 42);
      while (elapsed < run) {
        await tester.pump(step);
        elapsed += step;
      }
    }

    MeshGradientWavePainter? wavePainter(WidgetTester tester) {
      for (final paint in tester.widgetList<CustomPaint>(find.byType(CustomPaint))) {
        final painter = paint.painter;
        if (painter is MeshGradientWavePainter) return painter;
      }
      return null;
    }

    testWidgets('without a distortion the plain gradient is drawn, as before', (tester) async {
      await show(tester, null, const Duration(milliseconds: 200));
      expect(wavePainter(tester), isNull);
      expect(
        tester.widgetList<CustomPaint>(find.byType(CustomPaint)).any((p) => p.painter is AnimatedMeshGradientPainter),
        isTrue,
      );
    });

    testWidgets('a picture of the backdrop is taken where the gradient covers it', (tester) async {
      await show(tester, style, const Duration(milliseconds: 100));
      final picture = wavePainter(tester)!.picture;
      expect(picture, isNotNull);
      expect(picture!.rect, Offset.zero & area);
      expect(picture.sharp.width, area.width.round() * 3, reason: "at the test view's ratio, 3");
      expect(picture.near.width, (area.width * 3 * 0.5).round(), reason: 'near copy at half size');
      expect(picture.far.width, (area.width * 3 * 0.25).round(), reason: 'far copy at a quarter');
      expect(picture.fill, const Color(0xFFFFFFFF));
    });

    testWidgets('in flight the wave bends the content, not only the colour', (tester) async {
      // No colour at all: any change is the bend.
      const bendOnly = MeshGradientDistortion(tint: 0, opacity: 0.0001, rimStrength: 0, hairlineOpacity: 0);
      await show(tester, bendOnly, const Duration(milliseconds: 60));
      final still = await pixels(tester, 'bend_only_start');
      await show(tester, bendOnly, const Duration(milliseconds: 1000));
      final bent = await pixels(tester, 'bend_only_flight');
      expect(changed(still, bent), greaterThan(4000), reason: 'the stripes moved under the front');
    });

    testWidgets('before the launch the picture lines up with the live content', (tester) async {
      // No flow: it bends the picture from the first frame.
      const bendOnly = MeshGradientDistortion(tint: 0, opacity: 0.0001, rimStrength: 0, hairlineOpacity: 0, flow: 0);
      await show(tester, null, Duration.zero);
      // The live content alone: the plain gradient is see-through at colour 4.
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(
            key: boundary,
            child: SizedBox.fromSize(size: area, child: content()),
          ),
        ),
      ));
      final live = await pixels(tester, 'live');
      await show(tester, bendOnly, Duration.zero);
      final pictured = await pixels(tester, 'pictured_start');
      expect(changed(live, pictured), lessThan(area.width * area.height * 0.01),
          reason: 'at time 0 nothing is bent, so the picture covers the content exactly');
    });

    testWidgets('with a fill, the picture lies on it past the content, with no box edge', (tester) async {
      const bendOnly = MeshGradientDistortion(tint: 0, opacity: 0.0001, rimStrength: 0, hairlineOpacity: 0, flow: 0);
      const fill = Color(0xFFE04040);
      Widget inset(MeshGradientDistortion distortion) => Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: RepaintBoundary(
                key: boundary,
                child: SizedBox.fromSize(
                  size: area,
                  child: Stack(fit: StackFit.expand, children: [
                    const ColoredBox(color: Color(0xFF000000)),
                    Padding(
                      padding: const EdgeInsets.all(40),
                      child: MeshGradientBackdrop(
                        controller: backdrop,
                        color: fill,
                        child: ClipRect(
                          child: OverflowBox(
                            alignment: Alignment.topLeft,
                            maxWidth: double.infinity,
                            maxHeight: double.infinity,
                            child: content(),
                          ),
                        ),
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
      await loadShaders(tester);
      await tester.pumpWidget(inset(bendOnly.copyWith(strength: 0)));
      await tester.pump();
      await tester.pumpWidget(inset(bendOnly));
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      final picture = wavePainter(tester)!.picture!;
      expect(picture.rect, const Rect.fromLTWH(40, 40, 160, 320));
      final bytes = await pixels(tester, 'fill_around');
      int at(int x, int y) => bytes[(y * area.width.round() + x) * 4];
      expect(at(10, 10), greaterThan(200), reason: 'outside the content: the fill (red), not the live black');
      expect(at(120, 200), isNot(greaterThan(200)), reason: 'inside: the content');
    });

    testWidgets('frames of the full look, with colour, for review', (tester) async {
      final frames = <String, MeshGradientDistortion>{
        'vertical': const MeshGradientDistortion.vertical(),
        'center': const MeshGradientDistortion.center(),
        'horizontal': const MeshGradientDistortion.horizontal(),
      };
      for (final entry in frames.entries) {
        for (final ms in <int>[300, 700, 1100, 1700, 2600]) {
          await show(tester, entry.value, Duration(milliseconds: ms));
          await pixels(tester, '${entry.key}_$ms');
        }
      }
    });

    // The wave takes about 3.6 s; well after it, only the flow acts.
    const settled = Duration(milliseconds: 4600);

    testWidgets('once the wave has settled, the gradient looks as it does without a distortion', (tester) async {
      // A still gradient (speed 0) at time 0 in both, and no flow: what is
      // left must be the plain gradient at the distortion's opacity over the
      // content, as Kalo drew it before the wave existed.
      const opacity = 0.8;
      await show(tester, const MeshGradientDistortion(opacity: opacity, flow: 0), settled, speed: 0);
      final distorted = await pixels(tester, 'settled_no_flow');
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(
            key: boundary,
            child: SizedBox.fromSize(
              size: area,
              child: Stack(fit: StackFit.expand, children: [
                content(),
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
      expect(changed(distorted, plain), lessThan(area.width * area.height * 0.005));
    });

    testWidgets('the wave plays once, then rests; with repeat it comes back', (tester) async {
      // A still gradient and no flow, so only the wave can change anything.
      const once = MeshGradientDistortion(flow: 0);
      await show(tester, once, settled, speed: 0);
      final rested = await pixels(tester);
      await show(tester, once, settled + const Duration(milliseconds: 1500), speed: 0);
      final later = await pixels(tester);
      expect(changed(rested, later), 0, reason: 'nothing moves once the wave has settled');

      final again = once.copyWith(repeat: true);
      await show(tester, again, settled, speed: 0);
      final first = await pixels(tester);
      await show(tester, again, settled + const Duration(milliseconds: 1500), speed: 0);
      final second = await pixels(tester);
      expect(changed(first, second), greaterThan(1000), reason: 'a second wave is in flight');
    });

    testWidgets('after the wave, the flow keeps bending the content as the gradient moves', (tester) async {
      // No colour, so any change is the content moving.
      const bendOnly = MeshGradientDistortion(tint: 0, opacity: 0.0001, rimStrength: 0, hairlineOpacity: 0);
      await show(tester, bendOnly, settled);
      final a = await pixels(tester, 'flow_a');
      await show(tester, bendOnly, settled + const Duration(milliseconds: 500));
      final b = await pixels(tester, 'flow_b');
      expect(changed(a, b), greaterThan(1500), reason: 'the bend moved with the bands');

      // The same without the flow: the content rests.
      final still = bendOnly.copyWith(flow: 0);
      await show(tester, still, settled);
      final c = await pixels(tester);
      await show(tester, still, settled + const Duration(milliseconds: 500));
      final d = await pixels(tester);
      expect(changed(c, d), 0);
    });

    testWidgets('frames of the flow with the gradient, for review', (tester) async {
      for (final ms in <int>[4600, 5000, 5400, 5800]) {
        await show(tester, const MeshGradientDistortion(), Duration(milliseconds: ms));
        await pixels(tester, 'flow_full_$ms');
        await show(tester, const MeshGradientDistortion(flow: 0), Duration(milliseconds: ms));
        await pixels(tester, 'flow_none_$ms');
      }
    });

    testWidgets('without a backdrop only the wave colour shows', (tester) async {
      await show(tester, style, const Duration(milliseconds: 1000), withBackdrop: false);
      expect(wavePainter(tester)!.picture, isNull);
      await pixels(tester, 'no_backdrop');
    });

    testWidgets('strength 0 draws nothing and releases the picture', (tester) async {
      await show(tester, style, const Duration(milliseconds: 300));
      expect(wavePainter(tester)!.picture, isNotNull);
      await tester.pumpWidget(host(style.copyWith(strength: 0)));
      await tester.pump();
      expect(wavePainter(tester)!.picture, isNull);
      // Only the live content shows.
      final off = await pixels(tester);
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: RepaintBoundary(key: boundary, child: SizedBox.fromSize(size: area, child: content()))),
      ));
      final live = await pixels(tester);
      expect(changed(off, live), 0);
    });

    testWidgets('a new picture is taken each time the strength rises again', (tester) async {
      await show(tester, style, const Duration(milliseconds: 300));
      final first = wavePainter(tester)!.picture;
      await tester.pumpWidget(host(style.copyWith(strength: 0)));
      await tester.pump();
      await tester.pumpWidget(host(style));
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pump();
      final second = wavePainter(tester)!.picture;
      expect(second, isNotNull);
      expect(identical(first, second), isFalse);
    });
  });
}
