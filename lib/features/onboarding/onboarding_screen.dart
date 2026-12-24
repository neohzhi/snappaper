import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:snappaper/core/config/app_constants.dart';
import 'package:snappaper/core/utils/format.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/features/consent/consent_provider.dart';
import 'package:snappaper/features/onboarding/sample_preview.dart';

/// The short intro: what the app does, how a scan goes, and what happens to
/// your data.
///
/// First run ([replay] false): shown after the Terms and Privacy Policy were
/// accepted, inside the consent gate. Finishing or skipping it saves that the
/// intro is done, and the gate then replaces this screen with the app, so Back
/// cannot return to it. System Back goes to the previous slide; on the first
/// slide it does what the platform does for the app's root screen (Android
/// leaves the app, iOS has no system Back).
///
/// Replay (from Settings, About): the same slides on top of Settings. It reads
/// but never writes the consent record, and Done, Skip and Back return to
/// Settings.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.replay = false});

  final bool replay;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _slideCount = 3;
  static const Duration _pageDuration = Duration(milliseconds: 280);

  final PageController _pages = PageController();
  int _index = 0;
  bool _busy = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  bool get _last => _index == _slideCount - 1;

  void _goTo(int page) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(
        page,
        duration: _pageDuration,
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _next() => _last ? _finish() : _goTo(_index + 1);

  void _back() {
    if (_index > 0) _goTo(_index - 1);
  }

  Future<void> _finish() async {
    if (widget.replay) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _busy = true);
    final saved = await ref.read(consentProvider.notifier).completeOnboarding();
    if (saved || !mounted) return; // the gate swaps this screen for the app
    AppSnack.show(context, 'Could not save your choice. Please try again.');
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final consent = ref.watch(consentProvider);

    return PopScope(
      // On the first slide Back is the platform's own (leave the app, or pop
      // the replay). Elsewhere it steps back one slide.
      canPop: _index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: PageView(
                  controller: _pages,
                  onPageChanged: (i) => setState(() => _index = i),
                  children: [
                    const _Slide(
                      title: 'Scan a page in seconds',
                      body:
                          '$kAppName finds the edges of a page in the camera '
                          'view and straightens it for you.',
                      preview: _ScanPreview(),
                    ),
                    const _Slide(
                      title: 'Clean it up, then share',
                      body:
                          'Adjust the page, read its text, sign it, and '
                          'export it as a PDF when you are ready.',
                      preview: _LibraryPreview(),
                    ),
                    _Slide(
                      title: 'Your scans stay with you',
                      body: null,
                      preview: const ExcludeSemantics(
                        child: Icon(Icons.lock_outline_rounded, size: 56),
                      ),
                      points: const [
                        'Your scans are stored on this device. The app has no '
                            'server to upload them to.',
                        'The camera is used when you scan, and your photo '
                            'library only when you pick or save a photo.',
                        'A file leaves the app only when you share, export or '
                            'save it.',
                      ],
                      footer: widget.replay
                          ? _ConsentLine(state: consent)
                          : null,
                    ),
                  ],
                ),
              ),
              _Controls(
                index: _index,
                count: _slideCount,
                busy: _busy,
                last: _last,
                replay: widget.replay,
                onNext: _next,
                onBack: _back,
                onSkip: _finish,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide({
    required this.title,
    required this.preview,
    this.body,
    this.points = const [],
    this.footer,
  });

  final String title;
  final String? body;
  final Widget preview;
  final List<String> points;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        child: ConstrainedBox(
          // At least as tall as the page, so short content sits in the middle
          // and long content (big text, small screens) scrolls instead of
          // overflowing.
          constraints: BoxConstraints(
            minHeight: math.max(0.0, box.maxHeight - 40),
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: IconTheme(
                      data: IconThemeData(color: scheme.primary),
                      child: preview,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: text.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (body != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      body!,
                      textAlign: TextAlign.center,
                      style: text.bodyLarge?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ],
                  for (final p in points)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ExcludeSemantics(
                            child: Icon(
                              Icons.check_circle_outline_rounded,
                              size: 22,
                              color: scheme.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              p,
                              style: text.bodyMedium?.copyWith(height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (footer != null) ...[const SizedBox(height: 20), footer!],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Replay only: where the person's consent stands right now.
class _ConsentLine extends StatelessWidget {
  const _ConsentLine({required this.state});

  final ConsentState state;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final at = state.acceptedAt;
    final accepted = state.acceptedVersion >= kTermsVersion;
    final message = accepted
        ? 'You accepted the Terms of Service and Privacy Policy'
              '${at == null ? '' : ' (${formatDocDate(at.toLocal())})'}.'
        : 'You have not accepted the current Terms of Service and Privacy '
              'Policy.';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: scheme.onSecondaryContainer),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.index,
    required this.count,
    required this.busy,
    required this.last,
    required this.replay,
    required this.onNext,
    required this.onBack,
    required this.onSkip,
  });

  final int index;
  final int count;
  final bool busy;
  final bool last;
  final bool replay;
  final VoidCallback onNext;
  final VoidCallback onBack;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final instant = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            label: 'Page ${index + 1} of $count',
            excludeSemantics: true,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < count; i++)
                  AnimatedContainer(
                    duration: instant
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == index ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == index
                          ? scheme.primary
                          : scheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              runSpacing: 8,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  child: last
                      ? TextButton(onPressed: onBack, child: const Text('Back'))
                      : TextButton(
                          onPressed: busy ? null : onSkip,
                          child: const Text('Skip'),
                        ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  child: FilledButton(
                    onPressed: busy ? null : onNext,
                    child: busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            last ? (replay ? 'Done' : 'Get started') : 'Next',
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---- sample screens (static, invented, built from theme colours) ----

class _ScanPreview extends StatelessWidget {
  const _ScanPreview();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SamplePreview(
      label: 'Sample: a page outlined by the scanner',
      child: Stack(
        children: [
          const SamplePaper(height: 200),
          Positioned.fill(
            child: CustomPaint(
              painter: SampleOutlinePainter(
                color: scheme.primary,
                fill: scheme.primary.withValues(alpha: 0.10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LibraryPreview extends StatelessWidget {
  const _LibraryPreview();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return SamplePreview(
      label: 'Sample: a document in the library with PDF and share actions',
      child: Row(
        children: [
          const SizedBox(width: 64, child: SamplePaper(rows: 3)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sample document',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Icon(
                      Icons.picture_as_pdf_outlined,
                      size: 20,
                      color: scheme.primary,
                    ),
                    Icon(
                      Icons.ios_share_rounded,
                      size: 20,
                      color: scheme.primary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
