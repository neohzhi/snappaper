import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Placeholders for content that is still loading, shaped like what will
/// replace them so nothing jumps when it arrives.
///
/// Put the [SkeletonBox]es of one screen area inside one [SkeletonGroup]: it
/// drives a single gentle pulse for all of them (standing still when the
/// system asks for reduced motion) and keeps them invisible for a moment, so a
/// load that finishes at once never flashes a placeholder.
class SkeletonGroup extends StatefulWidget {
  const SkeletonGroup({
    super.key,
    required this.child,
    this.delay = const Duration(milliseconds: 180),
    this.semanticsLabel,
  });

  final Widget child;

  /// How long to wait before showing anything.
  final Duration delay;
  final String? semanticsLabel;

  @override
  State<SkeletonGroup> createState() => _SkeletonGroupState();
}

class _SkeletonGroupState extends State<SkeletonGroup>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  Timer? _timer;
  late bool _shown = widget.delay == Duration.zero;

  @override
  void initState() {
    super.initState();
    if (!_shown) {
      _timer = Timer(widget.delay, () {
        if (mounted) setState(() => _shown = true);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse
        ..stop()
        ..value = 0.5;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label:
          widget.semanticsLabel ?? AppLocalizations.of(context).commonLoading,
      child: ExcludeSemantics(
        child: AnimatedOpacity(
          opacity: _shown ? 1 : 0,
          duration: const Duration(milliseconds: 160),
          child: _SkeletonScope(animation: _pulse, child: widget.child),
        ),
      ),
    );
  }
}

class _SkeletonScope extends InheritedWidget {
  const _SkeletonScope({required this.animation, required super.child});

  final Animation<double> animation;

  static Animation<double>? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SkeletonScope>()?.animation;

  @override
  bool updateShouldNotify(_SkeletonScope old) => animation != old.animation;
}

/// One placeholder block. Without a width or height it fills what its parent
/// allows; [widthFactor] is a share of the parent's width.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    this.height,
    this.widthFactor,
    this.radius = 8,
  });

  final double? width;
  final double? height;
  final double? widthFactor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    final pulse = _SkeletonScope.maybeOf(context);

    Widget block(double t) => DecoratedBox(
      decoration: BoxDecoration(
        color: ink.withValues(alpha: 0.06 + 0.06 * t),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: SizedBox(width: width, height: height),
    );

    Widget box = pulse == null
        ? block(0.5)
        : AnimatedBuilder(
            animation: pulse,
            builder: (_, _) => block(Curves.easeInOut.transform(pulse.value)),
          );
    if (widthFactor != null) {
      box = Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(widthFactor: widthFactor, child: box),
      );
    }
    return box;
  }
}

/// A few lines of text, as a block, for text that is being read or loaded.
class SkeletonLines extends StatelessWidget {
  const SkeletonLines({super.key, this.count = 6, this.lineHeight = 14});

  final int count;
  final double lineHeight;

  static const _widths = [1.0, 0.95, 0.88, 1.0, 0.92, 0.6];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          SkeletonBox(
            height: lineHeight,
            widthFactor: _widths[i % _widths.length],
          ),
        ],
      ],
    );
  }
}
