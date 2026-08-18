/// The layout strategy used to automatically position points in a mesh gradient.
enum MeshGradientLayout {
  /// An organic, fluid distribution with dynamic asymmetry for rich visual blends.
  organic,

  /// Positions points near the 4 corners of the gradient canvas.
  corners,

  /// Distributes points along a diagonal flow from top-left to bottom-right.
  diagonal,

  /// Places a focal point in the center with surrounding orbital points.
  radial,

  /// Distributes points across a structured grid (e.g. 2x2 or 2x3).
  grid,

  /// Randomly distributes points within the canvas using a deterministic seed.
  random,
}
