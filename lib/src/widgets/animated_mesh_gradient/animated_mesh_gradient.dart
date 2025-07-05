import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_shaders/flutter_shaders.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/animated_mesh_gradient_controller.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/animated_mesh_gradient_options.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/animated_mesh_gradient_painter.dart';

/// Singleton cache for compiled shaders to avoid recompilation
class _ShaderCache {
  static final _ShaderCache _instance = _ShaderCache._internal();
  factory _ShaderCache() => _instance;
  _ShaderCache._internal();

  FragmentShader? _cachedShader;
  bool _isCompiling = false;
  final List<Completer<FragmentShader>> _waitingCompleters = [];

  Future<FragmentShader> getShader(String assetPath) async {
    if (_cachedShader != null) {
      return _cachedShader!;
    }

    if (_isCompiling) {
      final completer = Completer<FragmentShader>();
      _waitingCompleters.add(completer);
      return completer.future;
    }

    _isCompiling = true;
    try {
      final program = await FragmentProgram.fromAsset(assetPath);
      _cachedShader = program.fragmentShader();

      // Complete all waiting requests
      for (final completer in _waitingCompleters) {
        completer.complete(_cachedShader!);
      }
      _waitingCompleters.clear();

      return _cachedShader!;
    } finally {
      _isCompiling = false;
    }
  }
}

/// A widget that paints an animated mesh gradient.
///
/// This widget creates a visually appealing animated gradient effect by meshing together
/// four colors. It allows for customization through various parameters such as colors,
/// animation options, and a manual controller for animation control.
class AnimatedMeshGradient extends StatefulWidget {
  /// Creates a meshed gradient with provided colors and animates between them.
  ///
  /// The [colors] parameter must contain exactly four colors which will be used to
  /// create the animated gradient. The [options] parameter allows for customization
  /// of the animation effect. A [seed] can be provided to generate a static gradient
  /// based on the colors, effectively stopping the animation. The [controller] can be
  /// used for manual control over the animation. A [child] widget can be placed on top
  /// of the gradient.
  const AnimatedMeshGradient({
    super.key,
    required this.colors,
    required this.options,
    this.child,
    this.controller,
    this.seed,
  });

  /// Define 4 colors which will be used to create an animated gradient.
  final List<Color> colors;

  /// Here you can define options to play with the animation / effect.
  final AnimatedMeshGradientOptions options;

  /// Sets a seed for the mesh gradient which gives back a static blended gradient based on the given colors.
  /// This setting stops the animation. Try out different values until you like what you see.
  final double? seed;

  /// Can be used to start / stop the animation manually. Will be ignored if [seed] is set.
  final AnimatedMeshGradientController? controller;

  /// The child widget to display on top of the gradient.
  final Widget? child;

  @override
  State<AnimatedMeshGradient> createState() => _AnimatedMeshGradientState();
}

class _AnimatedMeshGradientState extends State<AnimatedMeshGradient> with SingleTickerProviderStateMixin {
  /// Path to the shader asset used for the gradient animation.
  static const String _shaderAssetPath = 'packages/mesh_gradient/shaders/animated_mesh_gradient.frag';

  late AnimationController _animationController;
  late Animation<double> _animation;
  FragmentShader? _shader;

  // FPS throttling variables
  Timer? _animationTimer;
  double _currentTime = 0.0;
  late Duration _frameDuration;
  late DateTime _lastFrameTime;

  @override
  void initState() {
    super.initState();

    // Ensures exactly four colors are provided.
    if (widget.colors.length != 4) {
      throw Exception('Condition colors.length == 4 is not true. Assign exactly 4 colors.');
    }

    // Calculate frame duration based on targetFps
    _frameDuration = Duration(microseconds: (1000000 / widget.options.targetFps).round());
    _lastFrameTime = DateTime.now();

    // Initialize animation controller for compatibility (kept for potential future use)
    _animationController = AnimationController(
      duration: const Duration(seconds: 100),
      vsync: this,
    );

    _animation = Tween<double>(
      begin: 0,
      end: 100,
    ).animate(_animationController);

    // Pre-compile shader using cache
    _ShaderCache().getShader(_shaderAssetPath).then((shader) {
      if (mounted) {
        setState(() {
          _shader = shader;
        });
      }
    });

    // Initialize animation based on the provided seed
    if (widget.seed != null) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      // Start the animation if no controller is provided OR controller is animating
      if (widget.controller == null || widget.controller!.isAnimating.value) {
        _startThrottledAnimation();
      }

      // Make sure there is no listener added when controller is null
      if (widget.controller == null) {
        return;
      }

      // Register a listener callback for controller.isAnimating changes
      widget.controller!.isAnimating.addListener(() {
        if (widget.controller!.isAnimating.value && _animationTimer == null) {
          _startThrottledAnimation();
          return;
        }

        if (!widget.controller!.isAnimating.value && _animationTimer != null) {
          _stopThrottledAnimation();
        }
      });
    });
  }

  void _startThrottledAnimation() {
    _animationTimer?.cancel();
    _lastFrameTime = DateTime.now();
    _animationTimer = Timer.periodic(_frameDuration, (timer) {
      if (mounted) {
        final now = DateTime.now();
        final deltaTime = now.difference(_lastFrameTime).inMilliseconds / 1000.0;
        _lastFrameTime = now;

        setState(() {
          // Match the original AnimationController behavior: increment time continuously
          _currentTime += deltaTime * widget.options.speed;
        });
      }
    });
  }

  void _stopThrottledAnimation() {
    _animationTimer?.cancel();
    _animationTimer = null;
  }

  void _updateFrameRate() {
    final newFrameDuration = Duration(microseconds: (1000000 / widget.options.targetFps).round());
    if (newFrameDuration != _frameDuration) {
      _frameDuration = newFrameDuration;
      if (_animationTimer != null) {
        _stopThrottledAnimation();
        _startThrottledAnimation();
      }
    }
  }

  @override
  void didUpdateWidget(AnimatedMeshGradient oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Update frame rate if targetFps changed
    if (oldWidget.options.targetFps != widget.options.targetFps) {
      _updateFrameRate();
    }
  }

  @override
  void dispose() {
    _animationTimer?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Wait for shader to compile
    if (_shader == null) {
      return widget.child ?? const SizedBox.shrink();
    }

    // For static gradients with seed, don't use animation
    if (widget.seed != null) {
      return CustomPaint(
        painter: OptimizedAnimatedMeshGradientPainter(
          shader: _shader!,
          time: widget.seed!,
          colors: widget.colors,
          options: widget.options,
        ),
        willChange: false,
        child: widget.child,
      );
    }

    // Use the throttled animation time
    return CustomPaint(
      painter: OptimizedAnimatedMeshGradientPainter(
        shader: _shader!,
        time: _currentTime,
        colors: widget.colors,
        options: widget.options,
      ),
      willChange: true,
      child: widget.child,
    );
  }
}
