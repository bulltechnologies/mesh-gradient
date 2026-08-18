import 'package:flutter/material.dart';
import 'package:mesh_gradient/src/models/mesh_gradient_layout.dart';
import 'package:mesh_gradient/src/widgets/mesh_gradient/mesh_gradient_point.dart';

/// A predefined, designer-crafted mesh gradient theme containing curated
/// color palettes and optional options.
class MeshGradientPreset {
  /// Creates a custom [MeshGradientPreset].
  const MeshGradientPreset({
    required this.name,
    required this.colors,
    this.description,
  });

  /// The human-readable name of the preset.
  final String name;

  /// An optional description of the preset's aesthetic.
  final String? description;

  /// The list of colors used in this preset.
  final List<Color> colors;

  /// Generates a list of [MeshGradientPoint]s from this preset using the given [layout].
  List<MeshGradientPoint> toPoints({
    MeshGradientLayout layout = MeshGradientLayout.organic,
    int? seed,
  }) {
    return MeshGradientPoint.generate(
      colors: colors,
      layout: layout,
      seed: seed,
    );
  }

  /// Warm sunset palette blending golden yellow, coral, deep rose, and purple.
  static const MeshGradientPreset sunset = MeshGradientPreset(
    name: 'Sunset',
    description: 'Warm evening glow with coral, gold, rose, and twilight purple.',
    colors: [
      Color(0xFFFF5E3A),
      Color(0xFFFF2A68),
      Color(0xFFFFD200),
      Color(0xFF9013FE),
    ],
  );

  /// Vibrant northern lights with neon green, cyan, emerald, and electric violet.
  static const MeshGradientPreset aurora = MeshGradientPreset(
    name: 'Aurora',
    description: 'Vibrant northern lights with electric green, cyan, and violet.',
    colors: [
      Color(0xFF00F2FE),
      Color(0xFF4FACFE),
      Color(0xFF00FF87),
      Color(0xFF60EFFF),
    ],
  );

  /// Deep oceanic blend of navy, turquoise, cyan, and seafoam.
  static const MeshGradientPreset ocean = MeshGradientPreset(
    name: 'Ocean',
    description: 'Deep oceanic currents with navy, turquoise, and aquamarine.',
    colors: [
      Color(0xFF0F2027),
      Color(0xFF203A43),
      Color(0xFF2C5364),
      Color(0xFF00C9FF),
    ],
  );

  /// Playful confectionery palette with bubblegum pink, lavender, and mint.
  static const MeshGradientPreset candy = MeshGradientPreset(
    name: 'Candy',
    description: 'Sweet pastel palette with pink, lavender, peach, and mint.',
    colors: [
      Color(0xFFFF9A9E),
      Color(0xFFFAD0C4),
      Color(0xFFA18CD1),
      Color(0xFFFBC2EB),
    ],
  );

  /// Retro 80s synthwave with neon magenta, cyber cyan, and deep purple.
  static const MeshGradientPreset synthwave = MeshGradientPreset(
    name: 'Synthwave',
    description: '80s retro-futurism with neon magenta, cyan, and deep indigo.',
    colors: [
      Color(0xFFFF007F),
      Color(0xFF7928CA),
      Color(0xFF00F0FF),
      Color(0xFFFF8000),
    ],
  );

  /// Deep cosmic void with midnight navy, magenta starlight, and violet nebula.
  static const MeshGradientPreset deepSpace = MeshGradientPreset(
    name: 'Deep Space',
    description: 'Cosmic nebula with midnight blue, violet, and stellar magenta.',
    colors: [
      Color(0xFF0D0826),
      Color(0xFF2B0938),
      Color(0xFF5C0E61),
      Color(0xFF8F1668),
    ],
  );

  /// Lush emerald forest with jade, lime, mint, and deep pine.
  static const MeshGradientPreset emerald = MeshGradientPreset(
    name: 'Emerald',
    description: 'Lush botanical blend of jade, lime, and deep pine green.',
    colors: [
      Color(0xFF0BA360),
      Color(0xFF3CBA92),
      Color(0xFF30DD8A),
      Color(0xFF004E38),
    ],
  );

  /// Intense fiery gradient with crimson, burning amber, and molten gold.
  static const MeshGradientPreset fire = MeshGradientPreset(
    name: 'Fire',
    description: 'Molten flames with crimson, burning amber, and gold.',
    colors: [
      Color(0xFFFF0844),
      Color(0xFFFFB199),
      Color(0xFFFF4500),
      Color(0xFFFFD700),
    ],
  );

  /// Soft pastel aesthetic with muted baby blue, lilac, soft peach, and cream.
  static const MeshGradientPreset pastel = MeshGradientPreset(
    name: 'Pastel',
    description: 'Gentle pastel hues with soft lilac, sky blue, and peach.',
    colors: [
      Color(0xFFE0C3FC),
      Color(0xFF8EC5FC),
      Color(0xFFFEE140),
      Color(0xFFFA709A),
    ],
  );

  /// High-contrast cyberpunk with acid yellow, electric cyan, and laser pink.
  static const MeshGradientPreset cyberpunk = MeshGradientPreset(
    name: 'Cyberpunk',
    description: 'High-contrast dystopian neon with laser pink, cyan, and yellow.',
    colors: [
      Color(0xFFFCEE09),
      Color(0xFFFF0055),
      Color(0xFF00E5FF),
      Color(0xFF7B00FF),
    ],
  );

  /// Calming twilight with periwinkle, lavender, dusk coral, and midnight blue.
  static const MeshGradientPreset twilight = MeshGradientPreset(
    name: 'Twilight',
    description: 'Calm dusk transition with lavender, coral, and midnight blue.',
    colors: [
      Color(0xFF4A00E0),
      Color(0xFF8E2DE2),
      Color(0xFFFF6A88),
      Color(0xFFFF99AC),
    ],
  );

  /// Fresh morning breeze with soft sky cyan, pale mint, and sunlight yellow.
  static const MeshGradientPreset morningBreeze = MeshGradientPreset(
    name: 'Morning Breeze',
    description: 'Crisp morning daylight with sky blue, mint, and soft sunlight.',
    colors: [
      Color(0xFF89F7FE),
      Color(0xFF66A6FF),
      Color(0xFFA8EDEA),
      Color(0xFFFED6E3),
    ],
  );

  /// A collection of all standard presets.
  static const List<MeshGradientPreset> all = [
    sunset,
    aurora,
    ocean,
    candy,
    synthwave,
    deepSpace,
    emerald,
    fire,
    pastel,
    cyberpunk,
    twilight,
    morningBreeze,
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MeshGradientPreset &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          colors.length == other.colors.length &&
          _listEquals(colors, other.colors);

  @override
  int get hashCode => Object.hash(name, Object.hashAll(colors));

  static bool _listEquals(List<Color> a, List<Color> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
