import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoDialogAction;
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/app/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Colours every edit screen shares. The stage is the soft tone the signing
/// screen always had; it follows the app's light / dark theme.
class EditorColors {
  const EditorColors._({
    required this.stage,
    required this.pill,
    required this.onPill,
    required this.onPillDisabled,
  });

  final Color stage;

  /// Floating controls that sit on the stage (undo, compare, reset ...).
  final Color pill;
  final Color onPill;
  final Color onPillDisabled;

  /// How opaque the floating pills are (0 = invisible, 1 = solid).
  static const double pillOpacity = 0.72;

  static EditorColors of(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return EditorColors._(
      stage: s.surfaceContainerHighest,
      // Slightly see-through so the page can run underneath the pills.
      pill: s.surface.withValues(alpha: pillOpacity),
      onPill: s.onSurface,
      onPillDisabled: s.onSurface.withValues(alpha: 0.38),
    );
  }
}

/// The single layout used by Crop, Filter, Adjust, Sign and Eraser:
///
///   page on the stage (the screen's own gestures)
///   [leading pills]                         [trailing pills]
///   ┌ rounded sheet ───────────────────────────────────────┐
///   │ the screen's own controls                            │
///   │ ✕              Title                  ✓              │
///   └──────────────────────────────────────────────────────┘
///
/// It also owns the status bar style, the "Discard changes?" guard and the
/// busy overlay, so every edit screen behaves the same way.
class EditorScaffold extends StatelessWidget {
  const EditorScaffold({
    super.key,
    required this.title,
    required this.stage,
    required this.sheet,
    required this.onConfirm,
    this.leading = const [],
    this.trailing = const [],
    this.dirty = false,
    this.busy = false,
    this.busyLabel,
    this.confirmLabel,
    this.discardMessage,
    this.onClose,
    this.showClose = true,
    this.overlapStage = true,
  });

  final String title;

  /// Fills the space above the controls (already inside the top safe area).
  final Widget stage;

  /// Controls inside the rounded sheet, above the ✕ title ✓ bar.
  final List<Widget> sheet;

  /// Pills on the left / right under the page. The row keeps its height when
  /// empty so the page never jumps between screens.
  final List<Widget> leading;
  final List<Widget> trailing;

  /// Null disables the tick.
  final VoidCallback? onConfirm;
  final String? confirmLabel;

  /// Closing asks first while true.
  final bool dirty;

  /// Dims the screen and blocks touches while something is processing.
  final bool busy;
  final String? busyLabel;
  final String? discardMessage;

  /// For a mode that lives inside another screen (document edit mode):
  /// ✕ and the system back gesture call this instead of leaving the route.
  final VoidCallback? onClose;

  /// False for a hub where every change is already applied, so there is
  /// nothing for ✕ to cancel: it would only do what ✓ does. Back still works.
  final bool showClose;

  /// True (default): the page fills the whole area and the pill row floats on
  /// top of it, so the photo can run underneath the pills. False: the pills
  /// keep their own row below the stage (Crop, whose handles sit at the edge).
  final bool overlapStage;

  /// Height of the pill row: 4 top + 48 pills + 12 bottom.
  static const double pillRowHeight = 64;

  /// Asks "Discard changes?". True when the person chooses to discard.
  static Future<bool> askDiscard(
    BuildContext context, {
    String? message,
  }) async {
    final discard = await showAdaptiveDialog<bool>(
      context: context,
      builder: (ctx) {
        final l10n = AppLocalizations.of(ctx);
        final platform = Theme.of(ctx).platform;
        final isCupertino =
            platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
        return AlertDialog.adaptive(
          title: Text(l10n.commonDiscardChangesTitle),
          content: Text(message ?? l10n.commonDiscardChangesMessage),
          actions: isCupertino
              ? [
                  CupertinoDialogAction(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(l10n.commonKeepEditing),
                  ),
                  CupertinoDialogAction(
                    isDestructiveAction: true,
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(l10n.commonDiscard),
                  ),
                ]
              : [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(l10n.commonKeepEditing),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(l10n.commonDiscard),
                  ),
                ],
        );
      },
    );
    return discard == true;
  }

  Future<void> _confirmDiscard(BuildContext context) async {
    final discard = await askDiscard(context, message: discardMessage);
    if (discard && context.mounted) Navigator.pop(context);
  }

  static List<Widget> _spaced(List<Widget> items) => [
    for (var i = 0; i < items.length; i++) ...[
      if (i > 0) const SizedBox(width: 8),
      items[i],
    ],
  ];

  Widget _pillRow() => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 12),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: math.max(0.0, box.maxWidth - 32),
          minHeight: 48,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (leading.isNotEmpty)
              Row(mainAxisSize: MainAxisSize.min, children: _spaced(leading))
            else
              const SizedBox.shrink(),
            if (leading.isNotEmpty && trailing.isNotEmpty)
              const SizedBox(width: 8),
            if (trailing.isNotEmpty)
              Row(mainAxisSize: MainAxisSize.min, children: _spaced(trailing)),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = EditorColors.of(context);
    final iconBrightness = Theme.brightnessOf(context) == Brightness.dark
        ? Brightness.light
        : Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: iconBrightness,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: iconBrightness,
        systemNavigationBarContrastEnforced: false,
      ),
      child: PopScope(
        canPop: onClose == null && !dirty && !busy,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop || busy) return;
          if (onClose != null) {
            onClose!();
          } else {
            _confirmDiscard(context);
          }
        },
        child: Stack(
          children: [
            Positioned.fill(
              child: ExcludeFocus(
                excluding: busy,
                child: Scaffold(
                  backgroundColor: colors.stage,
                  body: EditorStageInsets(
                    bottom: overlapStage ? pillRowHeight : 0,
                    child: overlapStage
                        ? Stack(
                            children: [
                              Positioned.fill(
                                child: SafeArea(bottom: false, child: stage),
                              ),
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                child: _pillRow(),
                              ),
                            ],
                          )
                        : Column(
                            children: [
                              Expanded(
                                child: SafeArea(bottom: false, child: stage),
                              ),
                              _pillRow(),
                            ],
                          ),
                  ),
                  // Only the sheet is the Scaffold's real bottom bar, so a
                  // notice rests right on top of it (not above the pills) and,
                  // when swiped away, slides down BEHIND it.
                  bottomNavigationBar: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Material(
                        color: scheme.surface,
                        elevation: 3,
                        shadowColor: Colors.black.withValues(alpha: 0.18),
                        surfaceTintColor: Colors.transparent,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(
                            top: Radius.circular(AppTheme.radiusXl),
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: SafeArea(
                          top: false,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ...sheet,
                              Divider(height: 1, color: scheme.outlineVariant),
                              EditorBottomBar(
                                title: title,
                                onClose: showClose
                                    ? (onClose ??
                                          () => Navigator.maybePop(context))
                                    : null,
                                closeEnabled: !busy,
                                onConfirm: busy ? null : onConfirm,
                                confirmLabel: confirmLabel,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (busy) _BusyOverlay(label: busyLabel),
          ],
        ),
      ),
    );
  }
}

class _BusyOverlay extends StatelessWidget {
  const _BusyOverlay({this.label});
  final String? label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Positioned.fill(
      child: BlockSemantics(
        child: AbsorbPointer(
          child: ColoredBox(
            color: Colors.black54,
            child: Center(
              child: Material(
                color: scheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 22,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 32,
                        height: 32,
                        child: CircularProgressIndicator(strokeWidth: 3),
                      ),
                      const SizedBox(height: 16),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          label ?? AppLocalizations.of(context).commonWorking,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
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

/// Rounded capsule that holds one or more [EditorGroupButton]s.
class EditorPillGroup extends StatelessWidget {
  const EditorPillGroup({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: EditorColors.of(context).pill,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant
              .withValues(alpha: 0.6),
        ),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

/// Icon button inside an [EditorPillGroup] (undo, redo, rotate ...).
class EditorGroupButton extends StatelessWidget {
  const EditorGroupButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = EditorColors.of(context);
    return IconButton(
      tooltip: tooltip,
      color: colors.onPill,
      disabledColor: colors.onPillDisabled,
      icon: Icon(icon),
      onPressed: onPressed,
    );
  }
}

/// Round on / off button (for example Move and zoom).
class EditorTogglePill extends StatelessWidget {
  const EditorTogglePill({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.active = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = EditorColors.of(context);
    return Semantics(
      button: true,
      toggled: active,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: active ? scheme.primary : colors.pill,
          shape: CircleBorder(
            side: BorderSide(
              color: active
                  ? Colors.transparent
                  : scheme.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Icon(
                icon,
                size: 22,
                color: active ? scheme.onPrimary : colors.onPill,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Capsule with an icon and a short label (Reset, Straighten, Remove ...).
class EditorActionPill extends StatelessWidget {
  const EditorActionPill({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = EditorColors.of(context);
    final color = onTap == null ? colors.onPillDisabled : colors.onPill;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label,
      child: Material(
        color: colors.pill,
        shape: StadiumBorder(
          side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap!();
                },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 20, color: color),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: TextStyle(color: color, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Hold to see the page without the edit. Identical on every edit screen.
class EditorCompareButton extends StatelessWidget {
  const EditorCompareButton({
    super.key,
    required this.active,
    required this.onChanged,
  });

  final bool active;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final colors = EditorColors.of(context);
    return Semantics(
      button: true,
      toggled: active,
      excludeSemantics: true,
      label: l10n.commonCompareOriginal,
      onTap: () => onChanged(!active),
      child: FocusableActionDetector(
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              onChanged(!active);
              return null;
            },
          ),
        },
        child: Listener(
          onPointerDown: (_) => onChanged(true),
          onPointerUp: (_) => onChanged(false),
          onPointerCancel: (_) => onChanged(false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: active ? scheme.primaryContainer : colors.pill,
              borderRadius: BorderRadius.circular(AppTheme.radiusXl),
              border: Border.all(
                color: active
                    ? Colors.transparent
                    : scheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  active ? Icons.visibility_off_outlined : Icons.compare,
                  size: 20,
                  color: active ? scheme.onPrimaryContainer : colors.onPill,
                ),
                const SizedBox(width: 8),
                Text(
                  l10n.commonCompare,
                  maxLines: 1,
                  style: TextStyle(
                    color: active ? scheme.onPrimaryContainer : colors.onPill,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// ‹ 1/5 › page switcher.
class EditorPager extends StatelessWidget {
  const EditorPager({
    super.key,
    required this.index,
    required this.count,
    required this.onChanged,
  });

  final int index;
  final int count;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = EditorColors.of(context);
    return EditorPillGroup(
      children: [
        EditorGroupButton(
          tooltip: l10n.commonPreviousPage,
          icon: Icons.chevron_left_rounded,
          onPressed: index > 0 ? () => onChanged(index - 1) : null,
        ),
        Text(
          '${index + 1}/$count',
          style: TextStyle(
            color: colors.onPill,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        EditorGroupButton(
          tooltip: l10n.commonNextPage,
          icon: Icons.chevron_right_rounded,
          onPressed: index < count - 1 ? () => onChanged(index + 1) : null,
        ),
      ],
    );
  }
}

/// Small dark label drawn over the page ("Original", hints, warnings).
class EditorTag extends StatelessWidget {
  const EditorTag({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Tells the stage how much of its bottom edge the floating pill row covers,
/// so hints can rest just above the pills instead of behind them.
class EditorStageInsets extends InheritedWidget {
  const EditorStageInsets({
    super.key,
    required this.bottom,
    required super.child,
  });

  final double bottom;

  static double bottomOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<EditorStageInsets>()?.bottom ??
      0;

  @override
  bool updateShouldNotify(EditorStageInsets old) => bottom != old.bottom;
}

/// A hint pinned to the bottom of the stage, above the pill row. It ignores
/// touches. Use it as a direct child of the stage's [Stack].
///
/// With [autoHide] (the default) the tag fades out by itself after
/// [visibleFor]; a new [text] shows it again for the same time. Give it a
/// [ValueKey] when the hint should restart for a different situation.
class EditorStageHint extends StatelessWidget {
  const EditorStageHint({
    super.key,
    required this.text,
    this.alignment = Alignment.bottomCenter,
    this.autoHide = true,
    this.visibleFor = const Duration(seconds: 3),
    this.bottomOffset = 0,
  });

  final String text;
  final AlignmentGeometry alignment;

  /// Extra space above the pill row, to stack this hint over another tag.
  final double bottomOffset;
  final bool autoHide;
  final Duration visibleFor;

  @override
  Widget build(BuildContext context) {
    final inset = EditorStageInsets.bottomOf(context);
    return Positioned.fill(
      child: IgnorePointer(
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, inset + 8 + bottomOffset),
          child: Align(
            alignment: alignment,
            child: autoHide
                ? EditorAutoHideTag(text: text, visibleFor: visibleFor)
                : EditorTag(text: text),
          ),
        ),
      ),
    );
  }
}

/// An [EditorTag] that fades out by itself after [visibleFor]. A new [text]
/// shows it again for the same time.
class EditorAutoHideTag extends StatefulWidget {
  const EditorAutoHideTag({
    super.key,
    required this.text,
    this.visibleFor = const Duration(seconds: 3),
  });

  final String text;
  final Duration visibleFor;

  @override
  State<EditorAutoHideTag> createState() => _EditorAutoHideTagState();
}

class _EditorAutoHideTagState extends State<EditorAutoHideTag> {
  Timer? _timer;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant EditorAutoHideTag old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text) {
      setState(() => _visible = true);
      _startTimer();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer(widget.visibleFor, () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: const Duration(milliseconds: 250),
      child: EditorTag(text: widget.text),
    );
  }
}

/// Row of [EditorToolAction]s. Every action shares the width equally while each
/// still gets room for its label ([_minSlot]); with more tools than that fits
/// (five on a phone) the row scrolls sideways instead, every tool at a readable
/// width, and the next tool peeks in from the edge to show there is more.
class EditorToolRow extends StatelessWidget {
  const EditorToolRow({super.key, required this.children});
  final List<Widget> children;

  /// Narrowest slot that still shows a label like "No Handwriting" at full size.
  static const double _minSlot = 80;

  /// Width of one tool when the row scrolls.
  static const double _scrollSlot = 92;

  @override
  Widget build(BuildContext context) {
    final tools = children.whereType<EditorToolAction>().toList();
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    final minSlot = _minSlot * scale;
    final scrollSlot = _scrollSlot * scale;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      child: LayoutBuilder(
        builder: (context, box) {
          final slots = children.isEmpty ? 1 : children.length;
          if (box.maxWidth.isInfinite || box.maxWidth / slots >= minSlot) {
            return Row(children: children);
          }
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // Each tool is an Expanded slot: a tight-width Row gives it the width.
                for (final t in tools)
                  SizedBox(
                    width: scrollSlot,
                    child: Row(children: [t]),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Icon over a label, with a highlighted state for toggles.
class EditorToolAction extends StatelessWidget {
  const EditorToolAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.dot = false,
    this.onDisabledTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool selected;

  /// Tapping a faded tool still answers: use it to say why it is unavailable
  /// (a hint snack bar). Ignored while [onTap] is set.
  final VoidCallback? onDisabledTap;

  /// Small dot on the icon: this tool has already been used on the page.
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final on = onTap != null;
    final iconColor = !on
        ? scheme.onSurface.withValues(alpha: 0.38)
        : (selected ? scheme.onSecondaryContainer : scheme.onSurface);
    final labelColor = !on
        ? scheme.onSurface.withValues(alpha: 0.38)
        : (selected ? scheme.onSurface : scheme.onSurfaceVariant);
    final effectiveLabel = dot
        ? AppLocalizations.of(context).commonActiveLabel(label)
        : label;
    final action = onTap ?? onDisabledTap;
    final instant = MediaQuery.disableAnimationsOf(context);
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected || dot,
        enabled: on,
        label: effectiveLabel,
        excludeSemantics: true,
        onTap: action,
        child: InkWell(
          onTap: action,
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: instant
                      ? Duration.zero
                      : const Duration(milliseconds: 150),
                  width: 56,
                  height: 32,
                  decoration: BoxDecoration(
                    color: selected
                        ? scheme.secondaryContainer
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      Icon(icon, color: iconColor),
                      if (dot)
                        Positioned(
                          right: 10,
                          top: 3,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: scheme.surface,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: labelColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "Brush size ............ ● 28 px" line that sits above a slider.
class EditorSliderHeader extends StatelessWidget {
  const EditorSliderHeader({
    super.key,
    required this.label,
    required this.value,
    this.leading,
  });

  final String label;
  final String value;

  /// Optional preview next to the value (for example the brush dot).
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 20, 0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: text.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          if (leading != null) ...[leading!, const SizedBox(width: 10)],
          Text(
            value,
            textAlign: TextAlign.end,
            style: text.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// ✕  Title  ✓ — kept at the bottom, within thumb reach.
class EditorBottomBar extends StatelessWidget {
  const EditorBottomBar({
    super.key,
    required this.title,
    required this.onClose,
    this.closeEnabled = true,
    required this.onConfirm,
    this.confirmLabel,
  });

  final String title;

  /// Null hides the ✕ (the title stays centred).
  final VoidCallback? onClose;

  /// False keeps the ✕ visible but disabled (for example while saving).
  final bool closeEnabled;

  /// Null disables the tick.
  final VoidCallback? onConfirm;
  final String? confirmLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          if (onClose != null)
            IconButton(
              tooltip: l10n.commonClose,
              icon: const Icon(Icons.close_rounded),
              onPressed: closeEnabled ? onClose : null,
            )
          else
            const SizedBox(width: 48),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            tooltip: confirmLabel ?? l10n.commonApply,
            icon: Icon(
              Icons.check_rounded,
              color: onConfirm == null ? null : scheme.primary,
            ),
            onPressed: onConfirm,
          ),
        ],
      ),
    );
  }
}

/// Back on screens without an [EditorScaffold]: asks before discarding [dirty] work
/// and ignores back while [busy].
class DiscardGuard extends StatelessWidget {
  const DiscardGuard({
    super.key,
    required this.dirty,
    required this.child,
    this.busy = false,
    this.message,
  });

  final bool dirty;
  final bool busy;
  final String? message;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !dirty && !busy,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || busy) return;
        final discard = await EditorScaffold.askDiscard(
          context,
          message:
              message ??
              AppLocalizations.of(context).commonDiscardUnsavedMessage,
        );
        if (discard && context.mounted) Navigator.pop(context);
      },
      child: child,
    );
  }
}
