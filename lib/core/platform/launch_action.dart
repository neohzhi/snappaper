import 'dart:async';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// What a home screen widget or launcher shortcut asked the app to do.
///
/// Names match the Android side (WidgetActions.dartName): the lower-case suffix
/// of the intent action, e.g. `IMPORT_FILE` -> `import_file`.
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

  /// Reads the map the platform sends. Anything unknown or malformed is
  /// ignored (null) rather than guessed at.
  static LaunchAction? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final name = raw['action'];
    if (name is! String) return null;
    final kind = _byName[name];
    if (kind == null) return null;
    if (kind == LaunchActionKind.openDocument) {
      final id = raw['docId'];
      if (id is! String || id.isEmpty) return null;
      return LaunchAction(kind, documentId: id);
    }
    return LaunchAction(kind);
  }

  @override
  String toString() => 'LaunchAction($kind${documentId == null ? '' : ', $documentId'})';
}

/// Receives widget / shortcut taps from the platform.
///
/// Delivery is "at least once, never twice":
///  - a tap that started the app is held by the platform until [attach];
///  - a tap while the app runs is pushed on [actions]; the platform keeps it until Dart confirms,
///    and Dart also pulls whatever is still waiting every time the app comes back to the
///    foreground, so a push that was missed is not lost;
///  - every tap carries a sequence number, so the push and the pull can never run it twice.
/// On platforms without the channel (tests, desktop) everything is a quiet no-op.
class LaunchActionService with WidgetsBindingObserver {
  LaunchActionService({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(channelName);

  static const String channelName = 'snappaper/widgets';

  final MethodChannel _channel;
  final StreamController<LaunchAction> _controller =
      StreamController<LaunchAction>.broadcast();
  int _lastSeq = 0;
  bool _observing = false;

  Stream<LaunchAction> get actions => _controller.stream;

  /// Start listening and return the action that launched the app, if any.
  /// Subscribe to [actions] first so nothing arriving meanwhile is missed.
  Future<LaunchAction?> attach() async {
    _channel.setMethodCallHandler(_onCall);
    if (!_observing) {
      _observing = true;
      WidgetsBinding.instance.addObserver(this);
    }
    return _fetch('attach');
  }

  /// Asks the platform for a tap that has not been confirmed yet.
  Future<LaunchAction?> _fetch(String method) async {
    try {
      final raw = await _channel.invokeMethod<Object?>(method);
      return _accept(raw);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Parses [raw] and drops it if this sequence number was already handled.
  LaunchAction? _accept(Object? raw) {
    final action = LaunchAction.tryParse(raw);
    if (action == null) return null;
    if (raw is Map) {
      final seq = raw['seq'];
      if (seq is int) {
        if (seq <= _lastSeq) return null;
        _lastSeq = seq;
      }
    }
    debugPrint('[widgets] launch action: $action');
    return action;
  }

  Future<Object?> _onCall(MethodCall call) async {
    if (call.method == 'launchAction') {
      final action = _accept(call.arguments);
      if (action != null && !_controller.isClosed) _controller.add(action);
    }
    return null; // success: tells the platform the tap was delivered
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    unawaited(
      _fetch('take').then((action) {
        if (action != null && !_controller.isClosed) _controller.add(action);
      }),
    );
  }

  void dispose() {
    if (_observing) {
      WidgetsBinding.instance.removeObserver(this);
      _observing = false;
    }
    _channel.setMethodCallHandler(null);
    _controller.close();
  }
}
