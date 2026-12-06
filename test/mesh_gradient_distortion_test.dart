import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mesh_gradient/mesh_gradient.dart';

/// The optional wave distortion of [AnimatedMeshGradient].
///
/// Set MESH_WAVE_FRAMES to a folder to also write rendered frames there.
void main() {
  final boundary = GlobalKey();
  const colors = <Color>[Color(0xFFDB77FF), Color(0xFF827BFF), Color(0xFFFF7B91), Color(0xFF1C1C1E)];

  Widget host(MeshGradientDistortion? distortion) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(
          key: boundary,
          child: SizedBox(
            width: 200,
            height: 320,
            child: AnimatedMeshGradient(
              colors: colors,
              options: AnimatedMeshGradientOptions(speed: 3, targetFps: 24, distortion: distortion),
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
    });
    return bytes;
  }

  /// Loads the shader (an asset read the fake clock cannot finish) and lets
  /// the gradient run for [run].
  Future<void> show(WidgetTester tester, MeshGradientDistortion? distortion, Duration run) async {
    await tester.pumpWidget(host(distortion));
    await tester.runAsync(
        () => MeshGradientShaderCache().getProgram('packages/mesh_gradient/shaders/animated_mesh_gradient.frag'));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(host(distortion));
    var elapsed = Duration.zero;
    const step = Duration(milliseconds: 42);
    while (elapsed < run) {
      await tester.pump(step);
      elapsed += step;
    }
  }

  int changed(Uint8List a, Uint8List b) {
    var count = 0;
    for (var i = 0; i < a.length; i += 4) {
      if ((a[i] - b[i]).abs() + (a[i + 1] - b[i + 1]).abs() + (a[i + 2] - b[i + 2]).abs() > 10) count++;
    }
    return count;
  }

  int opaque(Uint8List a) {
    var count = 0;
    for (var i = 3; i < a.length; i += 4) {
      if (a[i] > 0) count++;
    }
    return count;
  }

  testWidgets('the shader loads and paints the gradient', (tester) async {
    await show(tester, null, const Duration(milliseconds: 500));
    final plain = await pixels(tester, 'plain');
    expect(opaque(plain), greaterThan(200 * 320 * 0.9), reason: 'a gradient was drawn, not nothing');
  });

  testWidgets('a wave visibly bends the gradient mid-flight', (tester) async {
    // Same running time with and without the wave: the gradient underneath is
    // identical, so every difference is the wave.
    const run = Duration(milliseconds: 1260);
    await show(tester, null, run);
    final plain = await pixels(tester);
    await show(tester, const MeshGradientDistortion.vertical(), run);
    final waved = await pixels(tester, 'vertical_mid');
    expect(changed(plain, waved), greaterThan(2000));
  });

  testWidgets('strength 0 draws exactly the plain gradient', (tester) async {
    const run = Duration(milliseconds: 840);
    await show(tester, null, run);
    final plain = await pixels(tester);
    await show(tester, const MeshGradientDistortion(strength: 0), run);
    final off = await pixels(tester);
    expect(changed(plain, off), 0);
  });

  testWidgets('centre rings and horizontal waves render', (tester) async {
    for (final entry in <String, MeshGradientDistortion>{
      'center': const MeshGradientDistortion.center(),
      'horizontal': const MeshGradientDistortion.horizontal(),
      'no_aberration': const MeshGradientDistortion.vertical().copyWith(aberration: 0),
    }.entries) {
      const run = Duration(milliseconds: 1050);
      await show(tester, null, run);
      final plain = await pixels(tester);
      await show(tester, entry.value, run);
      final waved = await pixels(tester, entry.key);
      expect(changed(plain, waved), greaterThan(1000), reason: entry.key);
    }
  });

  test('options compare and copy the distortion', () {
    const a = AnimatedMeshGradientOptions(distortion: MeshGradientDistortion.vertical());
    expect(a, const AnimatedMeshGradientOptions(distortion: MeshGradientDistortion.vertical()));
    expect(a, isNot(const AnimatedMeshGradientOptions()));
    expect(a.copyWith(speed: 1).distortion, a.distortion);
    expect(a.copyWith(clearDistortion: true).distortion, isNull);
    expect(const MeshGradientDistortion().copyWith(rim: 0).rim, 0);
  });
}
