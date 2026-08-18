/// Configuration options for a [StaticMeshGradient] widget.
class StaticMeshGradientOptions {
  /// Creates an instance of [StaticMeshGradientOptions].
  ///
  /// - [frequency]: Controls the wave ripple frequency. Default is `5.0`.
  /// - [amplitude]: Controls the wave height and displacement depth. Default is `30.0`.
  /// - [grain]: Acrylic grain noise texture overlay intensity (0.0 to 1.0). Default is `0.0`.
  /// - [speed]: Phase offset multiplier. Default is `1.0`.
  const StaticMeshGradientOptions({
    this.frequency = 5.0,
    this.amplitude = 30.0,
    this.grain = 0.0,
    this.speed = 1.0,
  })  : assert(grain >= 0.0 && grain <= 1.0, 'Grain must be between 0.0 and 1.0'),
        assert(frequency > 0.0, 'Frequency must be positive'),
        assert(amplitude > 0.0, 'Amplitude must be positive');

  /// The frequency of the gradient's oscillations.
  final double frequency;

  /// The amplitude of the gradient's oscillations.
  final double amplitude;

  /// Acrylic grain noise texture overlay intensity. Range: [0.0, 1.0].
  final double grain;

  /// Phase multiplier used when calculating the gradient variation.
  final double speed;

  /// Creates a copy of these options with the given fields replaced.
  StaticMeshGradientOptions copyWith({
    double? frequency,
    double? amplitude,
    double? grain,
    double? speed,
  }) {
    return StaticMeshGradientOptions(
      frequency: frequency ?? this.frequency,
      amplitude: amplitude ?? this.amplitude,
      grain: grain ?? this.grain,
      speed: speed ?? this.speed,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StaticMeshGradientOptions &&
          runtimeType == other.runtimeType &&
          frequency == other.frequency &&
          amplitude == other.amplitude &&
          grain == other.grain &&
          speed == other.speed;

  @override
  int get hashCode => Object.hash(frequency, amplitude, grain, speed);

  @override
  String toString() =>
      'StaticMeshGradientOptions(frequency: $frequency, amplitude: $amplitude, grain: $grain, speed: $speed)';
}
