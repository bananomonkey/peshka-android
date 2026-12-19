import 'dart:convert';

import 'checkers_position.dart';

String _s(Object? value, [String fallback = '']) =>
    value?.toString() ?? fallback;

String? _sn(Object? value) => value?.toString();

bool _b(Object? value, [bool fallback = false]) =>
    value is bool ? value : fallback;

int _i(Object? value, [int fallback = 0]) {
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

double _d(Object? value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}

Map<String, dynamic> _map(Object? value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  return const <String, dynamic>{};
}

List<int> _ints(Object? value) => value is List
    ? value.whereType<num>().map((e) => e.toInt()).toList(growable: false)
    : const <int>[];

List<String> _strings(Object? value) => value is List
    ? value.map((e) => e.toString()).toList(growable: false)
    : const <String>[];

List<double> _doubles(Object? value, int expectedLength) {
  if (value is! List) return List<double>.filled(expectedLength, 0);
  return List<double>.generate(
    expectedLength,
    (i) => i < value.length ? _d(value[i]) : 0,
    growable: false,
  );
}

int _color(Object? value, int fallback) {
  if (value is num) return value.toInt() & 0xFFFFFFFF;
  return fallback & 0xFFFFFFFF;
}

enum SideSetting {
  auto('auto'),
  white('white'),
  black('black');

  const SideSetting(this.wire);
  final String wire;

  static SideSetting parse(Object? value) {
    final text = value?.toString();
    for (final side in SideSetting.values) {
      if (side.wire == text) return side;
    }
    return SideSetting.auto;
  }
}

class AnalysisSettings {
  const AnalysisSettings({
    this.side = SideSetting.auto,
    this.fps = 3,
    this.depth = 12,
    this.timeMs = 2500,
    this.autoPlay = false,
    this.showPanel = true,
    this.showArrow = true,
    this.arrowColor = 0xFFFFB300,
    this.arrowThickness = 6,
    this.arrowAlpha = 0.88,
    this.language = 'ru',
  });

  final SideSetting side;
  final int fps;
  final int depth;
  final int timeMs;
  final bool autoPlay;
  final bool showPanel;
  final bool showArrow;
  final int arrowColor;
  final double arrowThickness;
  final double arrowAlpha;
  final String language;

  double get transparency => (1.0 - arrowAlpha).clamp(0.0, 1.0);

  factory AnalysisSettings.fromJson(Map<String, dynamic> json) {
    return AnalysisSettings(
      side: SideSetting.parse(json['side']),
      fps: _i(json['fps'], 3).clamp(2, 5),
      depth: _i(json['depth'], 12).clamp(1, 30),
      timeMs: _i(json['timeMs'], 2500).clamp(200, 10000),
      autoPlay: _b(json['autoPlay'], false),
      showPanel: _b(json['showPanel'], true),
      showArrow: _b(json['showArrow'], true),
      arrowColor: _color(json['arrowColor'], 0xFFFFB300),
      arrowThickness: _d(json['arrowThickness'], 6).clamp(2.0, 16.0),
      arrowAlpha: _d(json['arrowAlpha'], 0.88).clamp(0.15, 1.0),
      language: _s(json['language'], 'ru'),
    );
  }

  AnalysisSettings copyWith({
    SideSetting? side,
    int? fps,
    int? depth,
    int? timeMs,
    bool? autoPlay,
    bool? showPanel,
    bool? showArrow,
    int? arrowColor,
    double? arrowThickness,
    double? arrowAlpha,
    String? language,
  }) {
    return AnalysisSettings(
      side: side ?? this.side,
      fps: fps ?? this.fps,
      depth: depth ?? this.depth,
      timeMs: timeMs ?? this.timeMs,
      autoPlay: autoPlay ?? this.autoPlay,
      showPanel: showPanel ?? this.showPanel,
      showArrow: showArrow ?? this.showArrow,
      arrowColor: (arrowColor ?? this.arrowColor) & 0xFFFFFFFF,
      arrowThickness: (arrowThickness ?? this.arrowThickness).clamp(2.0, 16.0),
      arrowAlpha: (arrowAlpha ?? this.arrowAlpha).clamp(0.15, 1.0),
      language: language ?? this.language,
    );
  }

  /// Optimistic local update so sliders move smoothly before native replies.
  AnalysisSettings applyPatch(Map<String, dynamic> patch) {
    var next = this;
    if (patch.containsKey('side')) {
      next = next.copyWith(side: SideSetting.parse(patch['side']));
    }
    if (patch.containsKey('fps')) {
      next = next.copyWith(fps: _i(patch['fps'], next.fps).clamp(2, 5));
    }
    if (patch.containsKey('depth')) {
      next = next.copyWith(depth: _i(patch['depth'], next.depth).clamp(1, 30));
    }
    if (patch.containsKey('timeMs')) {
      next = next.copyWith(
        timeMs: _i(patch['timeMs'], next.timeMs).clamp(200, 10000),
      );
    }
    if (patch.containsKey('autoPlay')) {
      next = next.copyWith(
        autoPlay: _b(patch['autoPlay'], next.autoPlay),
      );
    }
    if (patch.containsKey('showPanel')) {
      next = next.copyWith(showPanel: _b(patch['showPanel'], next.showPanel));
    }
    if (patch.containsKey('showArrow')) {
      next = next.copyWith(showArrow: _b(patch['showArrow'], next.showArrow));
    }
    if (patch.containsKey('arrowColor')) {
      next = next.copyWith(
        arrowColor: _color(patch['arrowColor'], next.arrowColor),
      );
    }
    if (patch.containsKey('arrowThickness')) {
      next = next.copyWith(
        arrowThickness: _d(
          patch['arrowThickness'],
          next.arrowThickness,
        ).clamp(2.0, 16.0),
      );
    }
    if (patch.containsKey('arrowAlpha')) {
      next = next.copyWith(
        arrowAlpha: _d(patch['arrowAlpha'], next.arrowAlpha).clamp(0.15, 1.0),
      );
    }
    if (patch.containsKey('language')) {
      next = next.copyWith(language: _s(patch['language'], 'ru'));
    }
    return next;
  }

  Map<String, dynamic> toJson() => {
    'side': side.wire,
    'fps': fps,
    'depth': depth,
    'timeMs': timeMs,
    'autoPlay': autoPlay,
    'showPanel': showPanel,
    'showArrow': showArrow,
    'arrowColor': arrowColor.toSigned(32),
    'arrowThickness': arrowThickness,
    'arrowAlpha': arrowAlpha,
    'language': language,
  };

  /// Build the JSON object accepted by AnalysisController.updateSettings.
  Map<String, dynamic> toNativePatch() => toJson();
}

class BoardBox {
  const BoardBox({required this.left, required this.top, required this.size});
  final double left;
  final double top;
  final double size;

  factory BoardBox.fromJson(Map<String, dynamic> json) => BoardBox(
    left: _d(json['left']),
    top: _d(json['top']),
    size: _d(json['size']),
  );
}

class MoveRecommendation {
  const MoveRecommendation({
    required this.notation,
    required this.display,
    required this.from,
    required this.to,
    required this.fromName,
    required this.toName,
    required this.path,
    required this.pathNames,
    required this.captures,
    required this.promoted,
    required this.score,
    required this.scorePawns,
    required this.depth,
    required this.nodes,
    required this.elapsedMs,
    required this.completed,
    required this.signature,
    required this.sideToMove,
    required this.mate,
  });

  final String notation;
  final String display;
  final int from;
  final int to;
  final String fromName;
  final String toName;
  final List<int> path;
  final List<String> pathNames;
  final List<int> captures;
  final bool promoted;
  final int score;
  final double scorePawns;
  final int depth;
  final int nodes;
  final int elapsedMs;
  final bool completed;
  final String signature;
  final String sideToMove;
  final bool mate;

  factory MoveRecommendation.fromJson(Map<String, dynamic> json) {
    var path = _ints(json['path']);
    final from = _i(json['from']);
    final to = _i(json['to']);
    if (path.length < 2) {
      path = from == to ? <int>[] : <int>[from, to];
    }
    var pathNames = _strings(json['pathNames']);
    if (pathNames.isEmpty && path.isNotEmpty) {
      pathNames = path
          .map(CheckersPosition.sqToNotation)
          .toList(growable: false);
    }
    var display = _s(json['display']);
    if (display.isEmpty) display = pathNames.join(' → ');
    return MoveRecommendation(
      notation: _s(json['notation']),
      display: display,
      from: from,
      to: to,
      fromName: _s(json['fromName']),
      toName: _s(json['toName']),
      path: path,
      pathNames: pathNames,
      captures: _ints(json['captures']),
      promoted: _b(json['promoted']),
      score: _i(json['score']),
      scorePawns: _d(json['scorePawns'], _i(json['score']) / 100.0),
      depth: _i(json['depth']),
      nodes: _i(json['nodes']),
      elapsedMs: _i(json['elapsedMs']),
      completed: _b(json['completed'], true),
      signature: _s(json['signature']),
      sideToMove: _s(json['sideToMove'], 'white'),
      mate: _b(json['mate'], _i(json['score']).abs() >= 90000),
    );
  }

  String get formattedScore {
    if (mate) return '#';
    final sign = scorePawns > 0.0001 ? '+' : '';
    return '$sign${scorePawns.toStringAsFixed(2)}';
  }
}

class LegalMove {
  const LegalMove({
    required this.notation,
    required this.from,
    required this.to,
    required this.path,
  });

  final String notation;
  final int from;
  final int to;
  final List<int> path;

  factory LegalMove.fromJson(Map<String, dynamic> json) => LegalMove(
    notation: _s(json['notation']),
    from: _i(json['from']),
    to: _i(json['to']),
    path: _ints(json['path']),
  );
}

class OfflineMove {
  const OfflineMove({
    required this.notation,
    required this.from,
    required this.to,
    required this.path,
    required this.captures,
    required this.promoted,
  });

  final String notation;
  final int from;
  final int to;
  final List<int> path;
  final List<int> captures;
  final bool promoted;

  factory OfflineMove.fromJson(Map<String, dynamic> json) {
    final from = _i(json['from']);
    final to = _i(json['to']);
    var path = _ints(json['path']);
    if (path.length < 2) path = <int>[from, to];
    return OfflineMove(
      notation: _s(json['notation']),
      from: from,
      to: to,
      path: path,
      captures: _ints(json['captures']),
      promoted: _b(json['promoted']),
    );
  }

  String get display => notation.isNotEmpty
      ? notation
      : path.map(CheckersPosition.sqToNotation).join(' → ');
}

class OfflineBotResult {
  const OfflineBotResult({
    required this.ok,
    this.error,
    this.move,
    this.score = 0,
    this.depth = 0,
    this.nodes = 0,
    this.elapsedMs = 0,
  });

  final bool ok;
  final String? error;
  final OfflineMove? move;
  final int score;
  final int depth;
  final int nodes;
  final int elapsedMs;

  factory OfflineBotResult.fromJson(Map<String, dynamic> json) {
    final ok = _b(json['ok'], false);
    if (!ok) {
      return OfflineBotResult(
        ok: false,
        error: json['error']?.toString(),
      );
    }
    return OfflineBotResult(
      ok: true,
      move: OfflineMove.fromJson(json),
      score: _i(json['score']),
      depth: _i(json['depth']),
      nodes: _i(json['nodes']),
      elapsedMs: _i(json['elapsedMs']),
    );
  }
}

class TimingInfo {
  const TimingInfo({
    this.captureMs = 0,
    this.visionMs = 0,
    this.engineMs = 0,
    this.overlayMs = 0,
  });

  final int captureMs;
  final int visionMs;
  final int engineMs;
  final int overlayMs;

  factory TimingInfo.fromJson(Map<String, dynamic> json) => TimingInfo(
    captureMs: _i(json['captureMs']),
    visionMs: _i(json['visionMs']),
    engineMs: _i(json['engineMs']),
    overlayMs: _i(json['overlayMs']),
  );
}

class HistoryEntry {
  const HistoryEntry({
    required this.time,
    required this.signature,
    required this.fen,
    required this.turn,
    required this.pieces,
    required this.confidence,
    required this.transitionOk,
    this.move = '',
    this.movePath = const <int>[],
  });

  final int time;
  final String signature;
  final String fen;
  final String turn;
  final int pieces;
  final double confidence;
  final bool transitionOk;
  final String move;
  final List<int> movePath;

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
    time: _i(json['time']),
    signature: _s(json['signature']),
    fen: _s(json['fen']),
    turn: _s(json['turn'], 'unknown'),
    pieces: _i(json['pieces']),
    confidence: _d(json['confidence']),
    transitionOk: _b(json['transitionOk'], true),
    move: _s(json['move']),
    movePath: _ints(json['movePath']),
  );
}

class AnalysisState {
  const AnalysisState({
    required this.active,
    required this.accessibilityReady,
    required this.captureStatus,
    required this.boardFound,
    required this.board,
    required this.detectionScore,
    required this.recognitionStatus,
    required this.statusText,
    required this.error,
    required this.turn,
    required this.needsManualTurn,
    required this.hintHidden,
    required this.userSide,
    required this.resolvedUserSide,
    required this.flipped,
    required this.confidence,
    required this.engineStatus,
    required this.engineError,
    required this.recommendation,
    required this.legalMoves,
    required this.depth,
    required this.score,
    required this.nodes,
    required this.searchElapsedMs,
    required this.timings,
    required this.settings,
    required this.physicalCells,
    required this.cellConfidence,
    required this.logicalFen,
    required this.logicalCells,
    required this.captureWidth,
    required this.captureHeight,
    required this.history,
    required this.positionKey,
    this.notice,
    this.noticeSeq = 0,
  });

  final bool active;
  final bool accessibilityReady;
  final String captureStatus;
  final bool boardFound;
  final BoardBox? board;
  final double detectionScore;
  final String recognitionStatus;
  final String statusText;
  final String? error;
  final String turn;
  final bool needsManualTurn;
  final bool hintHidden;
  final String userSide;
  final String resolvedUserSide;
  final bool flipped;
  final double confidence;
  final String engineStatus;
  final String? engineError;
  final MoveRecommendation? recommendation;
  final List<LegalMove> legalMoves;
  final int depth;
  final int? score;
  final int nodes;
  final int searchElapsedMs;
  final TimingInfo timings;
  final AnalysisSettings settings;
  final List<String> physicalCells;
  final List<double> cellConfidence;
  final String? logicalFen;
  final List<String>? logicalCells;
  final int captureWidth;
  final int captureHeight;
  final List<HistoryEntry> history;
  final String? positionKey;
  final String? notice;
  final int noticeSeq;

  factory AnalysisState.initial() => const AnalysisState(
    active: false,
    accessibilityReady: false,
    captureStatus: 'statusCaptureStopped',
    boardFound: false,
    board: null,
    detectionScore: 0,
    recognitionStatus: 'off',
    statusText: 'statusStopped',
    error: null,
    turn: 'unknown',
    needsManualTurn: false,
    hintHidden: false,
    userSide: 'auto',
    resolvedUserSide: 'white',
    flipped: false,
    confidence: 0,
    engineStatus: 'idle',
    engineError: null,
    recommendation: null,
    legalMoves: [],
    depth: 0,
    score: null,
    nodes: 0,
    searchElapsedMs: 0,
    timings: TimingInfo(),
    settings: AnalysisSettings(),
    physicalCells: _emptyCodes,
    cellConfidence: _emptyConfidence,
    logicalFen: null,
    logicalCells: null,
    captureWidth: 0,
    captureHeight: 0,
    history: [],
    positionKey: null,
  );

  static const List<String> _emptyCodes = [
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
    '?',
  ];

  static const List<double> _emptyConfidence = [
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
    0,
  ];

  factory AnalysisState.fromNativeJson(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) throw const FormatException('Expected a JSON object');
    final json = Map<String, dynamic>.from(decoded);
    final physicalRaw = _strings(json['physicalCells']);
    final physicalCells = physicalRaw.length == 64
        ? physicalRaw
        : List<String>.filled(64, '?', growable: false);
    final logicalRaw = json['logicalCells'];
    final logicalList = logicalRaw is List ? _strings(logicalRaw) : null;
    final logicalCells = logicalList != null && logicalList.length == 64
        ? logicalList
        : null;
    final recRaw = json['recommendation'];
    final rec = recRaw is Map
        ? MoveRecommendation.fromJson(Map<String, dynamic>.from(recRaw))
        : null;
    final boardRaw = json['board'];
    final board = boardRaw is Map
        ? BoardBox.fromJson(Map<String, dynamic>.from(boardRaw))
        : null;
    final historyRaw = json['history'];
    final history = historyRaw is List
        ? historyRaw
              .whereType<Map>()
              .map((e) => HistoryEntry.fromJson(Map<String, dynamic>.from(e)))
              .toList(growable: false)
        : const <HistoryEntry>[];
    final legalRaw = json['legalMoves'];
    final legalMoves = legalRaw is List
        ? legalRaw
              .whereType<Map>()
              .map((e) => LegalMove.fromJson(Map<String, dynamic>.from(e)))
              .toList(growable: false)
        : const <LegalMove>[];
    final settingsRaw = json['settings'];
    final settings = settingsRaw is Map
        ? AnalysisSettings.fromJson(Map<String, dynamic>.from(settingsRaw))
        : const AnalysisSettings();
    final scoreRaw = json['score'];
    return AnalysisState(
      active: _b(json['active']),
      accessibilityReady: _b(json['accessibilityReady'], false),
      captureStatus: _s(json['captureStatus'], '—'),
      boardFound: _b(json['boardFound']),
      board: board,
      detectionScore: _d(json['detectionScore']),
      recognitionStatus: _s(json['recognitionStatus'], 'off'),
      statusText: _s(json['statusText'], '—'),
      error: _sn(json['error']),
      turn: _s(json['turn'], 'unknown'),
      needsManualTurn: _b(json['needsManualTurn']),
      hintHidden: _b(json['hintHidden'], false),
      userSide: _s(json['userSide'], 'auto'),
      resolvedUserSide: _s(json['resolvedUserSide'], 'white'),
      flipped: _b(json['flipped']),
      confidence: _d(json['confidence']),
      engineStatus: _s(json['engineStatus'], 'idle'),
      engineError: _sn(json['engineError']),
      recommendation: rec,
      legalMoves: legalMoves,
      depth: _i(json['depth']),
      score: scoreRaw is num ? scoreRaw.toInt() : null,
      nodes: _i(json['nodes']),
      searchElapsedMs: _i(json['searchElapsedMs']),
      timings: TimingInfo.fromJson(_map(json['timings'])),
      settings: settings,
      physicalCells: physicalCells,
      cellConfidence: _doubles(json['cellConfidence'], 64),
      logicalFen: _sn(json['logicalFen']),
      logicalCells: logicalCells,
      captureWidth: _i(json['captureWidth']),
      captureHeight: _i(json['captureHeight']),
      history: history,
      positionKey: _sn(json['positionKey']),
    );
  }

  /// Logical cells with white at the bottom, used by previews and the editor.
  List<String> get resolvedLogicalCells {
    if (logicalCells != null && logicalCells!.length == 64) {
      return logicalCells!;
    }
    if (physicalCells.length == 64 &&
        physicalCells.any(CheckersPosition.isPiece)) {
      return CheckersPosition.physicalToLogical(physicalCells, flipped);
    }
    return CheckersPosition.emptyBoard();
  }

  bool get hasRecognizedPosition =>
      resolvedLogicalCells.any(CheckersPosition.isPiece);

  AnalysisState copyWith({
    AnalysisSettings? settings,
    String? notice,
    int? noticeSeq,
  }) {
    return AnalysisState(
      active: active,
      accessibilityReady: accessibilityReady,
      captureStatus: captureStatus,
      boardFound: boardFound,
      board: board,
      detectionScore: detectionScore,
      recognitionStatus: recognitionStatus,
      statusText: statusText,
      error: error,
      turn: turn,
      needsManualTurn: needsManualTurn,
      hintHidden: hintHidden,
      userSide: userSide,
      resolvedUserSide: resolvedUserSide,
      flipped: flipped,
      confidence: confidence,
      engineStatus: engineStatus,
      engineError: engineError,
      recommendation: recommendation,
      legalMoves: legalMoves,
      depth: depth,
      score: score,
      nodes: nodes,
      searchElapsedMs: searchElapsedMs,
      timings: timings,
      settings: settings ?? this.settings,
      physicalCells: physicalCells,
      cellConfidence: cellConfidence,
      logicalFen: logicalFen,
      logicalCells: logicalCells,
      captureWidth: captureWidth,
      captureHeight: captureHeight,
      history: history,
      positionKey: positionKey,
      notice: notice ?? this.notice,
      noticeSeq: noticeSeq ?? this.noticeSeq,
    );
  }
}
