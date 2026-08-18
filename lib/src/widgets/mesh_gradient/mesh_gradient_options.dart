/// Configuration options for a point-based [MeshGradient] widget.
class MeshGradientOptions {
  /// Constructs an instance of [MeshGradientOptions].
  ///
  /// - [blend]: Controls the blend falloff power between point colors. Range: `(0, 10]`. Default is `3.0`.
  /// - [noiseIntensity]: Controls the noise texture intensity. Range: `[0.0, 1.0]`. Default is `0.2`.
  const MeshGradientOptions({
    this.blend = 3.0,
    this.noiseIntensity = 0.2,
  })  : assert(blend > 0.0 && blend <= 10.0, 'Blend must be between 0 and 10.'),
        assert(noiseIntensity >= 0.0 && noiseIntensity <= 1.0,
            'Noise intensity must be between 0.0 and 1.0.');

  /// The blending power between the mesh gradient points.
  final double blend;

  /// The intensity of the noise texture overlay.
  final double noiseIntensity;

  /// Creates a copy of these options with the given fields replaced.
  MeshGradientOptions copyWith({
    double? blend,
    double? noiseIntensity,
  }) {
    return MeshGradientOptions(
      blend: blend ?? this.blend,
      noiseIntensity: noiseIntensity ?? this.noiseIntensity,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MeshGradientOptions &&
          runtimeType == other.runtimeType &&
          blend == other.blend &&
          noiseIntensity == other.noiseIntensity;

  @override
  int get hashCode => Object.hash(blend, noiseIntensity);

  @override
  String toString() =>
      'MeshGradientOptions(blend: $blend, noiseIntensity: $noiseIntensity)';
}
