import 'dart:math' as math;
import 'dart:ui';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:mesh_gradient/src/cache/mesh_gradient_shader_cache.dart';
import 'package:mesh_gradient/src/models/mesh_gradient_preset.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/animated_mesh_gradient_controller.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/animated_mesh_gradient_options.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/animated_mesh_gradient_painter.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/mesh_gradient_backdrop.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/mesh_gradient_wave_painter.dart';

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
    this.backdrop,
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

  /// The content a [AnimatedMeshGradientOptions.distortion] bends, marked
  /// with a [MeshGradientBackdrop] using the same controller. A picture of it
  /// is taken each time the distortion's strength rises above 0. Without one
  /// there is nothing to bend, and only the wave's colour shows.
  final MeshGradientBackdropController? backdrop;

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

  static const String _waveShaderAssetPath =
      'packages/mesh_gradient/shaders/mesh_gradient_wave.frag';

  FragmentShader? _shader;
  late final ValueNotifier<double> _timeNotifier;
  Ticker? _ticker;

  // The wave (options.distortion): its own shader, clock and picture.
  FragmentShader? _waveShader;
  bool _waveShaderLoading = false;
  final ValueNotifier<double> _waveTimeNotifier = ValueNotifier<double>(0.0);
  ui.Image? _blank;
  MeshGradientWavePicture? _picture;
  // Bumped whenever a picture in flight is no longer wanted.
  int _captureGeneration = 0;
  bool _capturing = false;
  bool _waveActive = false;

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
    _syncWave(null);
  }

  void _loadWaveShader() {
    if (_waveShader != null || _waveShaderLoading) return;
    final cachedShader = MeshGradientShaderCache().createShaderSync(_waveShaderAssetPath);
    if (cachedShader != null) {
      _waveShader = cachedShader;
      return;
    }
    _waveShaderLoading = true;
    MeshGradientShaderCache().createShader(_waveShaderAssetPath).then((shader) {
      _waveShaderLoading = false;
      if (mounted) {
        setState(() => _waveShader = shader);
      } else {
        shader.dispose();
      }
    });
  }

  /// Starts the wave when its strength rises above 0, with a new picture of
  /// the backdrop, and stops it and releases the picture when it returns to
  /// 0.
  void _syncWave(AnimatedMeshGradient? oldWidget) {
    final distortion = widget.options.distortion;
    if (distortion != null) _loadWaveShader();
    final active = distortion != null && distortion.strength > 0;
    if (active && !_waveActive) {
      _waveActive = true;
      _waveTimeNotifier.value = 0;
      if (widget.backdrop != null) _scheduleCapture();
    } else if (!active && _waveActive) {
      _waveActive = false;
      _releasePicture();
    } else if (active && oldWidget != null && oldWidget.backdrop != widget.backdrop) {
      _releasePicture();
      _waveTimeNotifier.value = 0;
      if (widget.backdrop != null) _scheduleCapture();
    }
  }

  void _scheduleCapture() {
    final generation = ++_captureGeneration;
    _capturing = true;
    // After this frame is painted, so the backdrop's layer is current.
    SchedulerBinding.instance.addPostFrameCallback((_) => _capture(generation));
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  Future<void> _capture(int generation) async {
    if (!mounted || generation != _captureGeneration) return;
    final box = context.findRenderObject();
    final backdrop = widget.backdrop;
    final distortion = widget.options.distortion;
    MeshGradientWavePicture? picture;
    if (box is RenderBox && backdrop != null && distortion != null) {
      // At the screen's own ratio (up to 3x): between waves the picture
      // shows unbent and must look as sharp as the live content.
      final ratio = math.min(View.of(context).devicePixelRatio, 3.0);
      try {
        final snapshot = await backdrop.capture(box, ratio);
        if (snapshot != null) {
          picture = MeshGradientWavePicture(
            sharp: snapshot.image,
            near: _blurredCopy(snapshot.image, MeshGradientWavePainter.nearBlur * ratio, 0.5, snapshot.color),
            far: _blurredCopy(snapshot.image, distortion.blur * ratio, 0.25, snapshot.color),
            rect: snapshot.rect,
            fill: snapshot.color,
          );
        }
      } catch (error, stack) {
        FlutterError.reportError(FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'mesh_gradient',
          context: ErrorDescription('while taking a picture of the backdrop for the wave'),
        ));
      }
    }
    if (!mounted || generation != _captureGeneration) {
      picture?.dispose();
      return;
    }
    // Without a picture only the wave's colour shows.
    setState(() {
      _picture?.dispose();
      _picture = picture;
      _capturing = false;
      _waveTimeNotifier.value = 0;
    });
  }

  /// [source] blurred by [sigma] (in its own pixels), at [scale] of its size.
  /// With a [fill] the picture's edges blur into the fill colour around it,
  /// as the content does into the page; without one they are held.
  static ui.Image _blurredCopy(ui.Image source, double sigma, double scale, Color fill) {
    final tileMode = fill.a > 0 ? TileMode.decal : TileMode.clamp;
    final width = math.max(1, (source.width * scale).round());
    final height = math.max(1, (source.height * scale).round());
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(width / source.width, height / source.height);
    canvas.drawImage(
      source,
      Offset.zero,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..imageFilter = ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma, tileMode: tileMode),
    );
    final picture = recorder.endRecording();
    final image = picture.toImageSync(width, height);
    picture.dispose();
    return image;
  }

  void _releasePicture() {
    _captureGeneration++;
    _capturing = false;
    _picture?.dispose();
    _picture = null;
  }

  ui.Image _blankImage() {
    final recorder = ui.PictureRecorder();
    Canvas(recorder);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(1, 1);
    picture.dispose();
    return image;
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
    // Wave time runs in real seconds (not options.speed), and waits at 0
    // while a picture is being taken; set it first, as the painter repaints
    // on the gradient time below.
    if (_waveActive && !_capturing) {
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

    _syncWave(oldWidget);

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
    _releasePicture();
    _waveShader?.dispose();
    _blank?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final distortion = widget.options.distortion;
    if (distortion != null) {
      final waveShader = _waveShader;
      if (waveShader == null) {
        return widget.child ?? const SizedBox.shrink();
      }
      return RepaintBoundary(
        child: CustomPaint(
          painter: MeshGradientWavePainter(
            shader: waveShader,
            timeNotifier: widget.seed != null ? null : _timeNotifier,
            waveTimeNotifier: widget.seed != null ? null : _waveTimeNotifier,
            colors: widget.colors,
            options: widget.options,
            distortion: distortion,
            picture: _capturing ? null : _picture,
            blank: _blank ??= _blankImage(),
            seed: widget.seed,
          ),
          willChange: widget.seed == null,
          child: widget.child,
        ),
      );
    }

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
        ),
        willChange: widget.seed == null,
        child: widget.child,
      ),
    );
  }
}
