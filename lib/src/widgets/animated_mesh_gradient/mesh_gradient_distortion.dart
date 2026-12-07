import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Which way a [MeshGradientDistortion] wave travels.
enum MeshGradientWaveType {
  /// Bottom to top: from a wide source's own outline, such as a text field or
  /// a button below the content, opening into an arc.
  vertical,

  /// Left to right: the vertical wave on its side, from a tall source at the
  /// left.
  horizontal,

  /// A ring spreading evenly from the source's centre. The source itself is
  /// left alone.
  center,
}

/// A timing curve with the same control points as CSS `cubic-bezier()`.
@immutable
class MeshGradientWaveEasing {
  const MeshGradientWaveEasing(this.x1, this.y1, this.x2, this.y2);

  final double x1;
  final double y1;
  final double x2;
  final double y2;

  /// The eased value at [x], clamped to 0–1.
  double transform(double x) {
    if (x <= 0) return 0;
    if (x >= 1) return 1;
    var low = 0.0;
    var high = 1.0;
    for (var i = 0; i < 24; i++) {
      final s = (low + high) / 2;
      if (_bezier(s, x1, x2) < x) {
        low = s;
      } else {
        high = s;
      }
    }
    return _bezier((low + high) / 2, y1, y2);
  }

  static double _bezier(double s, double a, double b) {
    final r = 1 - s;
    return 3 * r * r * s * a + 3 * r * s * s * b + s * s * s;
  }

  @override
  bool operator ==(Object other) =>
      other is MeshGradientWaveEasing && other.x1 == x1 && other.y1 == y1 && other.x2 == x2 && other.y2 == y2;

  @override
  int get hashCode => Object.hash(x1, y1, x2, y2);
}

/// Makes an [AnimatedMeshGradient] bend the content behind it, as if the mesh
/// were a sheet of moving glass: a picture of that content is taken when the
/// strength rises above 0, and two things bend it.
///
/// * The flow, for as long as the strength is above 0: the content is
///   refracted along the slopes of the gradient's own colour bands, read from
///   the same animated field at the same moment, so it bends where the colours
///   change and moves exactly with them. The gradient itself is drawn as it
///   is without a distortion, at [opacity].
/// * The wave, once each time the strength rises: a front leaves the source,
///   lifts the content like a lens, blurs it around the front, splits its
///   colours and leaves the gradient's colour on the front and the edges,
///   then settles. Set [repeat] to play it again after each [pause].
///
/// The wave is ported from Libraries.dev's distortion-waves (MIT, © 2026
/// Jakub Antalik): the same wave life (anticipation pull, travel, settle,
/// edge colour wiped by a later front) and the same lens, progressive blur,
/// spectral split and edge colour. The library's colour palette is replaced
/// by the mesh gradient's colours, and its touch lean and particles are not
/// ported.
///
/// The content to bend is marked with a [MeshGradientBackdrop] and passed to
/// [AnimatedMeshGradient.backdrop]. Without one there is nothing to bend: the
/// gradient is drawn with the wave's colour on its front and edges only.
///
/// Lengths are in logical pixels and times in seconds. Defaults are the
/// library's tuned values for a full phone screen.
@immutable
class MeshGradientDistortion {
  const MeshGradientDistortion({
    this.strength = 1.0,
    this.type = MeshGradientWaveType.vertical,
    this.origin = Alignment.bottomCenter,
    this.sourceSize = const Size(double.infinity, 52),
    this.opacity = 1.0,
    this.tint = 1.0,
    this.anticipation = 0.5,
    this.travel = 2.28,
    this.launchGap = 0.0,
    this.linger = -0.35,
    this.rimFade = 3.03,
    this.easing = const MeshGradientWaveEasing(0.22, 1, 0.36, 1),
    this.rimEasing = const MeshGradientWaveEasing(0.42, 0, 0.58, 1),
    this.pull = 24.0,
    this.inhale = 56.0,
    this.gatherGlow = 0.33,
    this.amplitude = 34.0,
    this.lensWidth = 150.0,
    this.aberration = 0.78,
    this.swell = 22.0,
    this.blur = 18.0,
    this.blurAhead = 90.0,
    this.blurBehind = 240.0,
    this.lead = 130.0,
    this.tail = 300.0,
    this.bandStrength = 0.92,
    this.rimWidth = 14.0,
    this.rimUnevenness = 1.0,
    this.rimStrength = 0.82,
    this.rimSoftness = 343.0,
    this.cornerRadius = 62.0,
    this.rimPulse = 0.6,
    this.hairlineWidth = 1.5,
    this.hairlineOpacity = 0.9,
    this.hairlineWhite = 0.95,
    this.hairlineLinger = 0.47,
    this.hairlineFade = 3.0,
    this.pause = 0.0,
    this.repeat = false,
    this.flow = 14.0,
    this.flowAberration = 0.35,
  })  : assert(flow >= 0.0),
        assert(flowAberration >= 0.0),
        assert(strength >= 0.0 && strength <= 1.0, 'strength must be between 0 and 1'),
        assert(opacity >= 0.0 && opacity <= 1.0, 'opacity must be between 0 and 1'),
        assert(tint >= 0.0 && tint <= 1.0, 'tint must be between 0 and 1'),
        assert(anticipation >= 0.0),
        assert(travel > 0.0),
        assert(rimFade > 0.0),
        assert(hairlineFade > 0.0),
        assert(amplitude >= 0.0),
        assert(lensWidth > 0.0),
        assert(aberration >= 0.0),
        assert(blur >= 0.0),
        assert(blurAhead > 0.0 && blurBehind > 0.0),
        assert(lead > 0.0 && tail > 0.0),
        assert(rimWidth > 0.0),
        assert(rimSoftness > 0.0),
        assert(pause >= 0.0);

  /// The library's vertical wave: up from a wide source at the bottom.
  const MeshGradientDistortion.vertical({
    double strength = 1.0,
    Alignment origin = Alignment.bottomCenter,
    Size sourceSize = const Size(double.infinity, 52),
    double opacity = 1.0,
    double tint = 1.0,
  }) : this(strength: strength, origin: origin, sourceSize: sourceSize, opacity: opacity, tint: tint);

  /// The library's horizontal wave: right from a tall source at the left.
  const MeshGradientDistortion.horizontal({
    double strength = 1.0,
    Alignment origin = Alignment.centerLeft,
    Size sourceSize = const Size(52, double.infinity),
    double opacity = 1.0,
    double tint = 1.0,
  }) : this(
          strength: strength,
          type: MeshGradientWaveType.horizontal,
          origin: origin,
          sourceSize: sourceSize,
          opacity: opacity,
          tint: tint,
        );

  /// The library's center ring, tuned for a card about 500 pixels tall: a
  /// slower ring, only the pull before it leaves, softer colour and no
  /// chromatic aberration.
  const MeshGradientDistortion.center({
    double strength = 1.0,
    Alignment origin = Alignment.center,
    Size sourceSize = const Size(56, 56),
    double opacity = 1.0,
    double tint = 1.0,
  }) : this(
          strength: strength,
          type: MeshGradientWaveType.center,
          origin: origin,
          sourceSize: sourceSize,
          opacity: opacity,
          tint: tint,
          anticipation: 0.25,
          travel: 3.43,
          rimFade: 2.51,
          hairlineLinger: 0.96,
          bandStrength: 0.6,
          rimStrength: 0.6,
          aberration: 0,
          gatherGlow: 0,
          cornerRadius: 48,
          pull: 14.4,
          inhale: 33.6,
          amplitude: 20.4,
          lensWidth: 90,
          swell: 13.2,
          blur: 10.8,
          blurAhead: 54,
          blurBehind: 144,
          lead: 78,
          tail: 180,
          rimSoftness: 205.8,
        );

  /// How strong the whole effect is, 0 (off) to 1. It scales the bend and
  /// the colour, and fades the picture of the content in and out, so
  /// animating it from 0 and back eases the effect in and out. Rising above 0
  /// takes a new picture; returning to 0 releases it.
  final double strength;

  /// Which way the wave travels.
  final MeshGradientWaveType type;

  /// Where the source's centre is: the wave leaves the source's outline.
  /// Values beyond ±1 put it outside the gradient.
  final Alignment origin;

  /// The source's size. An infinite side spans the gradient, less 16 on
  /// either side.
  final Size sourceSize;

  /// The gradient colour's opacity at its fullest, on the wave's front.
  final double opacity;

  /// The share of [opacity] the gradient colour keeps away from the wave's
  /// front. At 1 (the default) the gradient looks as it does without a
  /// distortion; below 1 it is fainter except on the front.
  final double tint;

  /// Seconds everything is pulled toward the source before the wave leaves.
  final double anticipation;

  /// Seconds from leaving the source to the front having settled.
  final double travel;

  /// How far out from the source's outline the front starts.
  final double launchGap;

  /// Seconds after the launch that the colour on the edges starts to be
  /// wiped away; below 0 it starts before.
  final double linger;

  /// Seconds the colour on the edges takes to be wiped away.
  final double rimFade;

  /// How the front covers its way over [travel].
  final MeshGradientWaveEasing easing;

  /// How the wipe of the edge colour moves over [rimFade].
  final MeshGradientWaveEasing rimEasing;

  /// How far the anticipation pulls the content toward the source.
  final double pull;

  /// How far out the colour that falls onto the source starts.
  final double inhale;

  /// How strong the colour is through the anticipation, 0–2.
  final double gatherGlow;

  /// How far the swell lifts the content as it passes.
  final double amplitude;

  /// Width of the swell.
  final double lensWidth;

  /// How far red and blue part, as a share of how far the content moved.
  final double aberration;

  /// How far the front bends along its length.
  final double swell;

  /// Blur radius on the front.
  final double blur;

  /// Distance ahead of the front over which the blur gathers.
  final double blurAhead;

  /// Distance behind the front over which the blur clears.
  final double blurBehind;

  /// Distance the colour feathers out ahead of the front.
  final double lead;

  /// Length of the colour trailing behind the front.
  final double tail;

  /// Peak strength of the colour on the front, 0–1.
  final double bandStrength;

  /// How far in from the edges the edge colour reaches.
  final double rimWidth;

  /// How uneven the edge colour's thickness is, 0–2.
  final double rimUnevenness;

  /// Peak strength of the edge colour, 0–1.
  final double rimStrength;

  /// How softly the edge colour is wiped away.
  final double rimSoftness;

  /// Corner radius of the area, which the edge colour and hairline follow.
  final double cornerRadius;

  /// How alive the edge colour is, 0–1.
  final double rimPulse;

  /// Width of the hairline on the edge; 0 draws none.
  final double hairlineWidth;

  /// Peak opacity of the hairline, 0–1.
  final double hairlineOpacity;

  /// How far the hairline whitens where the pulse's light runs, 0–1.
  final double hairlineWhite;

  /// Seconds the hairline holds on after the edge colour starts to go.
  final double hairlineLinger;

  /// Seconds the hairline takes to be wiped away.
  final double hairlineFade;

  /// Seconds of rest between one wave and the next, when they [repeat].
  final double pause;

  /// Whether the wave plays again after each [pause]. Off by default: one
  /// wave each time the strength rises above 0, and then the flow alone.
  final bool repeat;

  /// How far, at most, the gradient's moving colour bands bend the content
  /// behind them, for as long as the strength is above 0. 0 turns the flow
  /// off.
  final double flow;

  /// How far red and blue part under the flow, as a share of how far the
  /// content moved.
  final double flowAberration;

  /// Seconds for one wave, by when the swell has settled and the edges have
  /// cleared (the library's duration, without its particles).
  double get duration =>
      anticipation + math.max(math.max(travel * 0.6, linger + rimFade), linger + hairlineLinger + hairlineFade);

  /// Seconds from one wave's start to the next's.
  double get cycle => duration + pause;

  /// These settings with every length multiplied by [factor], for an area
  /// smaller or larger than the phone screen the defaults are tuned for. The
  /// source size and corner radius are kept, as they describe the area.
  MeshGradientDistortion scaled(double factor) {
    assert(factor > 0);
    return copyWith(
      launchGap: launchGap * factor,
      pull: pull * factor,
      inhale: inhale * factor,
      amplitude: amplitude * factor,
      lensWidth: lensWidth * factor,
      swell: swell * factor,
      blur: blur * factor,
      blurAhead: blurAhead * factor,
      blurBehind: blurBehind * factor,
      lead: lead * factor,
      tail: tail * factor,
      rimWidth: rimWidth * factor,
      rimSoftness: rimSoftness * factor,
      flow: flow * factor,
    );
  }

  MeshGradientDistortion copyWith({
    double? strength,
    MeshGradientWaveType? type,
    Alignment? origin,
    Size? sourceSize,
    double? opacity,
    double? tint,
    double? anticipation,
    double? travel,
    double? launchGap,
    double? linger,
    double? rimFade,
    MeshGradientWaveEasing? easing,
    MeshGradientWaveEasing? rimEasing,
    double? pull,
    double? inhale,
    double? gatherGlow,
    double? amplitude,
    double? lensWidth,
    double? aberration,
    double? swell,
    double? blur,
    double? blurAhead,
    double? blurBehind,
    double? lead,
    double? tail,
    double? bandStrength,
    double? rimWidth,
    double? rimUnevenness,
    double? rimStrength,
    double? rimSoftness,
    double? cornerRadius,
    double? rimPulse,
    double? hairlineWidth,
    double? hairlineOpacity,
    double? hairlineWhite,
    double? hairlineLinger,
    double? hairlineFade,
    double? pause,
    bool? repeat,
    double? flow,
    double? flowAberration,
  }) {
    return MeshGradientDistortion(
      strength: strength ?? this.strength,
      type: type ?? this.type,
      origin: origin ?? this.origin,
      sourceSize: sourceSize ?? this.sourceSize,
      opacity: opacity ?? this.opacity,
      tint: tint ?? this.tint,
      anticipation: anticipation ?? this.anticipation,
      travel: travel ?? this.travel,
      launchGap: launchGap ?? this.launchGap,
      linger: linger ?? this.linger,
      rimFade: rimFade ?? this.rimFade,
      easing: easing ?? this.easing,
      rimEasing: rimEasing ?? this.rimEasing,
      pull: pull ?? this.pull,
      inhale: inhale ?? this.inhale,
      gatherGlow: gatherGlow ?? this.gatherGlow,
      amplitude: amplitude ?? this.amplitude,
      lensWidth: lensWidth ?? this.lensWidth,
      aberration: aberration ?? this.aberration,
      swell: swell ?? this.swell,
      blur: blur ?? this.blur,
      blurAhead: blurAhead ?? this.blurAhead,
      blurBehind: blurBehind ?? this.blurBehind,
      lead: lead ?? this.lead,
      tail: tail ?? this.tail,
      bandStrength: bandStrength ?? this.bandStrength,
      rimWidth: rimWidth ?? this.rimWidth,
      rimUnevenness: rimUnevenness ?? this.rimUnevenness,
      rimStrength: rimStrength ?? this.rimStrength,
      rimSoftness: rimSoftness ?? this.rimSoftness,
      cornerRadius: cornerRadius ?? this.cornerRadius,
      rimPulse: rimPulse ?? this.rimPulse,
      hairlineWidth: hairlineWidth ?? this.hairlineWidth,
      hairlineOpacity: hairlineOpacity ?? this.hairlineOpacity,
      hairlineWhite: hairlineWhite ?? this.hairlineWhite,
      hairlineLinger: hairlineLinger ?? this.hairlineLinger,
      hairlineFade: hairlineFade ?? this.hairlineFade,
      pause: pause ?? this.pause,
      repeat: repeat ?? this.repeat,
      flow: flow ?? this.flow,
      flowAberration: flowAberration ?? this.flowAberration,
    );
  }

  List<Object?> get _props => <Object?>[
        strength, type, origin, sourceSize, opacity, tint, anticipation, travel, launchGap, linger, rimFade, //
        easing, rimEasing, pull, inhale, gatherGlow, amplitude, lensWidth, aberration, swell, blur, blurAhead,
        blurBehind, lead, tail, bandStrength, rimWidth, rimUnevenness, rimStrength, rimSoftness, cornerRadius,
        rimPulse, hairlineWidth, hairlineOpacity, hairlineWhite, hairlineLinger, hairlineFade, pause, repeat, flow,
        flowAberration,
      ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is MeshGradientDistortion && listEquals(other._props, _props);

  @override
  int get hashCode => Object.hashAll(_props);

  @override
  String toString() => 'MeshGradientDistortion(type: ${type.name}, strength: $strength, origin: $origin, '
      'sourceSize: $sourceSize, opacity: $opacity, tint: $tint, repeat: $repeat, flow: $flow)';
}
