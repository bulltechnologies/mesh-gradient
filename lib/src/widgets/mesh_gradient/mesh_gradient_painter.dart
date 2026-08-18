import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:mesh_gradient/src/widgets/mesh_gradient/mesh_gradient_options.dart';
import 'package:mesh_gradient/src/widgets/mesh_gradient/mesh_gradient_point.dart';

/// A custom painter that paints a point-based mesh gradient using a [FragmentShader].
class MeshGradientPainter extends CustomPainter {
  /// Creates a [MeshGradientPainter].
  MeshGradientPainter({
    required this.shader,
    required this.points,
    required this.options,
  }) {
    assert(points.length <= 6, 'The number of points must not exceed 6.');
    assert(points.length >= 2,
        'There must be at least 2 points to define a mesh gradient.');
  }

  /// The fragment shader used to render the gradient.
  final FragmentShader shader;

  /// The list of points defining the mesh gradient (2 to 6 points).
  final List<MeshGradientPoint> points;

  /// The options defining blend and noise characteristics.
  final MeshGradientOptions options;

  final Paint _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    // 0, 1: uSize
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);

    // 2, 3, 4: uVars = (uBlend, uNoiseIntensity, uNumPoints)
    shader.setFloat(2, options.blend);
    shader.setFloat(3, options.noiseIntensity);
    shader.setFloat(4, points.length.toDouble());

    int j = 5;

    // Positions for up to 6 points (floats 5..16)
    for (int i = 0; i < 6; i++) {
      final pos = i < points.length ? points[i].position : Offset.zero;
      shader.setFloat(j++, pos.dx);
      shader.setFloat(j++, pos.dy);
    }

    // Colors for up to 6 points (floats 17..34)
    for (int i = 0; i < 6; i++) {
      if (i < points.length) {
        final color = points[i].color;
        shader.setFloat(j++, color.r);
        shader.setFloat(j++, color.g);
        shader.setFloat(j++, color.b);
      } else {
        shader.setFloat(j++, 0.0);
        shader.setFloat(j++, 0.0);
        shader.setFloat(j++, 0.0);
      }
    }

    _paint.shader = shader;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      _paint,
    );
  }

  @override
  bool shouldRepaint(covariant MeshGradientPainter oldDelegate) {
    if (oldDelegate.shader != shader) return true;
    if (oldDelegate.options != options) return true;
    if (oldDelegate.points.length != points.length) return true;
    for (int i = 0; i < points.length; i++) {
      if (oldDelegate.points[i] != points[i]) return true;
    }
    return false;
  }
}
