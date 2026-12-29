import 'dart:async';

import 'package:flutter/services.dart';

/// Abstraction over the single native AnalysisController so widgets and tests
/// can run without a real Android MediaProjection session.
abstract class AnalysisBridge {
  Stream<String> get states;
  Stream<Map<String, dynamic>> get permissionEvents;

  Future<String> getState();
  Future<void> updateSettings(String json);
  Future<void> startAnalysis();
  Future<void> stopAnalysis();
  Future<void> setTurnOverride(String? turn);
  Future<bool> openAccessibilitySettings();
  Future<void> setLanguage(String code);
  Future<bool> openUrl(String url);
  Future<String> checkForUpdate();
  Future<String> offlineLegalMoves(String cells, String turn);
  Future<String> offlineBestMove(
    String cells,
    String turn, {
    int depth = 12,
    int timeMs = 1200,
  });
  Future<void> offlineCancel();
}

class NativeAnalysisBridge implements AnalysisBridge {
  static const MethodChannel _control = MethodChannel('checkers_ai/control');
  static const EventChannel _eventChannel = EventChannel('checkers_ai/events');

  final StreamController<Map<String, dynamic>> _permissionController =
      StreamController<Map<String, dynamic>>.broadcast();

  NativeAnalysisBridge() {
    _control.setMethodCallHandler((call) async {
      if (call.method == 'permissionResult') {
        final args = call.arguments;
        if (args is Map) {
          _permissionController.add(Map<String, dynamic>.from(args));
        }
      }
      return null;
    });
  }

  @override
  Stream<String> get states =>
      _eventChannel.receiveBroadcastStream().map((event) => event.toString());

  @override
  Stream<Map<String, dynamic>> get permissionEvents =>
      _permissionController.stream;

  @override
  Future<String> getState() async {
    final raw = await _control.invokeMethod<String>('getState');
    return raw ?? '{}';
  }

  @override
  Future<void> updateSettings(String json) async {
    await _control.invokeMethod<bool>('updateSettings', json);
  }

  @override
  Future<void> startAnalysis() async {
    await _control.invokeMethod<bool>('startAnalysis');
  }

  @override
  Future<void> stopAnalysis() async {
    await _control.invokeMethod<bool>('stopAnalysis');
  }

  @override
  Future<void> setTurnOverride(String? turn) async {
    await _control.invokeMethod<bool>('setTurnOverride', turn);
  }

  @override
  Future<bool> openAccessibilitySettings() async {
    final result = await _control
        .invokeMethod<bool>('openAccessibilitySettings');
    return result ?? false;
  }

  @override
  Future<void> setLanguage(String code) async {
    await _control.invokeMethod<bool>('setLanguage', code);
  }

  @override
  Future<bool> openUrl(String url) async {
    final result = await _control.invokeMethod<bool>('openUrl', url);
    return result ?? false;
  }

  @override
  Future<String> checkForUpdate() async {
    final result = await _control.invokeMethod<String>('checkForUpdate');
    return result ?? '{"ok":false,"error":"empty response"}';
  }

  @override
  Future<String> offlineLegalMoves(String cells, String turn) async {
    final result = await _control.invokeMethod<String>('offlineLegalMoves', {
      'cells': cells,
      'turn': turn,
    });
    return result ?? '{"ok":false,"error":"empty response"}';
  }

  @override
  Future<String> offlineBestMove(
    String cells,
    String turn, {
    int depth = 12,
    int timeMs = 1200,
  }) async {
    final result = await _control.invokeMethod<String>('offlineBestMove', {
      'cells': cells,
      'turn': turn,
      'depth': depth,
      'timeMs': timeMs,
    });
    return result ?? '{"ok":false,"error":"empty response"}';
  }

  @override
  Future<void> offlineCancel() async {
    await _control.invokeMethod<bool>('offlineCancel');
  }
}
