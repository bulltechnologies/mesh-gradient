import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/animated_mesh_gradient.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/animated_mesh_gradient_painter.dart';
import 'package:mesh_gradient/src/widgets/static_mesh_gradient/static_mesh_gradient_options.dart';

/// A painter that renders a static fluid mesh gradient using a [FragmentShader].
class StaticMeshGradientPainter extends CustomPainter {
  /// Creates a [StaticMeshGradientPainter].
  StaticMeshGradientPainter({
    required this.shader,
    required this.colors,
    required this.options,
    this.seed = 0.0,
  });

  /// The fragment shader used to render the mesh gradient.
  final FragmentShader shader;

  /// The colors to blend across the gradient.
  final List<Color> colors;

  /// Options configuring frequency, amplitude, and grain.
  final StaticMeshGradientOptions options;

  /// The seed / phase offset determining the shape of the static gradient.
  final double seed;

  final Paint _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    // 0, 1: uSize (vec2)
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);

    // 2: uTime (seed)
    shader.setFloat(2, seed);

    // 3..6: uFrequency, uAmplitude, uSpeed, uGrain
    shader.setFloat(3, options.frequency);
    shader.setFloat(4, options.amplitude);
    shader.setFloat(5, options.speed);
    shader.setFloat(6, options.grain);

    // 7..18: 4 colors RGB
    final normalized = AnimatedMeshGradient.normalizeColors(colors);
    int index = 7;
    for (int i = 0; i < 4; i++) {
      final color = normalized[i];
      shader.setFloat(index++, color.r);
      shader.setFloat(index++, color.g);
      shader.setFloat(index++, color.b);
    }

    // 19..22: 4 colors Alpha
    for (int i = 0; i < 4; i++) {
      shader.setFloat(index++, normalized[i].a);
    }

    // 23..34: this shader's wave distortion, always off for a static gradient.
    AnimatedMeshGradientPainter.setDistortionUniforms(shader, null, 0.0);

    _paint.shader = shader;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      _paint,
    );
  }

  @override
  bool shouldRepaint(covariant StaticMeshGradientPainter oldDelegate) {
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
