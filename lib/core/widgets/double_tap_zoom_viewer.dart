import 'package:material_ui/material_ui.dart';

/// Pinch, drag and double-tap to zoom for editor previews.
/// A finger gesture stops a running double-tap animation.
class DoubleTapZoomViewer extends StatefulWidget {
  const DoubleTapZoomViewer({
    super.key,
    required this.child,
    this.maxScale = 5.0,
    this.doubleTapScale = 2.5,
  });

  final Widget child;
  final double maxScale;
  final double doubleTapScale;

  @override
  State<DoubleTapZoomViewer> createState() => _DoubleTapZoomViewerState();
}

class _DoubleTapZoomViewerState extends State<DoubleTapZoomViewer>
    with SingleTickerProviderStateMixin {
  final TransformationController _controller = TransformationController();
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  Animation<Matrix4>? _animation;
  Offset _tapPosition = Offset.zero;

  bool get _zoomed => _controller.value.getMaxScaleOnAxis() > 1.02;

  @override
  void initState() {
    super.initState();
    _anim.addListener(_tick);
  }

  @override
  void dispose() {
    _anim
      ..removeListener(_tick)
      ..dispose();
    _controller.dispose();
    super.dispose();
  }

  void _tick() {
    final a = _animation;
    if (a != null) _controller.value = a.value;
  }

  void _stopAnimation() {
    if (_anim.isAnimating) _anim.stop();
  }

  void _toggleZoom() {
    final Matrix4 end;
    if (_zoomed) {
      end = Matrix4.identity();
    } else {
      final s = widget.doubleTapScale;
      final tx = -_tapPosition.dx * (s - 1);
      final ty = -_tapPosition.dy * (s - 1);
      end = Matrix4(s, 0, 0, 0, 0, s, 0, 0, 0, 0, 1, 0, tx, ty, 0, 1);
    }
    _animation = Matrix4Tween(
      begin: _controller.value,
      end: end,
    ).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOut));
    _anim
      ..reset()
      ..forward();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (d) => _tapPosition = d.localPosition,
      onDoubleTap: _toggleZoom,
      child: InteractiveViewer(
        transformationController: _controller,
        minScale: 1,
        maxScale: widget.maxScale,
        onInteractionStart: (_) => _stopAnimation(),
        child: widget.child,
      ),
    );
  }
}
