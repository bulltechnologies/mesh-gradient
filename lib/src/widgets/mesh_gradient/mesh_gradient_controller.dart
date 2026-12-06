import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:mesh_gradient/src/models/mesh_gradient_layout.dart';
import 'package:mesh_gradient/src/models/mesh_gradient_preset.dart';
import 'package:mesh_gradient/src/widgets/mesh_gradient/mesh_gradient_point.dart';

/// Controls and animates points and colors in a point-based [MeshGradient] widget.
class MeshGradientController {
  /// Constructs a [MeshGradientController].
  MeshGradientController({
    required List<MeshGradientPoint> points,
    required this.vsync,
  }) : points = ValueNotifier(points);

  /// A [ValueNotifier] that notifies listeners of changes to the mesh gradient points.
  final ValueNotifier<List<MeshGradientPoint>> points;

  /// A [ValueNotifier] that indicates whether the mesh gradient is currently animating.
  final ValueNotifier<bool> isAnimating = ValueNotifier(false);

  /// The [TickerProvider] used for driving point animations.
  final TickerProvider vsync;

  /// Disposes the controller and its resources.
  void dispose() {
    points.dispose();
    isAnimating.dispose();
  }

  /// Sets the points directly without animation.
  void setPoints(List<MeshGradientPoint> newPoints) {
    points.value = List.unmodifiable(newPoints);
  }

  /// Animates a single point at [pointIndex] to [newPoint].
  Future<void> animatePoint(
    int pointIndex,
    MeshGradientPoint newPoint, {
    Curve curve = Curves.ease,
    Duration duration = const Duration(milliseconds: 300),
  }) async {
    final currentPoints = points.value;
    if (pointIndex < 0 || pointIndex >= currentPoints.length) {
      throw ArgumentError.value(pointIndex, 'pointIndex', 'Index out of bounds');
    }

    final completer = Completer<void>();
    final startPoint = currentPoints[pointIndex];
    final positionTween = Tween<Offset>(
      begin: startPoint.position,
      end: newPoint.position,
    );
    final colorTween = ColorTween(
      begin: startPoint.color,
      end: newPoint.color,
    );

    isAnimating.value = true;
    final animationController = AnimationController(
      duration: duration,
      vsync: vsync,
    );

    final curvedAnimation = CurvedAnimation(parent: animationController, curve: curve);

    void listener() {
      final animatedPosition = positionTween.evaluate(curvedAnimation);
      final animatedColor = colorTween.evaluate(curvedAnimation);

      final animatedPoint = MeshGradientPoint(
        position: animatedPosition,
        color: animatedColor ?? Colors.transparent,
      );

      final updatedPoints = List<MeshGradientPoint>.from(points.value);
      updatedPoints[pointIndex] = animatedPoint;
      points.value = updatedPoints;
    }

    animationController.addListener(listener);

    void statusListener(AnimationStatus status) {
      if (status == AnimationStatus.completed || status == AnimationStatus.dismissed) {
        animationController.removeListener(listener);
        animationController.removeStatusListener(statusListener);
        animationController.dispose();
        isAnimating.value = false;
        completer.complete();
      }
    }

    animationController.addStatusListener(statusListener);
    animationController.forward();

    return completer.future;
  }

  /// Animates a sequence of point transitions defined by [sequences].
  Future<void> animateSequence({
    required Duration duration,
    required List<AnimationSequence> sequences,
  }) async {
    final initialPoints = points.value;

    final indexSet = <int>{};
    for (var sequence in sequences) {
      if (!indexSet.add(sequence.pointIndex)) {
        throw ArgumentError(
            'Duplicate sequence index detected: ${sequence.pointIndex}. Each sequence must have a unique point index.');
      }
      final pointIndex = sequence.pointIndex;
      if (pointIndex < 0 || pointIndex >= initialPoints.length) {
        throw ArgumentError.value(pointIndex, 'pointIndex', 'Index out of bounds');
      }
    }

    final completer = Completer<void>();
    final animationController = AnimationController(
      duration: duration,
      vsync: vsync,
    );

    isAnimating.value = true;

    for (var sequence in sequences) {
      final pointIndex = sequence.pointIndex;
      final startPoint = initialPoints[pointIndex];
      final targetPoint = sequence.newPoint;

      final positionTween = Tween<Offset>(
        begin: startPoint.position,
        end: targetPoint.position,
      );
      final colorTween = ColorTween(
        begin: startPoint.color,
        end: targetPoint.color,
      );

      final sequenceAnimation = CurvedAnimation(
        parent: animationController,
        curve: sequence.interval,
      );

      void sequenceListener() {
        final animatedPosition = positionTween.evaluate(sequenceAnimation);
        final animatedColor = colorTween.evaluate(sequenceAnimation);
        final animatedPoint = MeshGradientPoint(
          position: animatedPosition,
          color: animatedColor ?? Colors.transparent,
        );

        final updatedPoints = List<MeshGradientPoint>.from(points.value);
        updatedPoints[pointIndex] = animatedPoint;
        points.value = updatedPoints;
      }

      sequenceAnimation.addListener(sequenceListener);

      void sequenceStatusListener(AnimationStatus status) {
        if (status == AnimationStatus.completed || status == AnimationStatus.dismissed) {
          sequenceAnimation.removeListener(sequenceListener);
          sequenceAnimation.removeStatusListener(sequenceStatusListener);
        }
      }

      sequenceAnimation.addStatusListener(sequenceStatusListener);
    }

    void statusListener(AnimationStatus status) {
      if (status == AnimationStatus.completed || status == AnimationStatus.dismissed) {
        animationController.removeStatusListener(statusListener);
        animationController.dispose();
        isAnimating.value = false;
        completer.complete();
      }
    }

    animationController.addStatusListener(statusListener);
    animationController.forward();

    return completer.future;
  }

  /// Smoothly animates all points to new colors.
  Future<void> animateToColors(
    List<Color> newColors, {
    Duration duration = const Duration(milliseconds: 600),
    Curve curve = Curves.easeInOut,
  }) async {
    final currentPoints = points.value;
    final sequences = <AnimationSequence>[];

    for (int i = 0; i < currentPoints.length; i++) {
      final targetColor = i < newColors.length ? newColors[i] : currentPoints[i].color;
      sequences.add(
        AnimationSequence(
          pointIndex: i,
          newPoint: currentPoints[i].copyWith(color: targetColor),
          interval: const Interval(0.0, 1.0, curve: Curves.easeInOut),
        ),
      );
    }

    return animateSequence(duration: duration, sequences: sequences);
  }

  /// Smoothly animates points to new randomized positions.
  Future<void> randomizePositions({
    Duration duration = const Duration(milliseconds: 800),
    Curve curve = Curves.easeInOutCubic,
    Random? random,
  }) async {
    final rng = random ?? Random();
    final currentPoints = points.value;
    final sequences = <AnimationSequence>[];

    for (int i = 0; i < currentPoints.length; i++) {
      sequences.add(
        AnimationSequence(
          pointIndex: i,
          newPoint: currentPoints[i].copyWith(
            position: Offset(
              rng.nextDouble() * 1.4 - 0.2,
              rng.nextDouble() * 1.4 - 0.2,
            ),
          ),
          interval: Interval(
            i * 0.1,
            min(1.0, 0.6 + i * 0.1),
            curve: curve,
          ),
        ),
      );
    }

    return animateSequence(duration: duration, sequences: sequences);
  }

  /// Smoothly animates the mesh gradient to a preset's colors and layout.
  Future<void> animateToPreset(
    MeshGradientPreset preset, {
    Duration duration = const Duration(milliseconds: 800),
    Curve curve = Curves.easeInOutCubic,
    MeshGradientLayout layout = MeshGradientLayout.organic,
  }) async {
    final targetPoints = preset.toPoints(layout: layout);
    final currentPoints = points.value;
    final count = min(currentPoints.length, targetPoints.length);
    final sequences = <AnimationSequence>[];

    for (int i = 0; i < count; i++) {
      sequences.add(
        AnimationSequence(
          pointIndex: i,
          newPoint: targetPoints[i],
          interval: Interval(
            (i / count) * 0.3,
            min(1.0, 0.7 + (i / count) * 0.3),
            curve: curve,
          ),
        ),
      );
    }

    return animateSequence(duration: duration, sequences: sequences);
  }
}

/// Defines an animation step for a single mesh point within an [animateSequence].
class AnimationSequence {
  /// Constructs an [AnimationSequence].
  AnimationSequence({
    required this.pointIndex,
    required this.newPoint,
    required this.interval,
  });

  /// The index of the point to animate.
  final int pointIndex;

  /// The target state of the point.
  final MeshGradientPoint newPoint;

  /// The timeline interval and curve during which this animation runs.
  final Interval interval;
}
