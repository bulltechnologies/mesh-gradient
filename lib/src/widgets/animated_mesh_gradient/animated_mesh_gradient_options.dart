import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/mesh_gradient_distortion.dart';

/// Configuration options for customizing the appearance and animation
/// behavior of an [AnimatedMeshGradient] widget.
class AnimatedMeshGradientOptions {
  /// Creates an instance of [AnimatedMeshGradientOptions] with custom settings.
  ///
  /// - [frequency]: Controls the oscillation frequency of the waves. Default is `5.0`.
  /// - [amplitude]: Controls the wave height and displacement depth. Default is `30.0`.
  /// - [speed]: Animation playback speed multiplier. Default is `2.0`.
  /// - [grain]: Acrylic grain noise texture overlay intensity (0.0 to 1.0). Default is `0.0`.
  /// - [targetFps]: Optional target frame rate (15 to 120 FPS). If set to `null` or `0`,
  ///   renders at the device's native refresh rate (e.g. 120 Hz ProMotion). Default is `60`.
  /// - [distortion]: Optional wave that bends the content behind the gradient
  ///   (see [AnimatedMeshGradient.backdrop]). Default is `null` (off).
  const AnimatedMeshGradientOptions({
    this.frequency = 5.0,
    this.amplitude = 30.0,
    this.speed = 2.0,
    this.grain = 0.0,
    this.targetFps = 60,
    this.distortion,
  })  : assert(grain >= 0.0 && grain <= 1.0, 'Grain must be between 0.0 and 1.0'),
        assert(speed >= 0.0, 'Speed cannot be negative'),
        assert(frequency > 0.0, 'Frequency must be positive'),
        assert(amplitude > 0.0, 'Amplitude must be positive'),
        assert(
          targetFps == null || (targetFps >= 10 && targetFps <= 144),
          'targetFps must be between 10 and 144, or null for native refresh rate',
        );

  /// The frequency of the gradient's oscillations.
  /// Higher values result in more ripples and localized color transitions.
  final double frequency;

  /// The amplitude of the gradient's oscillations.
  /// Controls how far the fluid distortion extends across the canvas.
  final double amplitude;

  /// The playback speed multiplier of the animation.
  final double speed;

  /// Acrylic grain noise texture overlay intensity. Range: [0.0, 1.0].
  final double grain;

  /// Target frame rate for the animation loop.
  /// Set to `null` for native screen refresh rate (e.g. 120 Hz on ProMotion devices).
  final int? targetFps;

  /// An optional wave that bends the content behind the gradient and lays
  /// the gradient's colour on its front. `null` turns it off and draws the
  /// gradient exactly as without it.
  final MeshGradientDistortion? distortion;

  /// Creates a copy of these options with the given fields replaced by new values.
  AnimatedMeshGradientOptions copyWith({
    double? frequency,
    double? amplitude,
    double? speed,
    double? grain,
    int? targetFps,
    MeshGradientDistortion? distortion,
    bool clearDistortion = false,
  }) {
    return AnimatedMeshGradientOptions(
      frequency: frequency ?? this.frequency,
      amplitude: amplitude ?? this.amplitude,
      speed: speed ?? this.speed,
      grain: grain ?? this.grain,
      targetFps: targetFps ?? this.targetFps,
      distortion: clearDistortion ? null : (distortion ?? this.distortion),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AnimatedMeshGradientOptions &&
          runtimeType == other.runtimeType &&
          frequency == other.frequency &&
          amplitude == other.amplitude &&
          speed == other.speed &&
          grain == other.grain &&
          targetFps == other.targetFps &&
          distortion == other.distortion;

  @override
  int get hashCode => Object.hash(frequency, amplitude, speed, grain, targetFps, distortion);

  @override
  String toString() =>
      'AnimatedMeshGradientOptions(frequency: $frequency, amplitude: $amplitude, speed: $speed, grain: $grain, targetFps: $targetFps, distortion: $distortion)';
}
