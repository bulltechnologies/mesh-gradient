import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/animated_mesh_gradient.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/animated_mesh_gradient_options.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/mesh_gradient_distortion.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/mesh_gradient_wave_front.dart';

/// The picture a wave bends: sharp, its near and far blurred copies, and
/// where it lies in the gradient. Owned by the gradient's state.
class MeshGradientWavePicture {
  MeshGradientWavePicture({required this.sharp, required this.near, required this.far, required this.rect, required this.fill});

  final ui.Image sharp;
  final ui.Image near;
  final ui.Image far;
  final Rect rect;
  final Color fill;

  void dispose() {
    sharp.dispose();
    near.dispose();
    far.dispose();
  }
}

/// Paints `mesh_gradient_wave.frag`: the mesh gradient with a
/// [MeshGradientDistortion] wave bending [picture] (or, without one, the
/// gradient alone).
class MeshGradientWavePainter extends CustomPainter {
  MeshGradientWavePainter({
    required this.shader,
    required this.timeNotifier,
    required this.waveTimeNotifier,
    required this.colors,
    required this.options,
    required this.distortion,
    required this.picture,
    required this.blank,
    this.seed,
  }) : super(repaint: Listenable.merge(<Listenable?>[timeNotifier, waveTimeNotifier]));

  /// The blur radius of the near copy, as the library's.
  static const double nearBlur = 7.0;

  final ui.FragmentShader shader;
  final ValueListenable<double>? timeNotifier;
  final ValueListenable<double>? waveTimeNotifier;
  final List<Color> colors;
  final AnimatedMeshGradientOptions options;
  final MeshGradientDistortion distortion;
  final MeshGradientWavePicture? picture;

  /// Bound to the samplers when there is no picture.
  final ui.Image blank;
  final double? seed;

  final Paint _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    if (distortion.strength <= 0 || size.isEmpty) return;
    final time = seed ?? timeNotifier?.value ?? 0.0;
    // One wave, then it rests where it settled (MeshGradientWaveFront.at
    // clamps to the duration, where nothing of it acts); or one per cycle.
    final elapsed = waveTimeNotifier?.value ?? 0.0;
    final waveSeconds = distortion.repeat ? elapsed % distortion.cycle : elapsed;
    final front = MeshGradientWaveFront.at(
      waveSeconds,
      source: MeshGradientWaveFront.sourceRect(distortion, size),
      size: size,
      style: distortion,
    );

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
    front.packed.forEach(put);
    put(distortion.amplitude);
    put(distortion.lensWidth);
    put(distortion.aberration);
    put(distortion.flow);
    put(distortion.blur);
    put(distortion.blurAhead);
    put(distortion.blurBehind);
    put(nearBlur);
    put(distortion.lead);
    put(distortion.tail);
    put(distortion.bandStrength);
    put(distortion.cornerRadius);
    put(distortion.rimWidth);
    put(distortion.rimSoftness);
    put(distortion.rimUnevenness);
    put(distortion.rimPulse);
    put(distortion.hairlineWidth);
    put(distortion.hairlineOpacity);
    put(distortion.hairlineWhite);
    put(distortion.flowAberration);
    final picture = this.picture;
    put(distortion.opacity);
    put(distortion.tint);
    put(picture == null ? 0 : 1);
    put(0);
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
    final lumps = MeshGradientWaveFront.rimLumps(front.time, size, distortion.cornerRadius, distortion.rimPulse);
    for (var l = 0; l < 7; l++) {
      put(lumps[l * 3]);
      put(lumps[l * 3 + 1]);
      put(lumps[l * 3 + 2]);
      put(0);
    }
    // Bilinear: the lens samples between pixels, and the blurred copies are
    // smaller than the area they cover.
    shader.setImageSampler(0, picture?.sharp ?? blank, filterQuality: FilterQuality.low);
    shader.setImageSampler(1, picture?.near ?? blank, filterQuality: FilterQuality.low);
    shader.setImageSampler(2, picture?.far ?? blank, filterQuality: FilterQuality.low);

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
