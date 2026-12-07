import 'package:flutter/foundation.dart';

/// Makes an [AnimatedMeshGradient] bend the content behind it, as if the mesh
/// were a sheet of moving glass.
///
/// A picture of that content is taken when [strength] rises above 0. For as
/// long as it stays above 0, the picture is pushed along the slopes of a
/// calm, broad copy of the gradient's own field: the same turning blends that
/// make its colours, on a slower clock ([flowPace]), turning less
/// ([flowTwist]), without their quick ripples and read across a wide span
/// ([flowBreadth]), so the content swells in a few broad places. The field
/// also turns and circles at a steady rate, so the swells keep travelling
/// across the content and never settle. The gradient itself is drawn as it is without a
/// distortion, at [opacity].
///
/// The content to bend is marked with a [MeshGradientBackdrop] and passed to
/// [AnimatedMeshGradient.backdrop]. Without one there is nothing to bend and
/// the gradient is drawn alone.
///
/// Lengths are in logical pixels; defaults are tuned for a full phone screen.
@immutable
class MeshGradientDistortion {
  const MeshGradientDistortion({
    this.strength = 1.0,
    this.opacity = 1.0,
    this.flow = 40.0,
    this.flowBreadth = 0.25,
    this.flowPace = 0.15,
    this.flowTwist = 0.35,
    this.flowAberration = 0.2,
  })  : assert(strength >= 0.0 && strength <= 1.0, 'strength must be between 0 and 1'),
        assert(opacity >= 0.0 && opacity <= 1.0, 'opacity must be between 0 and 1'),
        assert(flow >= 0.0),
        assert(flowBreadth > 0.0),
        assert(flowPace >= 0.0),
        assert(flowTwist >= 0.0),
        assert(flowAberration >= 0.0);

  /// How strong the whole effect is, 0 (off) to 1. It scales the bend and the
  /// gradient's colour, and fades the picture of the content in and out, so
  /// animating it from 0 and back eases the effect in and out. Rising above 0
  /// takes a new picture; returning to 0 releases it.
  final double strength;

  /// The gradient colour's opacity at its fullest.
  final double opacity;

  /// How far, at most, the content is pushed where a swell is steepest. 0
  /// turns the bend off.
  final double flow;

  /// Over what share of the area's short side the swells are read: larger
  /// is broader and smoother, with fewer swells.
  final double flowBreadth;

  /// How fast the swells travel, as a share of the gradient's own pace: below
  /// 1 they move more slowly than the colours. Their motion is steady at any
  /// pace above 0.
  final double flowPace;

  /// How much the swells turn with the mesh, as a share of its own turning:
  /// below 1 they fold into fewer, broader swells.
  final double flowTwist;

  /// How far red and blue part, as a share of how far the content moved (at
  /// most a few pixels).
  final double flowAberration;

  /// These settings with [flow] multiplied by [factor], for an area smaller
  /// or larger than the phone screen the defaults are tuned for.
  MeshGradientDistortion scaled(double factor) {
    assert(factor > 0);
    return copyWith(flow: flow * factor);
  }

  MeshGradientDistortion copyWith({
    double? strength,
    double? opacity,
    double? flow,
    double? flowBreadth,
    double? flowPace,
    double? flowTwist,
    double? flowAberration,
  }) {
    return MeshGradientDistortion(
      strength: strength ?? this.strength,
      opacity: opacity ?? this.opacity,
      flow: flow ?? this.flow,
      flowBreadth: flowBreadth ?? this.flowBreadth,
      flowPace: flowPace ?? this.flowPace,
      flowTwist: flowTwist ?? this.flowTwist,
      flowAberration: flowAberration ?? this.flowAberration,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MeshGradientDistortion &&
          other.strength == strength &&
          other.opacity == opacity &&
          other.flow == flow &&
          other.flowBreadth == flowBreadth &&
          other.flowPace == flowPace &&
          other.flowTwist == flowTwist &&
          other.flowAberration == flowAberration;

  @override
  int get hashCode => Object.hash(strength, opacity, flow, flowBreadth, flowPace, flowTwist, flowAberration);

  @override
  String toString() => 'MeshGradientDistortion(strength: $strength, opacity: $opacity, flow: $flow, '
      'flowBreadth: $flowBreadth, flowPace: $flowPace, flowTwist: $flowTwist, flowAberration: $flowAberration)';
}
