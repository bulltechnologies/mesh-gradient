import 'package:flutter/material.dart';

/// Controls the animation state, playback speed, and timeline for an
/// [AnimatedMeshGradient] widget.
class AnimatedMeshGradientController {
  /// Creates an [AnimatedMeshGradientController] with optional initial state.
  AnimatedMeshGradientController({
    bool initialPlay = true,
    double initialSpeed = 1.0,
    double initialTime = 0.0,
  })  : isAnimating = ValueNotifier<bool>(initialPlay),
        speed = ValueNotifier<double>(initialSpeed),
        time = ValueNotifier<double>(initialTime);

  /// A [ValueNotifier] that tracks whether the animation is currently running.
  final ValueNotifier<bool> isAnimating;

  /// A [ValueNotifier] that tracks the current animation playback speed multiplier.
  final ValueNotifier<double> speed;

  /// A [ValueNotifier] that tracks the current progress time of the animation.
  final ValueNotifier<double> time;

  /// Starts or resumes the animation.
  void start() {
    isAnimating.value = true;
  }

  /// Stops or pauses the animation.
  void stop() {
    isAnimating.value = false;
  }

  /// Toggles between playing and paused states.
  void toggle() {
    isAnimating.value = !isAnimating.value;
  }

  /// Resets the animation time back to 0.0.
  void reset() {
    time.value = 0.0;
  }

  /// Seeks to a specific [targetTime] on the animation timeline.
  void seek(double targetTime) {
    time.value = targetTime;
  }

  /// Dynamically updates the animation playback speed.
  void setSpeed(double newSpeed) {
    assert(newSpeed >= 0.0, 'Speed cannot be negative.');
    speed.value = newSpeed;
  }

  /// Disposes the controller and all its underlying [ValueNotifier]s.
  void dispose() {
    isAnimating.dispose();
    speed.dispose();
    time.dispose();
  }
}
