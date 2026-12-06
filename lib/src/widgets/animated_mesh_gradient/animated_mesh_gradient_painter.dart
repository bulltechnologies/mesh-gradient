import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/animated_mesh_gradient.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/animated_mesh_gradient_options.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/mesh_gradient_distortion.dart';

/// A high-performance [CustomPainter] that paints an animated mesh gradient
/// using a hardware-accelerated [FragmentShader].
///
/// Driven directly by a [ValueListenable] to repaint at the render tree level
/// with zero widget rebuilds.
class AnimatedMeshGradientPainter extends CustomPainter {
  /// Creates an [AnimatedMeshGradientPainter].
  AnimatedMeshGradientPainter({
    required this.shader,
    required this.timeNotifier,
    required this.colors,
    required this.options,
    this.seed,
    this.waveTimeNotifier,
  }) : super(repaint: timeNotifier);

  /// Binds the wave distortion's uniforms (indices 23 to 34 of
  /// `animated_mesh_gradient.frag`). A null [distortion] turns the wave off.
  static void setDistortionUniforms(FragmentShader shader, MeshGradientDistortion? distortion, double waveTime) {
    final MeshGradientDistortion? d = distortion != null && distortion.strength > 0 ? distortion : null;
    double seconds(Duration value) => value.inMicroseconds / Duration.microsecondsPerSecond;
    shader.setFloat(23, waveTime);
    shader.setFloat(24, d?.strength ?? 0.0);
    shader.setFloat(25, d == null ? 0.5 : (d.origin.x + 1) / 2);
    shader.setFloat(26, d == null ? 1.0 : (d.origin.y + 1) / 2);
    shader.setFloat(27, d?.amplitude ?? 0.0);
    shader.setFloat(28, d?.lensWidth ?? 1.0);
    shader.setFloat(29, d == null ? 1.0 : seconds(d.period));
    shader.setFloat(30, d == null ? 1.0 : seconds(d.travel));
    shader.setFloat(31, d?.aberration ?? 0.0);
    shader.setFloat(32, d?.rim ?? 0.0);
    shader.setFloat(33, d?.edgeGlow ?? 0.0);
    shader.setFloat(34, d?.edgeWidth ?? 0.0);
  }

  /// Seconds of wave time for [AnimatedMeshGradientOptions.distortion]. It is
  /// updated together with [timeNotifier], which drives repainting.
  final ValueListenable<double>? waveTimeNotifier;

  /// The fragment shader instance used to render the mesh gradient.
  final FragmentShader shader;

  /// The listenable providing the current animation timestamp.
  final ValueListenable<double>? timeNotifier;

  /// The colors to blend across the mesh gradient.
  final List<Color> colors;

  /// The animation and visual options.
  final AnimatedMeshGradientOptions options;

  /// An optional static seed value. If provided, overrides [timeNotifier].
  final double? seed;

  final Paint _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    final double time = seed ?? timeNotifier?.value ?? 0.0;

    // Uniforms:
    // 0, 1: uSize (vec2)
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);

    // 2: uTime (float)
    shader.setFloat(2, time);

    // 3, 4, 5, 6: uFrequency, uAmplitude, uSpeed, uGrain (floats)
    shader.setFloat(3, options.frequency);
    shader.setFloat(4, options.amplitude);
    shader.setFloat(5, options.speed);
    shader.setFloat(6, options.grain);

    // 7..18: uColor1..uColor4 (vec3 each)
    final normalizedColors = AnimatedMeshGradient.normalizeColors(colors);
    int index = 7;
    for (int i = 0; i < 4; i++) {
      final color = normalizedColors[i];
      shader.setFloat(index++, color.r);
      shader.setFloat(index++, color.g);
      shader.setFloat(index++, color.b);
    }

    // 19..22: uColor1Alpha..uColor4Alpha (float each)
    for (int i = 0; i < 4; i++) {
      shader.setFloat(index++, normalizedColors[i].a);
    }

    // 23..34: the optional wave distortion; strength 0 turns it off.
    setDistortionUniforms(shader, options.distortion, waveTimeNotifier?.value ?? 0.0);

    _paint.shader = shader;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      _paint,
    );
  }

  @override
  bool shouldRepaint(covariant AnimatedMeshGradientPainter oldDelegate) {
    if (oldDelegate.shader != shader) return true;
    if (oldDelegate.seed != seed) return true;
    if (oldDelegate.options != options) return true;
    if (oldDelegate.colors.length != colors.length) return true;
    for (int i = 0; i < colors.length; i++) {
      if (oldDelegate.colors[i] != colors[i]) return true;
    }
    return false;
  }
}
