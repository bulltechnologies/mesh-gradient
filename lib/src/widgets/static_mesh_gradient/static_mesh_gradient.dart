import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:mesh_gradient/src/cache/mesh_gradient_shader_cache.dart';
import 'package:mesh_gradient/src/models/mesh_gradient_layout.dart';
import 'package:mesh_gradient/src/models/mesh_gradient_preset.dart';
import 'package:mesh_gradient/src/widgets/mesh_gradient/mesh_gradient.dart';
import 'package:mesh_gradient/src/widgets/mesh_gradient/mesh_gradient_options.dart';
import 'package:mesh_gradient/src/widgets/mesh_gradient/mesh_gradient_point.dart';
import 'package:mesh_gradient/src/widgets/static_mesh_gradient/static_mesh_gradient_options.dart';
import 'package:mesh_gradient/src/widgets/static_mesh_gradient/static_mesh_gradient_painter.dart';

/// A lightweight, static alternative to [AnimatedMeshGradient] that automatically
/// generates organic mesh gradients from colors without running any animation ticker.
///
/// Use this when you want the aesthetic look of a fluid mesh gradient or point-based
/// mesh gradient with zero runtime animation overhead.
class StaticMeshGradient extends StatefulWidget {
  /// Creates a static fluid mesh gradient from the given [colors] and [options].
  const StaticMeshGradient({
    super.key,
    required this.colors,
    this.options = const StaticMeshGradientOptions(),
    this.seed = 0.0,
    this.child,
  })  : points = null,
        pointOptions = null;

  /// Creates a static mesh gradient from a curated [MeshGradientPreset].
  factory StaticMeshGradient.preset({
    Key? key,
    required MeshGradientPreset preset,
    StaticMeshGradientOptions options = const StaticMeshGradientOptions(),
    double seed = 0.0,
    Widget? child,
  }) {
    return StaticMeshGradient(
      key: key,
      colors: preset.colors,
      options: options,
      seed: seed,
      child: child,
    );
  }

  /// Automatically generates a static mesh gradient from [colors] using a [layout]
  /// point distribution strategy (e.g. organic, corners, diagonal, radial, grid).
  factory StaticMeshGradient.auto({
    Key? key,
    required List<Color> colors,
    MeshGradientLayout layout = MeshGradientLayout.organic,
    MeshGradientOptions? options,
    int? seed,
    Widget? child,
  }) {
    final generatedPoints = MeshGradientPoint.generate(
      colors: colors,
      layout: layout,
      seed: seed,
    );
    return StaticMeshGradient._points(
      key: key,
      points: generatedPoints,
      pointOptions: options ?? const MeshGradientOptions(),
      child: child,
    );
  }

  /// Creates a static point-based mesh gradient from explicit [points].
  const StaticMeshGradient._points({
    super.key,
    required List<MeshGradientPoint> this.points,
    required MeshGradientOptions this.pointOptions,
    this.child,
  })  : colors = const [],
        options = const StaticMeshGradientOptions(),
        seed = 0.0;

  /// The colors blended across the mesh gradient.
  final List<Color> colors;

  /// Options configuring frequency, amplitude, and grain for fluid gradients.
  final StaticMeshGradientOptions options;

  /// Seed value controlling the deterministic visual state of the gradient.
  final double seed;

  /// An optional child widget placed on top of the gradient.
  final Widget? child;

  /// Points list when using point-based static rendering.
  final List<MeshGradientPoint>? points;

  /// Options for point-based rendering.
  final MeshGradientOptions? pointOptions;

  @override
  State<StaticMeshGradient> createState() => _StaticMeshGradientState();
}

class _StaticMeshGradientState extends State<StaticMeshGradient> {
  static const String _fluidShaderAsset =
      'packages/mesh_gradient/shaders/animated_mesh_gradient.frag';

  FragmentShader? _shader;

  @override
  void initState() {
    super.initState();
    if (widget.points == null) {
      _loadShader();
    }
  }

  void _loadShader() {
    final cached = MeshGradientShaderCache().createShaderSync(_fluidShaderAsset);
    if (cached != null) {
      _shader = cached;
      return;
    }

    MeshGradientShaderCache().createShader(_fluidShaderAsset).then((shader) {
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
    if (widget.points != null) {
      return MeshGradient(
        points: widget.points!,
        options: widget.pointOptions!,
        child: widget.child,
      );
    }

    if (_shader == null) {
      return widget.child ?? const SizedBox.shrink();
    }

    return RepaintBoundary(
      child: CustomPaint(
        painter: StaticMeshGradientPainter(
          shader: _shader!,
          colors: widget.colors,
          options: widget.options,
          seed: widget.seed,
        ),
        willChange: false,
        child: widget.child,
      ),
    );
  }
}
