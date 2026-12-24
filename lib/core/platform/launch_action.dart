import 'dart:async';

import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';

/// What a home screen widget or launcher shortcut asked the app to do.
///
/// Taps arrive as `snappaper://widget/<name>?homeWidget=1[&id=<document id>]`.
/// The names match the Android actions (WidgetActions.kt) and the iOS links.
enum LaunchActionKind {
  scan,
  importFile,
  gallery,
  idCard,
  search,
  favorites,
  openDocument,
  library,
}

class LaunchAction {
  const LaunchAction(this.kind, {this.documentId});

  final LaunchActionKind kind;

  /// Only set for [LaunchActionKind.openDocument].
  final String? documentId;

  static const Map<String, LaunchActionKind> _byName = {
    'scan': LaunchActionKind.scan,
    'import_file': LaunchActionKind.importFile,
    'gallery': LaunchActionKind.gallery,
    'id_card': LaunchActionKind.idCard,
    'search': LaunchActionKind.search,
    'favorites': LaunchActionKind.favorites,
    'open_document': LaunchActionKind.openDocument,
    'library': LaunchActionKind.library,
  };

  /// Reads a widget URI. Anything that is not ours, or is malformed, is
  /// ignored (null) rather than guessed at.
  static LaunchAction? fromUri(Uri? uri) {
    if (uri == null || uri.scheme != 'snappaper' || uri.host != 'widget') {
      return null;
    }
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (segments.isEmpty) return null;
    final kind = _byName[segments.last];
    if (kind == null) return null;
    if (kind == LaunchActionKind.openDocument) {
      final id = uri.queryParameters['id'];
      if (id == null || id.isEmpty) return null;
      return LaunchAction(kind, documentId: id);
    }
    return LaunchAction(kind);
  }

  @override
  String toString() =>
      'LaunchAction($kind${documentId == null ? '' : ', $documentId'})';
}

/// Receives widget / shortcut taps through the home_widget plugin:
/// the tap that started the app (`initiallyLaunchedFromHomeWidget`) and later
/// taps while it runs (`widgetClicked`). Call [attach] once at start-up.
/// Without the plugin side (tests, desktop) everything is a quiet no-op.
class LaunchActionService {
  final StreamController<LaunchAction> _controller =
      StreamController<LaunchAction>.broadcast();
  StreamSubscription<Uri?>? _clicks;

  Stream<LaunchAction> get actions => _controller.stream;
  bool _initialConsumed = false;

  /// Start listening and return the action that launched the app, if any.
  /// Listening starts first so a tap arriving meanwhile is not missed.
  /// The initial URI is returned at most once per service lifetime so
  /// remounting Home (e.g., after data reset) does not replay a stale action.
  Future<LaunchAction?> attach() async {
    try {
      _clicks ??= HomeWidget.widgetClicked.listen((uri) {
        final action = LaunchAction.fromUri(uri);
        if (action != null && !_controller.isClosed) _controller.add(action);
      }, onError: (Object _) {});
      if (_initialConsumed) return null;
      _initialConsumed = true;
      return LaunchAction.fromUri(
        await HomeWidget.initiallyLaunchedFromHomeWidget(),
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  void dispose() {
    _clicks?.cancel();
    _clicks = null;
    _controller.close();
  }
}
