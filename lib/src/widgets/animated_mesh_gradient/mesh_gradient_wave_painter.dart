import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/animated_mesh_gradient.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/animated_mesh_gradient_options.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/mesh_gradient_distortion.dart';

/// The picture a distortion bends, and where it lies in the gradient. Owned
/// by the gradient's state.
class MeshGradientWavePicture {
  MeshGradientWavePicture({required this.sharp, required this.rect, required this.fill});

  final ui.Image sharp;
  final Rect rect;
  final Color fill;

  void dispose() => sharp.dispose();
}

/// Paints `mesh_gradient_wave.frag`: the mesh gradient with a
/// [MeshGradientDistortion] bending [picture] beneath it.
class MeshGradientWavePainter extends CustomPainter {
  MeshGradientWavePainter({
    required this.shader,
    required this.timeNotifier,
    required this.colors,
    required this.options,
    required this.distortion,
    required this.picture,
    required this.blank,
    this.seed,
  }) : super(repaint: timeNotifier);

  /// The most red and blue part, in pixels: wider, the five samples of the
  /// split would show as separate copies.
  static const double maxSplit = 4.0;

  final ui.FragmentShader shader;
  final ValueListenable<double>? timeNotifier;
  final List<Color> colors;
  final AnimatedMeshGradientOptions options;
  final MeshGradientDistortion distortion;
  final MeshGradientWavePicture? picture;

  /// Bound to the sampler when there is no picture.
  final ui.Image blank;
  final double? seed;

  final Paint _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    if (distortion.strength <= 0 || size.isEmpty) return;
    final time = seed ?? timeNotifier?.value ?? 0.0;

    var i = 0;
    void put(double value) => shader.setFloat(i++, value);
    put(size.width);
    put(size.height);
    put(time);
    put(options.frequency);
    put(options.amplitude);
    put(options.speed);
    put(options.grain);
    final quad = AnimatedMeshGradient.normalizeColors(colors);
    for (final color in quad) {
      put(color.r);
      put(color.g);
      put(color.b);
    }
    for (final color in quad) {
      put(color.a);
    }
    put(distortion.strength);
    put(distortion.flow);
    put(distortion.flowBreadth);
    put(distortion.flowPace);
    put(distortion.flowAberration);
    final picture = this.picture;
    put(distortion.opacity);
    put(picture == null ? 0 : 1);
    put(maxSplit);
    put(distortion.flowTwist);
    final rect = picture?.rect ?? Rect.zero;
    put(rect.left);
    put(rect.top);
    put(rect.width <= 0 ? 1 : rect.width);
    put(rect.height <= 0 ? 1 : rect.height);
    final fill = picture?.fill ?? const Color(0x00000000);
    put(fill.r * fill.a);
    put(fill.g * fill.a);
    put(fill.b * fill.a);
    put(fill.a);
    // Bilinear: the bend samples between pixels.
    shader.setImageSampler(0, picture?.sharp ?? blank, filterQuality: FilterQuality.low);

    _paint.shader = shader;
    canvas.drawRect(Offset.zero & size, _paint);
  }

  @override
  bool shouldRepaint(covariant MeshGradientWavePainter oldDelegate) {
    return oldDelegate.shader != shader ||
        oldDelegate.seed != seed ||
        oldDelegate.options != options ||
        oldDelegate.distortion != distortion ||
        oldDelegate.picture != picture ||
        !listEquals(oldDelegate.colors, colors);
  }
}
