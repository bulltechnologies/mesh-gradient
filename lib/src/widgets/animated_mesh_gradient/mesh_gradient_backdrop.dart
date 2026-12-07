import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Links a [MeshGradientBackdrop] to the [AnimatedMeshGradient] that bends
/// it. Create one per screen and pass it to both.
class MeshGradientBackdropController {
  _RenderMeshGradientBackdrop? _renderObject;

  /// The colour drawn under the picture where the content is see-through,
  /// so the bent picture fully covers the live content beneath it.
  Color get color => _renderObject?.color ?? const Color(0x00000000);

  /// Whether a [MeshGradientBackdrop] using this controller is on screen.
  bool get isAttached => _renderObject?.attached ?? false;

  /// Takes a picture of the backdrop where [area] covers it, in physical
  /// pixels at [pixelRatio]. [area] is the gradient's own render box.
  ///
  /// Returns null when nothing is attached or the two do not overlap.
  Future<MeshGradientBackdropSnapshot?> capture(RenderBox area, double pixelRatio) async {
    final boundary = _renderObject;
    if (boundary == null || !boundary.attached || !area.attached || !area.hasSize) return null;
    final toBackdrop = area.getTransformTo(boundary);
    final inBackdrop = MatrixUtils.transformRect(toBackdrop, Offset.zero & area.size);
    final overlap = inBackdrop.intersect(Offset.zero & boundary.size);
    if (overlap.width < 1 || overlap.height < 1) return null;
    // Whole physical pixels, so the picture lines up with the screen.
    final region = Rect.fromLTRB(
      (overlap.left * pixelRatio).floorToDouble() / pixelRatio,
      (overlap.top * pixelRatio).floorToDouble() / pixelRatio,
      (overlap.right * pixelRatio).ceilToDouble() / pixelRatio,
      (overlap.bottom * pixelRatio).ceilToDouble() / pixelRatio,
    );
    final image = await boundary.captureRegion(region, pixelRatio);
    if (image == null) return null;
    final toArea = Matrix4.tryInvert(toBackdrop);
    if (toArea == null) {
      image.dispose();
      return null;
    }
    return MeshGradientBackdropSnapshot._(image, MatrixUtils.transformRect(toArea, region), boundary.color);
  }
}

/// A picture of a [MeshGradientBackdrop], with where it lies in the gradient.
class MeshGradientBackdropSnapshot {
  MeshGradientBackdropSnapshot._(this.image, this.rect, this.color);

  /// The picture, in physical pixels.
  final ui.Image image;

  /// Where the picture lies, in the gradient's own coordinates.
  final Rect rect;

  /// The colour under the picture where the content is see-through.
  final Color color;

  void dispose() => image.dispose();
}

/// Marks the content an [AnimatedMeshGradient]'s distortion bends, through
/// the gradient's `backdrop` controller.
///
/// It is a repaint boundary: the gradient reads its last painted frame when
/// the distortion starts. Put it around what is painted beneath the gradient, and
/// not around the gradient itself or anything drawn above it, or those would
/// be in the picture too.
class MeshGradientBackdrop extends SingleChildRenderObjectWidget {
  const MeshGradientBackdrop({super.key, required this.controller, this.color = const Color(0x00000000), super.child});

  final MeshGradientBackdropController controller;

  /// Drawn under the picture (not live) where the content is see-through,
  /// and around it wherever the gradient reaches past the content: usually
  /// the page's background colour. Transparent (the default) draws the
  /// picture only where it was taken.
  final Color color;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMeshGradientBackdrop(controller, color);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderMeshGradientBackdrop)
      ..controller = controller
      ..color = color;
  }
}

class _RenderMeshGradientBackdrop extends RenderRepaintBoundary {
  _RenderMeshGradientBackdrop(MeshGradientBackdropController controller, this.color) : _controller = controller {
    _controller._renderObject = this;
  }

  Color color;
  MeshGradientBackdropController _controller;

  set controller(MeshGradientBackdropController value) {
    if (identical(value, _controller)) return;
    if (identical(_controller._renderObject, this)) _controller._renderObject = null;
    _controller = value;
    _controller._renderObject = this;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _controller._renderObject = this;
  }

  @override
  void dispose() {
    if (identical(_controller._renderObject, this)) _controller._renderObject = null;
    super.dispose();
  }

  Future<ui.Image?> captureRegion(Rect region, double pixelRatio) async {
    // A boundary not painted yet has no layer to read.
    final offsetLayer = layer;
    if (offsetLayer is! OffsetLayer) return null;
    return offsetLayer.toImage(region, pixelRatio: pixelRatio);
  }
}
