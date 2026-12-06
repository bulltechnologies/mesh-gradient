import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:mesh_gradient/src/cache/mesh_gradient_shader_cache.dart';
import 'package:mesh_gradient/src/models/mesh_gradient_preset.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/animated_mesh_gradient_controller.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/animated_mesh_gradient_options.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/animated_mesh_gradient_painter.dart';

/// A high-performance widget that renders an animated, fluid-like mesh gradient.
///
/// This widget blends colors smoothly in an organic, waving pattern using a hardware-accelerated
/// fragment shader. It uses Flutter's engine [Ticker] and [RepaintBoundary] to achieve 60/120 FPS
/// rendering with zero widget rebuilds during animation frames.
class AnimatedMeshGradient extends StatefulWidget {
  /// Creates an [AnimatedMeshGradient] with the given [colors] and [options].
  ///
  /// Accepts between 2 and 6 colors (4 colors recommended for standard quad layout).
  /// If [seed] is provided, renders a static snapshot at that seed offset without running a ticker.
  const AnimatedMeshGradient({
    super.key,
    required this.colors,
    this.options = const AnimatedMeshGradientOptions(),
    this.child,
    this.controller,
    this.seed,
  }) : assert(colors.length >= 2, 'AnimatedMeshGradient requires at least 2 colors.');

  /// Creates an [AnimatedMeshGradient] using a curated [MeshGradientPreset].
  factory AnimatedMeshGradient.preset({
    Key? key,
    required MeshGradientPreset preset,
    AnimatedMeshGradientOptions options = const AnimatedMeshGradientOptions(),
    Widget? child,
    AnimatedMeshGradientController? controller,
    double? seed,
  }) {
    return AnimatedMeshGradient(
      key: key,
      colors: preset.colors,
      options: options,
      controller: controller,
      seed: seed,
      child: child,
    );
  }

  /// The list of colors blended across the mesh gradient (2 to 6 colors).
  final List<Color> colors;

  /// Customization options for wave frequency, amplitude, speed, grain, and target FPS.
  final AnimatedMeshGradientOptions options;

  /// An optional static seed offset. When set, renders a static gradient and disables the animation loop.
  final double? seed;

  /// Optional controller to start, stop, seek, and adjust playback speed dynamically.
  final AnimatedMeshGradientController? controller;

  /// An optional child widget placed on top of the gradient.
  final Widget? child;

  /// Helper method that normalizes any list of 2..6 colors into a 4-color quad for the shader.
  static List<Color> normalizeColors(List<Color> colors) {
    if (colors.length < 2) {
      throw ArgumentError('At least 2 colors are required for a mesh gradient.');
    }
    if (colors.length == 2) {
      return [colors[0], colors[1], colors[1], colors[0]];
    }
    if (colors.length == 3) {
      final intermediate = Color.lerp(colors[0], colors[2], 0.5) ?? colors[1];
      return [colors[0], colors[1], colors[2], intermediate];
    }
    if (colors.length == 4) {
      return colors;
    }
    return [colors[0], colors[1], colors[2], colors[3]];
  }

  @override
  State<AnimatedMeshGradient> createState() => _AnimatedMeshGradientState();
}

class _AnimatedMeshGradientState extends State<AnimatedMeshGradient>
    with SingleTickerProviderStateMixin {
  static const String _shaderAssetPath =
      'packages/mesh_gradient/shaders/animated_mesh_gradient.frag';

  FragmentShader? _shader;
  late final ValueNotifier<double> _timeNotifier;
  final ValueNotifier<double> _waveTimeNotifier = ValueNotifier<double>(0.0);
  Ticker? _ticker;

  Duration _lastElapsed = Duration.zero;
  double _currentTime = 0.0;
  Duration? _targetFrameDuration;

  @override
  void initState() {
    super.initState();

    _currentTime = widget.seed ?? widget.controller?.time.value ?? 0.0;
    _timeNotifier = ValueNotifier<double>(_currentTime);

    _updateTargetFrameDuration();
    _loadShader();

    // The ticker and listeners exist even when seeded so that clearing the
    // seed later can start the animation.
    _ticker = createTicker(_onTick);
    _setupControllerListeners();

    final shouldStart = widget.controller?.isAnimating.value ?? true;
    if (widget.seed == null && shouldStart) {
      _ticker?.start();
    }
  }

  void _updateTargetFrameDuration() {
    final fps = widget.options.targetFps;
    if (fps != null && fps > 0) {
      _targetFrameDuration = Duration(microseconds: (1000000 / fps).round());
    } else {
      _targetFrameDuration = null;
    }
  }

  void _loadShader() {
    final cachedShader =
        MeshGradientShaderCache().createShaderSync(_shaderAssetPath);
    if (cachedShader != null) {
      _shader = cachedShader;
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

  void _setupControllerListeners() {
    if (widget.controller == null) return;

    widget.controller!.isAnimating.addListener(_onControllerAnimatingChanged);
    widget.controller!.time.addListener(_onControllerTimeChanged);
  }

  void _removeControllerListeners(AnimatedMeshGradientController controller) {
    controller.isAnimating.removeListener(_onControllerAnimatingChanged);
    controller.time.removeListener(_onControllerTimeChanged);
  }

  void _onControllerAnimatingChanged() {
    if (widget.controller == null || _ticker == null || widget.seed != null) {
      return;
    }

    if (widget.controller!.isAnimating.value) {
      if (!_ticker!.isActive) {
        _lastElapsed = Duration.zero;
        _ticker!.start();
      }
    } else {
      if (_ticker!.isActive) {
        _ticker!.stop();
      }
    }
  }

  void _onControllerTimeChanged() {
    if (widget.controller == null) return;
    _currentTime = widget.controller!.time.value;
    _timeNotifier.value = _currentTime;
  }

  void _onTick(Duration elapsed) {
    if (_lastElapsed == Duration.zero) {
      _lastElapsed = elapsed;
      return;
    }

    final delta = elapsed - _lastElapsed;

    // Throttle if target frame duration is set
    if (_targetFrameDuration != null && delta < _targetFrameDuration!) {
      return;
    }

    _lastElapsed = elapsed;
    final deltaSeconds = delta.inMicroseconds / 1000000.0;
    final controllerSpeedMultiplier = widget.controller?.speed.value ?? 1.0;
    final effectiveSpeed = widget.options.speed * controllerSpeedMultiplier;

    _currentTime += deltaSeconds * effectiveSpeed;
    // Wave time runs in real seconds (not options.speed); set it first, as
    // the painter repaints on the gradient time below.
    if (widget.options.distortion != null) {
      _waveTimeNotifier.value += deltaSeconds * controllerSpeedMultiplier;
    }
    _timeNotifier.value = _currentTime;

    // Mirror current time to controller without triggering circular callbacks
    if (widget.controller != null &&
        (widget.controller!.time.value - _currentTime).abs() > 0.001) {
      widget.controller!.time.value = _currentTime;
    }
  }

  @override
  void didUpdateWidget(AnimatedMeshGradient oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.options.targetFps != widget.options.targetFps) {
      _updateTargetFrameDuration();
    }

    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller != null) {
        _removeControllerListeners(oldWidget.controller!);
      }
      if (widget.controller != null) {
        _setupControllerListeners();
      }
    }

    if (oldWidget.seed != widget.seed) {
      if (widget.seed != null) {
        _ticker?.stop();
        _currentTime = widget.seed!;
        _timeNotifier.value = _currentTime;
      } else {
        if (widget.controller?.isAnimating.value ?? true) {
          _lastElapsed = Duration.zero;
          _ticker?.start();
        }
      }
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    if (widget.controller != null) {
      _removeControllerListeners(widget.controller!);
    }
    _timeNotifier.dispose();
    _waveTimeNotifier.dispose();
    _shader?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_shader == null) {
      return widget.child ?? const SizedBox.shrink();
    }

    return RepaintBoundary(
      child: CustomPaint(
        painter: AnimatedMeshGradientPainter(
          shader: _shader!,
          timeNotifier: widget.seed != null ? null : _timeNotifier,
          colors: widget.colors,
          options: widget.options,
          seed: widget.seed,
          waveTimeNotifier: widget.seed != null ? null : _waveTimeNotifier,
        ),
        willChange: widget.seed == null,
        child: widget.child,
      ),
    );
  }
}
