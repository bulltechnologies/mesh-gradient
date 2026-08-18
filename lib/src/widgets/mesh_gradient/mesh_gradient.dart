import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:mesh_gradient/src/cache/mesh_gradient_shader_cache.dart';
import 'package:mesh_gradient/src/models/mesh_gradient_layout.dart';
import 'package:mesh_gradient/src/models/mesh_gradient_preset.dart';
import 'package:mesh_gradient/src/widgets/mesh_gradient/mesh_gradient_controller.dart';
import 'package:mesh_gradient/src/widgets/mesh_gradient/mesh_gradient_options.dart';
import 'package:mesh_gradient/src/widgets/mesh_gradient/mesh_gradient_painter.dart';
import 'package:mesh_gradient/src/widgets/mesh_gradient/mesh_gradient_point.dart';

/// A widget that paints a customizable point-based mesh gradient using a custom shader.
///
/// Can be configured statically with [points] or animated dynamically with a [controller].
/// Alternatively, [MeshGradient.fromColors] and [MeshGradient.preset] generate point
/// meshes automatically from colors or curated presets.
class MeshGradient extends StatefulWidget {
  /// Creates a [MeshGradient] configured via [points] or an animated [controller].
  MeshGradient({
    super.key,
    this.points,
    this.controller,
    this.options = const MeshGradientOptions(),
    this.child,
  }) {
    assert(
      (points != null && controller == null) ||
          (controller != null && points == null),
      'You must provide either points or a controller, but not both.',
    );
  }

  /// Automatically generates a [MeshGradient] from a list of [colors] using a [layout] strategy.
  factory MeshGradient.fromColors({
    Key? key,
    required List<Color> colors,
    MeshGradientLayout layout = MeshGradientLayout.organic,
    MeshGradientOptions options = const MeshGradientOptions(),
    Widget? child,
    int? seed,
  }) {
    final generatedPoints = MeshGradientPoint.generate(
      colors: colors,
      layout: layout,
      seed: seed,
    );
    return MeshGradient(
      key: key,
      points: generatedPoints,
      options: options,
      child: child,
    );
  }

  /// Automatically generates a [MeshGradient] from a curated [MeshGradientPreset].
  factory MeshGradient.preset({
    Key? key,
    required MeshGradientPreset preset,
    MeshGradientLayout layout = MeshGradientLayout.organic,
    MeshGradientOptions options = const MeshGradientOptions(),
    Widget? child,
    int? seed,
  }) {
    return MeshGradient.fromColors(
      key: key,
      colors: preset.colors,
      layout: layout,
      options: options,
      seed: seed,
      child: child,
    );
  }

  /// The list of static points defining the mesh gradient (2 to 6 points).
  final List<MeshGradientPoint>? points;

  /// The child widget displayed on top of the gradient.
  final Widget? child;

  /// Options configuring blend falloff and noise intensity.
  final MeshGradientOptions options;

  /// The controller used to dynamically animate the mesh gradient points.
  final MeshGradientController? controller;

  @override
  State<MeshGradient> createState() => _MeshGradientState();
}

class _MeshGradientState extends State<MeshGradient> {
  static const String _shaderAssetPath =
      'packages/mesh_gradient/shaders/point_mesh_gradient.frag';

  FragmentShader? _shader;

  @override
  void initState() {
    super.initState();
    _loadShader();
  }

  void _loadShader() {
    final cached = MeshGradientShaderCache().createShaderSync(_shaderAssetPath);
    if (cached != null) {
      _shader = cached;
      return;
    }

    MeshGradientShaderCache().createShader(_shaderAssetPath).then((shader) {
      if (mounted) {
        setState(() {
          _shader = shader;
        });
      }
    });
  }

  @override
  void dispose() {
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_shader == null) {
      return widget.child ?? const SizedBox.shrink();
    }

    if (widget.controller != null) {
      return RepaintBoundary(
        child: ValueListenableBuilder<List<MeshGradientPoint>>(
          valueListenable: widget.controller!.points,
          child: widget.child,
          builder: (context, points, child) {
            return CustomPaint(
              willChange: true,
              painter: MeshGradientPainter(
                shader: _shader!,
                points: points,
                options: widget.options,
              ),
              child: child,
            );
          },
        ),
      );
    }

    return RepaintBoundary(
      child: CustomPaint(
        willChange: false,
        painter: MeshGradientPainter(
          shader: _shader!,
          points: widget.points!,
          options: widget.options,
        ),
        child: widget.child,
      ),
    );
  }
}
