import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:snappaper/app/theme/app_theme.dart';
import 'package:snappaper/core/widgets/skeleton.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// One page in the viewer: pinch to zoom, double-tap to toggle 2.5x.
/// Reports whether it is zoomed so the PageView can stop swiping meanwhile.
class ZoomablePage extends StatefulWidget {
  const ZoomablePage({
    super.key,
    required this.path,
    required this.onZoomChanged,
    this.onMultiTouchChanged,
    this.padding = const EdgeInsets.fromLTRB(14, 56, 14, 14),
  });
  final String path;

  /// Space around the page inside the zoomable area. The page can be panned
  /// until this space is on screen, so a bar floating over the viewer (the
  /// "2 / 5" tag on top, the pill row at the bottom) never has to cover a
  /// part of the photo the user cannot reach.
  final EdgeInsets padding;
  final ValueChanged<bool> onZoomChanged;

  /// True while two or more fingers are down, so the pager stops swiping before a pinch starts.
  final ValueChanged<bool>? onMultiTouchChanged;

  @override
  State<ZoomablePage> createState() => _ZoomablePageState();
}

class _ZoomablePageState extends State<ZoomablePage>
    with SingleTickerProviderStateMixin {
  final TransformationController _controller = TransformationController();
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  Animation<Matrix4>? _animation;
  Offset _tapPosition = Offset.zero;
  bool _zoomed = false;
  final Set<int> _pointers = <int>{};
  bool _multi = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTransform);
  }

  @override
  void dispose() {
    _controller.removeListener(_onTransform);
    _animation?.removeListener(_tick);
    _controller.dispose();
    _anim.dispose();
    // Tell the pager when this page leaves zoomed or touched; after the frame, as the tree is locked.
    final wasZoomed = _zoomed;
    final wasMulti = _multi;
    final onZoom = widget.onZoomChanged;
    final onMulti = widget.onMultiTouchChanged;
    if (wasZoomed || wasMulti) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (wasZoomed) onZoom(false);
        if (wasMulti) onMulti?.call(false);
      });
    }
    super.dispose();
  }

  void _pointerChanged() {
    final multi = _pointers.length >= 2;
    if (multi != _multi) {
      _multi = multi;
      widget.onMultiTouchChanged?.call(multi);
    }
  }

  void _onTransform() {
    final zoomed = _controller.value.getMaxScaleOnAxis() > 1.02;
    if (zoomed != _zoomed) {
      _zoomed = zoomed;
      widget.onZoomChanged(zoomed);
    }
  }

  void _animateTo(Matrix4 end) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _stopAnimation();
      _controller.value = end;
      return;
    }
    _animation?.removeListener(_tick);
    _animation = Matrix4Tween(begin: _controller.value, end: end).animate(
      CurvedAnimation(parent: _anim, curve: Curves.easeOut),
    )..addListener(_tick);
    _anim.forward(from: 0);
  }

  void _tick() => _controller.value = _animation!.value;

  /// A finger gesture takes over from a running double-tap animation, or the
  /// two would keep overwriting each other's transform.
  void _stopAnimation() {
    if (_anim.isAnimating) _anim.stop();
  }

  void _toggleZoom() {
    if (_zoomed) {
      _animateTo(Matrix4.identity());
    } else {
      const s = 2.5;
      final tx = -_tapPosition.dx * (s - 1);
      final ty = -_tapPosition.dy * (s - 1);
      _animateTo(Matrix4(s, 0, 0, 0, 0, s, 0, 0, 0, 0, 1, 0, tx, ty, 0, 1));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (e) {
        _pointers.add(e.pointer);
        _pointerChanged();
      },
      onPointerUp: (e) {
        _pointers.remove(e.pointer);
        _pointerChanged();
      },
      onPointerCancel: (e) {
        _pointers.remove(e.pointer);
        _pointerChanged();
      },
      child: GestureDetector(
        onDoubleTapDown: (d) => _tapPosition = d.localPosition,
        onDoubleTap: _toggleZoom,
        child: InteractiveViewer(
          transformationController: _controller,
          minScale: 1.0,
          maxScale: 5.0,
          onInteractionStart: (_) => _stopAnimation(),
          child: Center(
            child: Padding(
              padding: widget.padding,
              child: Material(
                elevation: 4,
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                clipBehavior: Clip.antiAlias,
                child: Image.file(
                  File(widget.path),
                  fit: BoxFit.contain,
                  cacheWidth: 2200,
                  gaplessPlayback: true,
                  frameBuilder:
                      (context, child, frame, wasSynchronouslyLoaded) {
                        if (wasSynchronouslyLoaded) return child;
                        return AnimatedSwitcher(
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : const Duration(milliseconds: 200),
                          child: frame == null
                              ? const _PagePlaceholder(key: ValueKey('loading'))
                              : KeyedSubtree(
                                  key: const ValueKey('page'),
                                  child: child,
                                ),
                        );
                      },
                  errorBuilder: (_, _, _) => const Padding(
                    padding: EdgeInsets.all(48),
                    child: Icon(Icons.broken_image_outlined, size: 48),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// An empty sheet of paper (A4 proportions) shown while a page is decoded.
class _PagePlaceholder extends StatelessWidget {
  const _PagePlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return SkeletonGroup(
      delay: const Duration(milliseconds: 150),
      semanticsLabel: AppLocalizations.of(context).docLoadingPage,
      child: const AspectRatio(
        aspectRatio: 0.72,
        child: SkeletonBox(radius: 0),
      ),
    );
  }
}
