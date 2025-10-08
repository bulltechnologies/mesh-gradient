import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/animated_mesh_gradient_options.dart';

/// A [CustomPainter] subclass that paints an animated mesh gradient on a canvas.
/// This painter uses a [FragmentShader] to create the gradient effect, which is animated over time.
class AnimatedMeshGradientPainter extends CustomPainter {
  /// Creates an [AnimatedMeshGradientPainter].
  ///
  /// Requires a [FragmentShader] to apply the mesh gradient effect, a [double] value for time to animate the gradient,
  /// a list of [Color]s to define the gradient colors, and [AnimatedMeshGradientOptions] to customize the animation.
  const AnimatedMeshGradientPainter({
    required this.shader,
    required this.time,
    required this.colors,
    required this.options,
  });

  /// The shader used to create the mesh gradient effect.
  final FragmentShader shader;

  /// The current time value, used to animate the gradient.
  final double time;

  /// The colors used in the mesh gradient.
  final List<Color> colors;

  /// The options to customize the animation of the mesh gradient.
  final AnimatedMeshGradientOptions options;

  @override
  void paint(Canvas canvas, Size size) {
    // Set all shader parameters every time for now to ensure it works
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, time);
    shader.setFloat(3, options.frequency);
    shader.setFloat(4, options.amplitude);
    shader.setFloat(5, options.speed);
    shader.setFloat(6, options.grain);

    // Set colors (RGB components)
    int i = 7;
    for (int index = 0; index < colors.length; index++) {
      final Color color = colors[index];
      shader.setFloat(i++, color.red / 255);
      shader.setFloat(i++, color.green / 255);
      shader.setFloat(i++, color.blue / 255);
    }

    // Fill unused color slots with zeros to avoid stale GPU state
    for (int index = colors.length; index < 4; index++) {
      shader.setFloat(i++, 0);
      shader.setFloat(i++, 0);
      shader.setFloat(i++, 0);
    }

    // Set per-color alpha values
    for (int index = 0; index < colors.length; index++) {
      final Color color = colors[index];
      shader.setFloat(i++, color.alpha / 255);
    }
    for (int index = colors.length; index < 4; index++) {
      shader.setFloat(i++, 0);
    }

    // Draws the rectangle filled with the animated mesh gradient using cached paint
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      Paint()..shader = shader,
    );
  }

  @override

  /// Determines whether the painter should repaint.
  ///
  /// Returns true if the time, options, or colors have changed, triggering a repaint.
  bool shouldRepaint(covariant AnimatedMeshGradientPainter oldDelegate) {
    // Time comparison - most frequent change
    if (oldDelegate.time != time) return true;

    // Options comparison - compare individual properties to avoid object equality
    if (oldDelegate.options.frequency != options.frequency ||
        oldDelegate.options.amplitude != options.amplitude ||
        oldDelegate.options.speed != options.speed ||
        oldDelegate.options.grain != options.grain ||
        oldDelegate.options.targetFps != options.targetFps) {
      return true;
    }

    // Colors comparison - efficient list comparison
    if (oldDelegate.colors.length != colors.length) return true;
    for (int i = 0; i < colors.length; i++) {
      if (oldDelegate.colors[i] != colors[i]) return true;
    }

    return false;
  }
}

/// Optimized painter that caches shader parameters to avoid redundant GPU state changes
class OptimizedAnimatedMeshGradientPainter extends CustomPainter {
  OptimizedAnimatedMeshGradientPainter({
    required this.shader,
    required this.time,
    required this.colors,
    required this.options,
  });

  final FragmentShader shader;
  final double time;
  final List<Color> colors;
  final AnimatedMeshGradientOptions options;

  // Static cache to track last set values - only for non-changing values
  static Size? _lastSize;
  static AnimatedMeshGradientOptions? _lastOptions;
  static List<Color>? _lastColors;
  static final Paint _paint = Paint(); // Reuse paint object

  @override
  void paint(Canvas canvas, Size size) {
    // Always set time as it changes every frame
    shader.setFloat(2, time);

    // Only set size if it changed
    if (_lastSize != size) {
      shader.setFloat(0, size.width);
      shader.setFloat(1, size.height);
      _lastSize = size;
    }

    // Only set options if they changed
    if (_lastOptions == null ||
        _lastOptions!.frequency != options.frequency ||
        _lastOptions!.amplitude != options.amplitude ||
        _lastOptions!.speed != options.speed ||
        _lastOptions!.grain != options.grain ||
        _lastOptions!.targetFps != options.targetFps) {
      shader.setFloat(3, options.frequency);
      shader.setFloat(4, options.amplitude);
      shader.setFloat(5, options.speed);
      shader.setFloat(6, options.grain);
      _lastOptions = options;
    }

    // Only set colors if they changed
    bool colorsChanged = _lastColors == null || _lastColors!.length != colors.length;
    if (!colorsChanged) {
      for (int i = 0; i < colors.length; i++) {
        if (_lastColors![i] != colors[i]) {
          colorsChanged = true;
          break;
        }
      }
    }

    if (colorsChanged) {
      // Set colors normally - keep it simple and working
      int i = 7;
      for (int index = 0; index < colors.length; index++) {
        final Color color = colors[index];
        shader.setFloat(i++, color.red / 255);
        shader.setFloat(i++, color.green / 255);
        shader.setFloat(i++, color.blue / 255);
      }
      for (int index = colors.length; index < 4; index++) {
        shader.setFloat(i++, 0);
        shader.setFloat(i++, 0);
        shader.setFloat(i++, 0);
      }

      // Set alpha values
      for (int index = 0; index < colors.length; index++) {
        final Color color = colors[index];
        shader.setFloat(i++, color.alpha / 255);
      }
      for (int index = colors.length; index < 4; index++) {
        shader.setFloat(i++, 0);
      }
      _lastColors = List.from(colors);
    }

    // Draws the rectangle filled with the animated mesh gradient using cached paint
    _paint.shader = shader;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      _paint,
    );
  }

  @override
  bool shouldRepaint(covariant OptimizedAnimatedMeshGradientPainter oldDelegate) {
    // Time comparison - most frequent change
    if (oldDelegate.time != time) return true;

    // Options comparison - compare individual properties to avoid object equality
    if (oldDelegate.options.frequency != options.frequency ||
        oldDelegate.options.amplitude != options.amplitude ||
        oldDelegate.options.speed != options.speed ||
        oldDelegate.options.grain != options.grain) {
      return true;
    }

    // Colors comparison - efficient list comparison
    if (oldDelegate.colors.length != colors.length) return true;
    for (int i = 0; i < colors.length; i++) {
      if (oldDelegate.colors[i] != colors[i]) return true;
    }

    return false;
  }
}
