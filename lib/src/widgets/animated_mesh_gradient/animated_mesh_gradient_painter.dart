import 'dart:ui';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/animated_mesh_gradient.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/animated_mesh_gradient_options.dart';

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
  }) : super(repaint: timeNotifier);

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
