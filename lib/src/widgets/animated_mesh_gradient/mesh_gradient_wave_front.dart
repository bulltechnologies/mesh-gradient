// Ported from Libraries.dev distortion-waves, ios/WaveFront.swift and
// ios/WaveRim.swift (MIT, © 2026 Jakub Antalik; see
// third_party/distortion_waves/LICENSE). Touch lean and particles are left out.

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:mesh_gradient/src/widgets/animated_mesh_gradient/mesh_gradient_distortion.dart';

/// Where the wave is at a moment of its life: a pure function of progress.
///
/// Its life, in order: gravity pulls everything toward the source; the front
/// leaves the source's outline, crosses the area on the style's easing and
/// settles past the far side as its swell, blur and colour die away; the
/// colour it left on the edges is wiped by a second, later front.
@immutable
class MeshGradientWaveFront {
  /// Half the zone over which the shaders cross from one side to the other.
  static const double coverZone = 60.0;
  static const double _arcSquash = 1.4;
  static const double _release = 0.22;
  static const double _gatheredGlow = 0.5;
  static const double _overshoot = 100.0;
  static const double _settleStart = 0.2;
  static const double _settleEnd = 0.55;

  const MeshGradientWaveFront._({
    required this.origin,
    required this.tilt,
    required this.spine,
    required this.radius,
    required this.squash,
    required this.time,
    required this.energy,
    required this.swell,
    required this.size,
    required this.gravity,
    required this.glow,
    required this.clearRadius,
    required this.hairClearRadius,
    required this.rim,
    required this.ring,
    required this.hold,
    required this.launched,
    required this.hasCleared,
  });

  /// The wave at [seconds] into its life (clamped to its duration).
  factory MeshGradientWaveFront.at(double seconds, {required Rect source, required Size size, required MeshGradientDistortion style}) {
    final duration = style.duration;
    final t = seconds.clamp(0.0, duration);
    final sinceLaunch = t - style.anticipation;
    final gathered = smooth(0, math.max(style.anticipation, 0.001), t);
    final x = (sinceLaunch / style.travel).clamp(0.0, 1.0);
    final moved = style.easing.transform(x);

    final ring = style.type == MeshGradientWaveType.center;
    final sideways = style.type == MeshGradientWaveType.horizontal;
    final fullSquash = ring ? 1.0 : _arcSquash;
    final startRadius = math.min(source.width, source.height) / 2;
    final length = sideways ? source.height : source.width;
    final startSpine = ring ? 0.0 : math.max(0.0, length / 2 - startRadius);
    final tilt = sideways ? math.pi / 2 : 0.0;
    final opening = smooth(0, 0.45, moved);

    // The radius at which the front has left the farthest corner.
    final cs = math.cos(tilt), sn = math.sin(tilt);
    var reach = 0.0;
    for (final corner in <Offset>[Offset.zero, Offset(size.width, 0), Offset(0, size.height), Offset(size.width, size.height)]) {
      final dx = corner.dx - source.center.dx;
      final dy = corner.dy - source.center.dy;
      final qx = (cs * dx + sn * dy) * fullSquash;
      final qy = -sn * dx + cs * dy;
      reach = math.max(reach, math.sqrt(qx * qx + qy * qy));
    }
    final crossed = reach + (style.swell + coverZone) * fullSquash;
    final settling = 1 - smooth(_settleStart, _settleEnd, x);

    final launchRadius = startRadius + math.max(style.launchGap, 0.0);
    final radius = sinceLaunch < 0
        ? launchRadius + style.inhale * (1 - gathered)
        : launchRadius + (crossed + _overshoot - launchRadius) * moved;

    final gatheredGlow = math.min(_gatheredGlow * math.max(style.gatherGlow, 0.0), 1.0);
    final glow = sinceLaunch < 0
        ? gatheredGlow * gathered
        : (gatheredGlow + (1 - gatheredGlow) * smooth(0, 0.07, x)) * settling;

    final clearStart = startRadius - style.rimSoftness;
    final clearEnd = reach + (style.rimSoftness + style.swell) * fullSquash;
    final clearRadius = clearStart +
        (clearEnd - clearStart) * style.rimEasing.transform((sinceLaunch - style.linger) / math.max(style.rimFade, 0.01));
    final hairClearRadius = clearStart +
        (clearEnd - clearStart) *
            style.rimEasing.transform(
                (sinceLaunch - style.linger - style.hairlineLinger) / math.max(style.hairlineFade, 0.01));

    return MeshGradientWaveFront._(
      origin: source.center,
      tilt: tilt,
      spine: startSpine * (1 - opening),
      radius: radius,
      squash: 1 + (fullSquash - 1) * smooth(0, 0.5, moved),
      time: t,
      energy: smooth(0, 0.05, x) * settling,
      swell: style.swell * smooth(0, 0.3, moved),
      size: size,
      gravity: style.pull * gathered * (1 - smooth(0, _release, sinceLaunch)),
      glow: glow,
      clearRadius: clearRadius,
      hairClearRadius: hairClearRadius,
      rim: style.rimStrength * smooth(0, 0.1, x) * (1 - smooth(0.9, 1, t / duration)),
      ring: ring,
      hold: ring ? startRadius : 0,
      launched: sinceLaunch > 0,
      hasCleared: radius > crossed,
    );
  }

  final Offset origin;

  /// How far the wave's frame is turned, radians.
  final double tilt;

  /// Half-length of the straight part of the pill the front is an offset of.
  final double spine;

  /// Distance of the front from that spine.
  final double radius;

  /// Scale of the x axis in the field: above 1 the front bows.
  final double squash;
  final double time;

  /// How strongly the swell and the blur act, 0–1.
  final double energy;
  final double swell;
  final Size size;

  /// How far the content is pulled toward the source.
  final double gravity;

  /// How strong the colour on the front is, 0–1.
  final double glow;

  /// Distance of the later front that wipes the colour off the edges.
  final double clearRadius;

  /// Distance of the front that wipes the hairline off them, later still.
  final double hairClearRadius;

  /// Opacity of the colour on the edges, 0–1.
  final double rim;

  /// True for a ring spreading from the source's centre.
  final bool ring;

  /// Radius of a source the wave leaves alone (a ring's), 0 for an arc.
  final double hold;
  final bool launched;

  /// True once the front has crossed the whole area.
  final bool hasCleared;

  /// The field as the shader reads it, in the library's order, padded to 20.
  List<double> get packed => <double>[
        origin.dx, origin.dy, spine, radius, squash, //
        time, energy, swell, size.width, size.height,
        gravity, glow, clearRadius, rim, tilt,
        ring ? 1 : 0, hold, launched ? 1 : 0, hairClearRadius, 0,
      ];

  /// The source rectangle for [style] in an area of [size].
  static Rect sourceRect(MeshGradientDistortion style, Size size) {
    final width = style.sourceSize.width.isFinite ? style.sourceSize.width : math.max(size.width - 32, 1.0);
    final height = style.sourceSize.height.isFinite ? style.sourceSize.height : math.max(size.height - 32, 1.0);
    final centre = style.origin.withinRect(Offset.zero & size);
    return Rect.fromCenter(center: centre, width: width, height: height);
  }

  static double smooth(double a, double b, double x) {
    final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  /// The seven lumps that make the edge colour uneven: centre along the
  /// perimeter, length and depth of each, flattened (WaveRim).
  static List<double> rimLumps(double time, Size size, double cornerRadius, double pulse) {
    final ex = math.max(size.width / 2 - cornerRadius, 0.0);
    final ey = math.max(size.height / 2 - cornerRadius, 0.0);
    final perimeter = 4 * (ex + ey + 0.5 * math.pi * cornerRadius);
    const n = 7.0;
    final out = <double>[];
    for (var i = 0; i < 7; i++) {
      final fi = i.toDouble();
      final a = _hash(fi, 12.9898, 1.3);
      final b = _hash(fi, 78.233, 4.1);
      final c = _hash(fi, 39.425, 2.7);
      final centre = perimeter * (fi + 0.35 * a) / n + time * (-22 + 44 * b) * (1 + 2 * pulse);
      final length = perimeter / n * (0.2 + 0.25 * c);
      final breath = (0.25 + 0.3 * pulse) * math.sin(time * (1.1 + 1.2 * a) * (1 + pulse) + fi * 2.4);
      final depth = (0.2 + 2.6 * b) * (1 + breath);
      out.addAll(<double>[centre, length, depth]);
    }
    return out;
  }

  static double _hash(double i, double a, double b) {
    final x = math.sin(i * a + b) * 43758.5453;
    return x - x.floorToDouble();
  }
}
