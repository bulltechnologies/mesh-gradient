import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// An optional wave that travels through an [AnimatedMeshGradient], bending
/// the gradient like a moving lens, splitting its colours at the crest and
/// leaving a rainbow light on the crest and the edges.
///
/// Waves start at [origin] and spread outward as rings, one every [period],
/// each taking [travel] to reach the farthest corner and fading as it goes.
/// It suits an "AI is working" gradient: a photo or an edit being processed.
///
/// Set it on [AnimatedMeshGradientOptions.distortion]; `null` (the default)
/// draws the gradient exactly as before at no extra cost. [strength] scales
/// the whole effect, so animating it from 0 eases the waves in.
///
/// Wave time runs in real seconds, independent of
/// [AnimatedMeshGradientOptions.speed]; the controller's speed multiplier and
/// pausing apply to both.
@immutable
class MeshGradientDistortion {
  const MeshGradientDistortion({
    this.strength = 1.0,
    this.origin = Alignment.bottomCenter,
    this.amplitude = 18.0,
    this.lensWidth = 56.0,
    this.period = const Duration(milliseconds: 2400),
    this.travel = const Duration(milliseconds: 2000),
    this.aberration = 4.0,
    this.rim = 0.3,
    this.edgeGlow = 0.3,
    this.edgeWidth = 12.0,
  })  : assert(strength >= 0.0 && strength <= 1.0, 'strength must be between 0 and 1'),
        assert(amplitude >= 0.0),
        assert(lensWidth > 0.0),
        assert(aberration >= 0.0),
        assert(rim >= 0.0),
        assert(edgeGlow >= 0.0),
        assert(edgeWidth >= 0.0);

  /// Waves rising from the bottom edge, as from a button below the content.
  const MeshGradientDistortion.vertical({double strength = 1.0})
      : this(strength: strength, origin: const Alignment(0, 1.25));

  /// Waves crossing from the left edge.
  const MeshGradientDistortion.horizontal({double strength = 1.0})
      : this(strength: strength, origin: const Alignment(-1.25, 0));

  /// Rings spreading from the centre.
  const MeshGradientDistortion.center({double strength = 1.0})
      : this(strength: strength, origin: Alignment.center, travel: const Duration(milliseconds: 1600));

  /// How strong the whole effect is, 0 (off) to 1.
  final double strength;

  /// Where waves start. Values beyond ±1 start them outside the area, so the
  /// crest arrives as a gentle arc instead of a ring.
  final Alignment origin;

  /// How far, in logical pixels, the crest bends the gradient.
  final double amplitude;

  /// How wide, in logical pixels, the bent band around the crest is.
  final double lensWidth;

  /// Time between one wave and the next.
  final Duration period;

  /// Time a wave takes to reach the farthest corner.
  final Duration travel;

  /// How far apart, in logical pixels, red and blue are split at the crest.
  /// 0 turns the split off and makes the effect about three times cheaper.
  final double aberration;

  /// Brightness of the rainbow light along the crest. 0 turns it off.
  final double rim;

  /// Brightness of the colour the waves leave along the edges. 0 turns it off.
  final double edgeGlow;

  /// How far in from the edges, in logical pixels, that colour reaches.
  final double edgeWidth;

  MeshGradientDistortion copyWith({
    double? strength,
    Alignment? origin,
    double? amplitude,
    double? lensWidth,
    Duration? period,
    Duration? travel,
    double? aberration,
    double? rim,
    double? edgeGlow,
    double? edgeWidth,
  }) {
    return MeshGradientDistortion(
      strength: strength ?? this.strength,
      origin: origin ?? this.origin,
      amplitude: amplitude ?? this.amplitude,
      lensWidth: lensWidth ?? this.lensWidth,
      period: period ?? this.period,
      travel: travel ?? this.travel,
      aberration: aberration ?? this.aberration,
      rim: rim ?? this.rim,
      edgeGlow: edgeGlow ?? this.edgeGlow,
      edgeWidth: edgeWidth ?? this.edgeWidth,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MeshGradientDistortion &&
          other.strength == strength &&
          other.origin == origin &&
          other.amplitude == amplitude &&
          other.lensWidth == lensWidth &&
          other.period == period &&
          other.travel == travel &&
          other.aberration == aberration &&
          other.rim == rim &&
          other.edgeGlow == edgeGlow &&
          other.edgeWidth == edgeWidth;

  @override
  int get hashCode =>
      Object.hash(strength, origin, amplitude, lensWidth, period, travel, aberration, rim, edgeGlow, edgeWidth);

  @override
  String toString() =>
      'MeshGradientDistortion(strength: $strength, origin: $origin, amplitude: $amplitude, lensWidth: $lensWidth, '
      'period: $period, travel: $travel, aberration: $aberration, rim: $rim, edgeGlow: $edgeGlow, edgeWidth: $edgeWidth)';
}
