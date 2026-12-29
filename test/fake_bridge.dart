import 'dart:async';
import 'dart:convert';

import 'package:checkers_ai/checkers_position.dart';
import 'package:checkers_ai/services/analysis_bridge.dart';

/// In-memory AnalysisBridge for widget tests. It never touches a
/// MethodChannel, so the whole Flutter UI can be exercised in a plain
/// `flutter test` process.
class FakeAnalysisBridge implements AnalysisBridge {
  FakeAnalysisBridge({String? initialState})
    : _initialState = initialState ?? nativeStateJson();

  String _initialState;

  final StreamController<String> _stateController =
      StreamController<String>.broadcast();
  final StreamController<Map<String, dynamic>> _permissionController =
      StreamController<Map<String, dynamic>>.broadcast();

  final List<String> calls = <String>[];
  final List<String> settingsCalls = <String>[];
  final List<String?> turnOverrides = <String?>[];
  final List<String> languages = <String>[];
  final List<String> urls = <String>[];
  final List<Map<String, dynamic>> offlineBestCalls = <Map<String, dynamic>>[];
  final List<String> offlineLegalCalls = <String>[];
  String Function(String cells, String turn)? offlineLegalHandler;
  String Function(String cells, String turn, int depth, int timeMs)?
  offlineBestHandler;
  int offlineCancelCalls = 0;
  bool openUrlResult = true;
  String checkUpdateResult = jsonEncode({
    'ok': false,
    'error': 'not configured',
  });
  final List<String> updateCheckCalls = <String>[];

  @override
  Stream<String> get states => _stateController.stream;

  @override
  Stream<Map<String, dynamic>> get permissionEvents =>
      _permissionController.stream;

  void setInitialState(String raw) => _initialState = raw;

  void emitState(String raw) => _stateController.add(raw);

  void emitPermission(Map<String, dynamic> event) =>
      _permissionController.add(event);

  Map<String, dynamic>? get lastSettingsPatch => settingsCalls.isEmpty
      ? null
      : jsonDecode(settingsCalls.last) as Map<String, dynamic>;

  @override
  Future<String> getState() async => _initialState;

  @override
  Future<void> updateSettings(String json) async {
    calls.add('updateSettings');
    settingsCalls.add(json);
  }

  @override
  Future<void> startAnalysis() async {
    calls.add('startAnalysis');
  }

  @override
  Future<void> stopAnalysis() async {
    calls.add('stopAnalysis');
  }

  @override
  Future<void> setTurnOverride(String? turn) async {
    calls.add('setTurnOverride');
    turnOverrides.add(turn);
  }

  @override
  Future<bool> openAccessibilitySettings() async {
    calls.add('openAccessibilitySettings');
    return true;
  }

  @override
  Future<void> setLanguage(String code) async {
    calls.add('setLanguage');
    languages.add(code);
  }

  @override
  Future<bool> openUrl(String url) async {
    calls.add('openUrl');
    urls.add(url);
    return openUrlResult;
  }

  @override
  Future<String> checkForUpdate() async {
    calls.add('checkForUpdate');
    updateCheckCalls.add('checkForUpdate');
    return checkUpdateResult;
  }

  @override
  Future<String> offlineLegalMoves(String cells, String turn) async {
    calls.add('offlineLegalMoves');
    offlineLegalCalls.add('$cells|$turn');
    final handler = offlineLegalHandler;
    if (handler != null) return handler(cells, turn);
    return jsonEncode({'ok': true, 'moves': <Object>[]});
  }

  @override
  Future<String> offlineBestMove(
    String cells,
    String turn, {
    int depth = 12,
    int timeMs = 1200,
  }) async {
    calls.add('offlineBestMove');
    offlineBestCalls.add({
      'cells': cells,
      'turn': turn,
      'depth': depth,
      'timeMs': timeMs,
    });
    final handler = offlineBestHandler;
    if (handler != null) return handler(cells, turn, depth, timeMs);
    return jsonEncode({'ok': false, 'error': 'not configured'});
  }

  @override
  Future<void> offlineCancel() async {
    offlineCancelCalls++;
  }

  Future<void> dispose() async {
    await _stateController.close();
    await _permissionController.close();
  }
}

/// Builds a native AnalysisController-shaped JSON state for tests.
String nativeStateJson({
  bool active = false,
  String captureStatus = 'Захват остановлен',
  bool accessibilityReady = false,
  bool boardFound = false,
  double detectionScore = 0.0,
  String recognitionStatus = 'off',
  String statusText = 'Анализ остановлен',
  String? error,
  String turn = 'unknown',
  bool needsManualTurn = false,
  bool hintHidden = false,
  String userSide = 'auto',
  String resolvedUserSide = 'white',
  bool flipped = false,
  double confidence = 0.0,
  String engineStatus = 'idle',
  String? engineError,
  Map<String, dynamic>? recommendation,
  List<Map<String, dynamic>> legalMoves = const [],
  int depth = 0,
  int? score,
  int nodes = 0,
  int searchElapsedMs = 0,
  Map<String, int> timings = const {},
  Map<String, dynamic>? settings,
  List<String>? logicalCells,
  String? logicalFen,
  int captureWidth = 1080,
  int captureHeight = 2400,
  List<Map<String, dynamic>> history = const [],
  String? positionKey,
}) {
  final hasLogical = logicalCells != null && logicalCells.length == 64;
  final physical = hasLogical
      ? CheckersPosition.logicalToPhysical(logicalCells, flipped)
      : List<String>.filled(64, '?');
  final cellConfidence = List<double>.generate(64, (i) {
    if (!hasLogical) return 0.0;
    return CheckersPosition.isPlayableIndex(i) ? 0.92 : 0.0;
  });
  final mergedSettings = <String, dynamic>{
    'side': 'auto',
    'fps': 3,
    'depth': 12,
    'timeMs': 2500,
    'autoPlay': false,
    'showPanel': true,
    'showArrow': true,
    'arrowColor': 0xFFFFB300.toSigned(32),
    'arrowThickness': 6.0,
    'arrowAlpha': 0.88,
    'language': 'ru',
    ...?settings,
  };
  final mergedTimings = <String, int>{
    'captureMs': 0,
    'visionMs': 0,
    'engineMs': 0,
    'overlayMs': 0,
    ...timings,
  };
  return jsonEncode(<String, dynamic>{
    'active': active,
    'accessibilityReady': accessibilityReady,
    'captureStatus': captureStatus,
    'boardFound': boardFound,
    'board': boardFound ? {'left': 90.0, 'top': 420.0, 'size': 900.0} : null,
    'detectionScore': detectionScore,
    'recognitionStatus': recognitionStatus,
    'statusText': statusText,
    'error': error,
    'turn': turn,
    'needsManualTurn': needsManualTurn,
    'hintHidden': hintHidden,
    'userSide': userSide,
    'resolvedUserSide': resolvedUserSide,
    'flipped': flipped,
    'confidence': confidence,
    'engineStatus': engineStatus,
    'engineError': engineError,
    'recommendation': recommendation,
    'legalMoves': legalMoves,
    'depth': depth,
    'score': score,
    'nodes': nodes,
    'searchElapsedMs': searchElapsedMs,
    'timings': mergedTimings,
    'settings': mergedSettings,
    'physicalCells': physical,
    'cellConfidence': cellConfidence,
    'logicalFen': logicalFen,
    'logicalCells': hasLogical ? logicalCells : null,
    'captureWidth': captureWidth,
    'captureHeight': captureHeight,
    'history': history,
    'positionKey': positionKey,
  });
}

Map<String, dynamic> recommendationJson({
  String notation = 'c3-d4',
  String display = 'c3-d4',
  int from = 21,
  int to = 17,
  List<int> path = const [21, 17],
  List<String> pathNames = const ['c3', 'd4'],
  List<int> captures = const [],
  bool promoted = false,
  int score = 25,
  double scorePawns = 0.25,
  int depth = 10,
  int nodes = 45000,
  int elapsedMs = 830,
  bool completed = true,
  String signature = 'sig-1',
  String sideToMove = 'white',
  bool mate = false,
}) {
  return {
    'notation': notation,
    'display': display,
    'from': from,
    'to': to,
    'path': path,
    'pathNames': pathNames,
    'captures': captures,
    'promoted': promoted,
    'score': score,
    'scorePawns': scorePawns,
    'depth': depth,
    'nodes': nodes,
    'elapsedMs': elapsedMs,
    'completed': completed,
    'signature': signature,
    'sideToMove': sideToMove,
    'mate': mate,
  };
}
