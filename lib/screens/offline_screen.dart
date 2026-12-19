import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../checkers_position.dart';
import '../i18n/strings.dart';
import '../models.dart';
import '../offline_rules.dart';
import '../pdn.dart';
import '../state/analysis_providers.dart';
import '../state/language_providers.dart';
import '../widgets/board_view.dart';
import '../widgets/common.dart';

/// Local game against the bundled engine on our own board. Nothing here
/// touches other apps, the screen capture pipeline or the network.
///
/// When the global auto-play setting is enabled the bot also plays the
/// human's moves locally, without any accessibility service.
class OfflineScreen extends ConsumerStatefulWidget {
  const OfflineScreen({super.key});

  @override
  ConsumerState<OfflineScreen> createState() => _OfflineScreenState();
}

class _OfflineScreenState extends ConsumerState<OfflineScreen> {
  static const List<_BotLevel> _levels = [
    _BotLevel(8, 700),
    _BotLevel(12, 1500),
    _BotLevel(16, 2500),
  ];
  static const String _saveKey = 'offline_saved_game_v1';

  List<String> _cells = CheckersPosition.initialLogical();
  String _turn = 'white';
  String _humanSide = 'white';
  int _level = 1;
  List<OfflineMove> _moves = const [];
  int? _selectedSq;
  List<int> _targets = const [];
  List<int> _lastPath = const [];
  String _statusKey = 'yourMovePick';
  String? _statusArg;
  String? _lastMover;
  String _lastMoveDisplay = '—';
  final List<_LogEntry> _log = [];
  final List<_Snapshot> _history = [];
  DrawTracker _drawTracker = DrawTracker.initial();
  String? _drawKey;
  String? _result; // 'white' | 'black' | 'draw'
  bool _busy = false;
  bool _gameOver = false;
  bool _hasSavedGame = false;
  int _generation = 0;

  bool get _humanTurn => _turn == _humanSide;

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await _refreshSavedGame();
      if (!mounted) return;
      await _startNewGame();
    });
  }

  @override
  void dispose() {
    _generation++;
    try {
      ref.read(analysisBridgeProvider).offlineCancel();
    } catch (_) {}
    super.dispose();
  }

  Future<void> _refreshSavedGame() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final has = prefs.getString(_saveKey) != null;
      if (mounted) setState(() => _hasSavedGame = has);
    } catch (_) {}
  }

  Future<void> _startNewGame({String? side}) async {
    _generation++;
    final gen = _generation;
    try {
      await ref.read(analysisBridgeProvider).offlineCancel();
    } catch (_) {}
    if (!mounted) return;
    final startSide = side ?? _humanSide;
    final initial = CheckersPosition.initialLogical();
    setState(() {
      _cells = initial;
      _turn = 'white';
      _humanSide = startSide;
      _moves = const [];
      _selectedSq = null;
      _targets = const [];
      _lastPath = const [];
      _lastMover = null;
      _lastMoveDisplay = '—';
      _log.clear();
      _history.clear();
      _drawTracker = DrawTracker.initial().record(
        initial,
        'white',
        capture: false,
        movedMan: false,
      );
      _drawKey = null;
      _result = null;
      _busy = false;
      _gameOver = false;
      _statusKey = 'preparing';
      _statusArg = null;
    });
    if (gen == _generation) await _continueTurn();
  }

  Future<void> _continueTurn() async {
    if (!mounted) return;
    final gen = _generation;
    if (_gameOver) return;
    if (_humanTurn) {
      final strings = context.strings;
      setState(() {
        _busy = true;
        _statusKey = 'searchingLegal';
        _statusArg = null;
      });
      String raw;
      try {
        raw = await ref
            .read(analysisBridgeProvider)
            .offlineLegalMoves(_cells.join(), _turn);
      } catch (_) {
        if (!mounted || gen != _generation) return;
        raw = jsonEncode({'ok': false, 'error': strings.engineNoConnection});
      }
      if (!mounted || gen != _generation) return;
      List<OfflineMove> moves = const [];
      String? error;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map &&
            decoded['ok'] == true &&
            decoded['moves'] is List) {
          moves = (decoded['moves'] as List)
              .whereType<Map>()
              .map((e) => OfflineMove.fromJson(Map<String, dynamic>.from(e)))
              .toList(growable: false);
        } else if (decoded is Map) {
          error = decoded['error']?.toString() ?? strings.engineBadResponse;
        } else {
          error = strings.engineBadResponse;
        }
      } catch (_) {
        error = strings.engineBadResponse;
      }
      if (!mounted || gen != _generation) return;
      if (error != null) {
        setState(() {
          _busy = false;
          _moves = const [];
          _statusKey = 'engineError';
          _statusArg = error;
        });
        return;
      }
      if (moves.isEmpty) {
        final loser = _turn == 'white' ? strings.whites : strings.blacks;
        setState(() {
          _busy = false;
          _gameOver = true;
          _result = _turn == 'white' ? 'black' : 'white';
          _moves = const [];
          _selectedSq = null;
          _targets = const [];
          _statusKey = 'gameOverNoMoves';
          _statusArg = loser;
        });
        return;
      }
      setState(() {
        _moves = moves;
        _busy = false;
        _gameOver = false;
        _selectedSq = null;
        _targets = const [];
        _statusKey = 'yourMovePick';
        _statusArg = null;
      });
      // Offline auto-play: when enabled, the bot plays your own moves too.
      if (ref.read(analysisProvider).settings.autoPlay) {
        await _autoPlayHumanMove(gen);
      }
      return;
    }

    // Bot's turn.
    final strings = context.strings;
    final level = _levels[_level];
    setState(() {
      _busy = true;
      _moves = const [];
      _selectedSq = null;
      _targets = const [];
      _statusKey = 'opponentThinking';
      _statusArg = null;
    });
    String raw;
    try {
      raw = await ref
          .read(analysisBridgeProvider)
          .offlineBestMove(
            _cells.join(),
            _turn,
            depth: level.depth,
            timeMs: level.timeMs,
          );
    } catch (_) {
      if (!mounted || gen != _generation) return;
      raw = jsonEncode({'ok': false, 'error': strings.engineNoConnection});
    }
    if (!mounted || gen != _generation) return;
    OfflineBotResult parsed;
    try {
      final decoded = jsonDecode(raw);
      parsed = decoded is Map
          ? OfflineBotResult.fromJson(Map<String, dynamic>.from(decoded))
          : OfflineBotResult(ok: false, error: strings.engineBadResponse);
    } catch (_) {
      parsed = OfflineBotResult(ok: false, error: strings.engineBadResponse);
    }
    if (!parsed.ok || parsed.move == null) {
      setState(() {
        _busy = false;
        _statusKey = 'engineError';
        _statusArg = parsed.error ?? strings.engineNoMove;
      });
      return;
    }
    final move = parsed.move!;
    _applyMove(move, fromBot: true);
  }

  /// Plays the recommended move for the human's own side (offline auto-play).
  Future<void> _autoPlayHumanMove(int gen) async {
    final level = _levels[_level];
    final cells = _cells.join();
    final turn = _turn;
    String raw;
    try {
      raw = await ref
          .read(analysisBridgeProvider)
          .offlineBestMove(
            cells,
            turn,
            depth: level.depth,
            timeMs: level.timeMs,
          );
    } catch (_) {
      return;
    }
    if (!mounted || gen != _generation) return;
    OfflineBotResult parsed;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      parsed = OfflineBotResult.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return;
    }
    if (!parsed.ok || parsed.move == null) return;
    if (!mounted || gen != _generation) return;
    _applyMove(parsed.move!, fromBot: true);
  }

  void _applyMove(OfflineMove move, {bool fromBot = false, bool record = true}) {
    if (_gameOver) return;
    if (!fromBot && _busy) return;
    if (!fromBot && !_humanTurn) return;
    final mover = _turn;
    final movingCode = CheckersPosition.pieceAtSq(_cells, move.from) ?? '';
    final movedMan = movingCode == 'w' || movingCode == 'b';
    final nextCells = CheckersPosition.applyMove(
      _cells,
      from: move.from,
      to: move.to,
      captures: move.captures,
      promoted: move.promoted,
    );
    final nextTurn = mover == 'white' ? 'black' : 'white';
    if (record) {
      _history.add(
        _Snapshot(
          cells: _cells,
          turn: _turn,
          lastPath: _lastPath,
          lastMover: _lastMover,
          lastMoveDisplay: _lastMoveDisplay,
          logLength: _log.length,
          drawTracker: _drawTracker,
          drawKey: _drawKey,
          result: _result,
        ),
      );
    }
    final nextDraw = _drawTracker.record(
      nextCells,
      nextTurn,
      capture: move.captures.isNotEmpty,
      movedMan: movedMan,
    );
    final drawKey = nextDraw.drawReasonKey;
    setState(() {
      _cells = nextCells;
      _turn = nextTurn;
      _lastPath = move.path;
      _lastMover = mover;
      _lastMoveDisplay = move.display;
      _log.insert(0, _LogEntry(mover, move.display));
      _selectedSq = null;
      _targets = const [];
      _moves = const [];
      _busy = false;
      _drawTracker = nextDraw;
      _drawKey = drawKey;
      if (drawKey != null) {
        _gameOver = true;
        _result = 'draw';
      }
    });
    _generation++;
    final gen = _generation;
    if (!mounted || gen != _generation) return;
    if (drawKey != null) {
      setState(() {
        _statusKey = 'draw';
        _statusArg = drawKey;
      });
      return;
    }
    _continueTurn();
  }

  void _undo() {
    if (_busy || _history.isEmpty) return;
    // Rewind to the last position where it was the human's turn, so one undo
    // removes the bot's reply together with the human move that caused it.
    var snapshot = _history.removeLast();
    while (snapshot.turn != _humanSide && _history.isNotEmpty) {
      snapshot = _history.removeLast();
    }
    _generation++;
    try {
      ref.read(analysisBridgeProvider).offlineCancel();
    } catch (_) {}
    setState(() {
      _cells = snapshot.cells;
      _turn = snapshot.turn;
      _lastPath = snapshot.lastPath;
      _lastMover = snapshot.lastMover;
      _lastMoveDisplay = snapshot.lastMoveDisplay;
      while (_log.length > snapshot.logLength) {
        _log.removeAt(0);
      }
      _drawTracker = snapshot.drawTracker;
      _drawKey = snapshot.drawKey;
      _result = snapshot.result;
      _selectedSq = null;
      _targets = const [];
      _moves = const [];
      _busy = false;
      _gameOver = false;
      _statusKey = 'preparing';
      _statusArg = null;
    });
    _continueTurn();
  }

  void _onCellTap(int index) {
    if (_busy || _gameOver || !_humanTurn) return;
    final sq = CheckersPosition.indexToSq(index);
    if (sq < 0) return;
    final code = CheckersPosition.pieceAtSq(_cells, sq);
    final white = _humanSide == 'white';
    if (code != null && CheckersPosition.isOwnPiece(code, white)) {
      final targets = _moves
          .where((m) => m.from == sq)
          .map((m) => m.to)
          .toSet()
          .toList(growable: false);
      setState(() {
        _selectedSq = sq;
        _targets = targets;
        _statusKey = targets.isEmpty ? 'pieceNoMoves' : 'piecePickCell';
        _statusArg = CheckersPosition.sqToNotation(sq);
      });
      return;
    }
    final selected = _selectedSq;
    if (selected != null) {
      final candidates = _moves
          .where((m) => m.from == selected && m.to == sq)
          .toList();
      if (candidates.length == 1) {
        _applyMove(candidates.single);
        return;
      }
      if (candidates.length > 1) {
        setState(() {
          _statusKey = 'multipleChoices';
          _statusArg = null;
        });
        return;
      }
    }
    setState(() {
      _selectedSq = null;
      _targets = const [];
      _statusKey = 'yourMovePick';
      _statusArg = null;
    });
  }

  Map<String, dynamic> _serializeGame() {
    return {
      'cells': _cells.join(),
      'turn': _turn,
      'humanSide': _humanSide,
      'level': _level,
      'lastPath': _lastPath,
      'lastMover': _lastMover,
      'lastMoveDisplay': _lastMoveDisplay,
      'drawTracker': _drawTracker.toJson(),
      'drawKey': _drawKey,
      'result': _result,
      'gameOver': _gameOver,
      'log': _log
          .reversed
          .map((e) => {'mover': e.mover, 'move': e.move})
          .toList(growable: false),
    };
  }

  Future<void> _saveGame() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_saveKey, jsonEncode(_serializeGame()));
      if (!mounted) return;
      setState(() => _hasSavedGame = true);
      _snack(context.strings.gameSaved);
    } catch (_) {}
  }

  Future<void> _resumeGame() async {
    final strings = context.strings;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_saveKey);
      if (raw == null) {
        if (mounted) _snack(strings.noSavedGame);
        return;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      final data = Map<String, dynamic>.from(decoded);
      final cellsRaw = data['cells']?.toString() ?? '';
      if (cellsRaw.length != CheckersPosition.cells) return;
      final cells = cellsRaw.split('');
      final turn = data['turn']?.toString() == 'black' ? 'black' : 'white';
      final humanSide =
          data['humanSide']?.toString() == 'black' ? 'black' : 'white';
      final level = ((data['level'] as num?)?.toInt() ?? 1).clamp(0, 2);
      final drawTracker = DrawTracker.fromJson(
        data['drawTracker'] is Map
            ? Map<String, dynamic>.from(data['drawTracker'] as Map)
            : const {},
      );
      final log = <_LogEntry>[];
      final rawLog = data['log'];
      if (rawLog is List) {
        for (final entry in rawLog) {
          if (entry is Map) {
            final mover = entry['mover']?.toString() == 'black'
                ? 'black'
                : 'white';
            log.insert(
              0,
              _LogEntry(mover, entry['move']?.toString() ?? ''),
            );
          }
        }
      }
      final lastPath = (data['lastPath'] as List?)
              ?.whereType<num>()
              .map((e) => e.toInt())
              .toList(growable: false) ??
          const <int>[];
      _generation++;
      try {
        ref.read(analysisBridgeProvider).offlineCancel();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _cells = cells;
        _turn = turn;
        _humanSide = humanSide;
        _level = level;
        _lastPath = lastPath;
        _lastMover = data['lastMover']?.toString();
        _lastMoveDisplay = data['lastMoveDisplay']?.toString() ?? '—';
        _drawTracker = drawTracker;
        _drawKey = data['drawKey']?.toString();
        _result = data['result']?.toString();
        _gameOver = data['gameOver'] == true || _drawKey != null;
        _log
          ..clear()
          ..addAll(log);
        _history.clear();
        _moves = const [];
        _selectedSq = null;
        _targets = const [];
        _busy = false;
        _statusKey = _gameOver
            ? (_drawKey != null ? 'draw' : 'gameOverNoMoves')
            : 'preparing';
        _statusArg = _drawKey ?? (turn == 'white' ? strings.whites : strings.blacks);
      });
      if (!_gameOver) _continueTurn();
    } catch (_) {
      if (mounted) _snack(strings.noSavedGame);
    }
  }

  String _buildPdn() {
    final headers = <String, String>{
      'Event': 'Offline game',
      'Site': 'Peshka',
      'Date': DateTime.now().toIso8601String().substring(0, 10).replaceAll('-', '.'),
      'White': _humanSide == 'white' ? 'Player' : 'Peshka',
      'Black': _humanSide == 'black' ? 'Player' : 'Peshka',
      'Result': pdnResultFor(_result),
      'FEN': CheckersPosition.toFen(
        CheckersPosition.initialLogical(),
        whiteToMove: true,
      ),
    };
    final ordered = _log.reversed
        .map((e) => (mover: e.mover, notation: e.move))
        .toList(growable: false);
    return buildPdn(
      headers: headers,
      moves: ordered,
      startTurn: 'white',
      result: _result,
    );
  }

  Future<void> _showPdnExport() async {
    final strings = context.strings;
    final pdn = _buildPdn();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(strings.pdnExportTitle),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: SelectableText(pdn, style: const TextStyle(fontSize: 12)),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: pdn));
                if (!dialogContext.mounted) return;
                Navigator.of(dialogContext).pop();
                if (mounted) _snack(strings.pdnCopied);
              },
              child: Text(strings.copy),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(strings.close),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showPdnImport() async {
    final strings = context.strings;
    final input = await showDialog<String>(
      context: context,
      builder: (dialogContext) => _PdnImportDialog(strings: strings),
    );
    if (input == null || input.trim().isEmpty || !mounted) return;
    await _loadPdn(input, strings);
  }

  Future<void> _loadPdn(String input, AppStrings strings) async {
    final parsed = parsePdn(input);
    if (parsed == null) {
      _snack(strings.pdnImportFailed);
      return;
    }
    final fen = parsed.fen ?? CheckersPosition.toFen(
      CheckersPosition.initialLogical(),
      whiteToMove: true,
    );
    final start = CheckersPosition.fromFen(fen);
    if (start == null) {
      _snack(strings.pdnImportFailed);
      return;
    }
    _generation++;
    try {
      ref.read(analysisBridgeProvider).offlineCancel();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _cells = start.cells;
      _turn = start.turn;
      _lastPath = const [];
      _lastMover = null;
      _lastMoveDisplay = '—';
      _log.clear();
      _history.clear();
      _drawTracker = DrawTracker.initial().record(
        start.cells,
        start.turn,
        capture: false,
        movedMan: false,
      );
      _drawKey = null;
      _result = null;
      _moves = const [];
      _selectedSq = null;
      _targets = const [];
      _busy = false;
      _gameOver = false;
      _statusKey = 'preparing';
      _statusArg = null;
    });
    if (parsed.moves.isEmpty) {
      _snack(strings.pdnImported);
      await _continueTurn();
      return;
    }
    // Replay the PDN moves through the local engine so each move is validated.
    final gen = _generation;
    var applied = 0;
    var turn = start.turn;
    var cells = start.cells;
    final importedLog = <_LogEntry>[];
    final importedSnapshots = <_Snapshot>[];
    var tracker = DrawTracker.initial().record(
      cells,
      turn,
      capture: false,
      movedMan: false,
    );
    for (final token in parsed.moves) {
      if (!mounted || gen != _generation) return;
      final squares = moveTokenSquares(token);
      if (squares.length < 2) continue;
      final from = CheckersPosition.notationToSq(squares.first);
      final to = CheckersPosition.notationToSq(squares.last);
      if (from == null || to == null) continue;
      String raw;
      try {
        raw = await ref
            .read(analysisBridgeProvider)
            .offlineLegalMoves(cells.join(), turn);
      } catch (_) {
        raw = jsonEncode({'ok': false});
      }
      if (!mounted || gen != _generation) return;
      List<OfflineMove> legal = const [];
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map &&
            decoded['ok'] == true &&
            decoded['moves'] is List) {
          legal = (decoded['moves'] as List)
              .whereType<Map>()
              .map((e) => OfflineMove.fromJson(Map<String, dynamic>.from(e)))
              .toList(growable: false);
        }
      } catch (_) {}
      if (legal.isEmpty) break;
      OfflineMove? match;
      for (final move in legal) {
        if (move.from != from || move.to != to) continue;
        final pathSquares =
            move.path.map(CheckersPosition.sqToNotation).toList();
        if (pathSquares.length == squares.length) {
          var same = true;
          for (var i = 0; i < squares.length; i++) {
            if (pathSquares[i] != squares[i]) {
              same = false;
              break;
            }
          }
          if (same) {
            match = move;
            break;
          }
        }
        match ??= move;
      }
      if (match == null) break;
      final movingCode = CheckersPosition.pieceAtSq(cells, match.from) ?? '';
      final movedMan = movingCode == 'w' || movingCode == 'b';
      final nextCells = CheckersPosition.applyMove(
        cells,
        from: match.from,
        to: match.to,
        captures: match.captures,
        promoted: match.promoted,
      );
      final nextTurn = turn == 'white' ? 'black' : 'white';
      importedSnapshots.add(
        _Snapshot(
          cells: cells,
          turn: turn,
          lastPath: _lastPath,
          lastMover: _lastMover,
          lastMoveDisplay: _lastMoveDisplay,
          logLength: importedLog.length,
          drawTracker: tracker,
          drawKey: _drawKey,
          result: _result,
        ),
      );
      importedLog.insert(0, _LogEntry(turn, match.display));
      tracker = tracker.record(
        nextCells,
        nextTurn,
        capture: match.captures.isNotEmpty,
        movedMan: movedMan,
      );
      cells = nextCells;
      turn = nextTurn;
      applied++;
    }
    if (!mounted || gen != _generation) return;
    final drawKey = tracker.drawReasonKey;
    String? importedResult;
    if (drawKey != null) {
      importedResult = 'draw';
    } else if (parsed.result == '1-0') {
      importedResult = 'white';
    } else if (parsed.result == '0-1') {
      importedResult = 'black';
    } else if (parsed.result == '1/2-1/2') {
      importedResult = 'draw';
    }
    final lastEntry = importedLog.isEmpty ? null : importedLog.first;
    setState(() {
      _cells = cells;
      _turn = turn;
      _lastPath = const [];
      _lastMover = lastEntry?.mover;
      _lastMoveDisplay = lastEntry?.move ?? '—';
      _log
        ..clear()
        ..addAll(importedLog);
      _history
        ..clear()
        ..addAll(importedSnapshots);
      _drawTracker = tracker;
      _drawKey = drawKey;
      _result = importedResult;
      _gameOver = drawKey != null || importedResult != null;
      _statusKey = drawKey != null ? 'draw' : 'preparing';
      _statusArg = drawKey;
    });
    _snack(strings.pdnImported);
    if (applied == 0 && parsed.moves.isNotEmpty) {
      _snack(strings.pdnImportFailed);
    }
    if (!_gameOver) await _continueTurn();
  }

  void _snack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final statusText = _statusText(strings);
    final counts = CheckersPosition.counts(_cells);
    final chipMoves = _selectedSq == null
        ? const <OfflineMove>[]
        : _moves.where((m) => m.from == _selectedSq).toList(growable: false);
    final whitePieces = counts['whiteMen']! + counts['whiteKings']!;
    final blackPieces = counts['blackMen']! + counts['blackKings']!;
    final statusColor = _gameOver
        ? kAccent
        : (_humanTurn && !_busy ? kSuccess : kMuted);
    final sidePill = _gameOver
        ? (_result == 'draw' ? strings.drawPill : strings.gameOverPill)
        : _busy
        ? strings.waitingPill
        : _humanTurn
        ? strings.yourTurnPill
        : strings.botPill;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionTitle(
                strings.offlineTitle,
                subtitle: strings.offlineSubtitle,
                trailing: Pill(
                  label: sidePill,
                  color: statusColor,
                  filled: _humanTurn && !_busy,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: kCardAlt,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: kBorder),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _busy
                          ? Icons.hourglass_top_rounded
                          : Icons.sports_esports_outlined,
                      size: 18,
                      color: statusColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        statusText,
                        style: const TextStyle(fontSize: 13, height: 1.3),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                strings.offlineLocalNote,
                style: const TextStyle(color: kMuted, fontSize: 11, height: 1.35),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: () => _startNewGame(),
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(strings.newGame),
                  ),
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment<String>(
                        value: 'white',
                        label: Text(strings.playWhite),
                        icon: Icon(
                          Icons.circle,
                          size: 12,
                          color: Colors.white,
                        ),
                      ),
                      ButtonSegment<String>(
                        value: 'black',
                        label: Text(strings.playBlack),
                        icon: Icon(
                          Icons.circle,
                          size: 12,
                          color: Colors.black,
                        ),
                      ),
                    ],
                    selected: {_humanSide},
                    showSelectedIcon: false,
                    onSelectionChanged: _busy
                        ? null
                        : (selection) {
                            if (selection.isEmpty) return;
                            _startNewGame(side: selection.first);
                          },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < _levels.length; i++)
                    ChoiceChip(
                      label: Text(_levelName(i, strings)),
                      selected: _level == i,
                      onSelected: _busy
                          ? null
                          : (_) => setState(() => _level = i),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _busy || _history.isEmpty ? null : _undo,
                    icon: const Icon(Icons.undo_rounded, size: 18),
                    label: Text(strings.undoMove),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : _saveGame,
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: Text(strings.saveGame),
                  ),
                  OutlinedButton.icon(
                    onPressed: _hasSavedGame && !_busy ? _resumeGame : null,
                    icon: const Icon(Icons.restore_rounded, size: 18),
                    label: Text(strings.resumeGame),
                  ),
                  OutlinedButton.icon(
                    onPressed: _showPdnExport,
                    icon: const Icon(Icons.upload_file_rounded, size: 18),
                    label: Text(strings.exportPdn),
                  ),
                  OutlinedButton.icon(
                    onPressed: _showPdnImport,
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: Text(strings.importPdn),
                  ),
                ],
              ),
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${strings.youLabel} ${strings.side(_humanSide)} · '
                      '${strings.yourPieces} ${_humanSide == 'white' ? whitePieces : blackPieces}',
                      style: const TextStyle(fontSize: 12, color: kMuted),
                    ),
                  ),
                  Text(
                    _turn == 'white' ? strings.whiteTurn : strings.blackTurn,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: kAccent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: BoardView(
                  cells: _cells,
                  path: _lastPath,
                  selected: _selectedSq == null
                      ? null
                      : CheckersPosition.sqToIndex(_selectedSq!),
                  targets: _targets
                      .map(CheckersPosition.sqToIndex)
                      .toList(growable: false),
                  onCellTap: _onCellTap,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                '${strings.lastMove} ${_lastMoveText(strings)}',
                style: const TextStyle(fontSize: 12, color: kMuted),
              ),
              if (chipMoves.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final move in chipMoves)
                      ActionChip(
                        label: Text(move.display),
                        onPressed: _busy ? null : () => _applyMove(move),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (_log.isNotEmpty)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionTitle(strings.gameLog),
                for (var i = 0; i < _log.length && i < 20; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '${_log.length - i}. ${_log[i].text(strings)}',
                      style: const TextStyle(fontSize: 12, height: 1.3),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  String _statusText(AppStrings strings) {
    final arg = _statusArg ?? '';
    return switch (_statusKey) {
      'preparing' => strings.preparing,
      'searchingLegal' => strings.searchingLegal,
      'opponentThinking' => strings.opponentThinking,
      'gameOverNoMoves' => strings.gameOverNoMoves.replaceAll('{1}', arg),
      'draw' => arg == 'kingMoves'
          ? strings.drawKingMoves
          : strings.drawRepetition,
      'pieceNoMoves' => strings.pieceNoMoves.replaceAll('{1}', arg),
      'piecePickCell' => strings.piecePickCell.replaceAll('{1}', arg),
      'multipleChoices' => strings.multipleChoices,
      'engineError' => '${strings.engineErrorShort} $arg',
      _ => strings.yourMovePick,
    };
  }

  String _lastMoveText(AppStrings strings) {
    final mover = _lastMover;
    if (mover == null) return '—';
    return '${strings.side(mover, capitalized: true)}: $_lastMoveDisplay';
  }

  String _levelName(int index, AppStrings strings) => switch (index) {
        0 => strings.fast,
        1 => strings.standard,
        _ => strings.strong,
      };
}

class _PdnImportDialog extends StatefulWidget {
  const _PdnImportDialog({required this.strings});

  final AppStrings strings;

  @override
  State<_PdnImportDialog> createState() => _PdnImportDialogState();
}

class _PdnImportDialogState extends State<_PdnImportDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    return AlertDialog(
      title: Text(strings.pdnImportTitle),
      content: TextField(
        controller: _controller,
        maxLines: 8,
        minLines: 4,
        decoration: const InputDecoration(
          hintText: '[Event "..."]\n1. c3-d4 ...',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.close),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(strings.load),
        ),
      ],
    );
  }
}

class _BotLevel {
  const _BotLevel(this.depth, this.timeMs);
  final int depth;
  final int timeMs;
}

class _LogEntry {
  const _LogEntry(this.mover, this.move);
  final String mover;
  final String move;

  String text(AppStrings strings) =>
      '${strings.side(mover, capitalized: true)}: $move';
}

class _Snapshot {
  const _Snapshot({
    required this.cells,
    required this.turn,
    required this.lastPath,
    required this.lastMover,
    required this.lastMoveDisplay,
    required this.logLength,
    required this.drawTracker,
    required this.drawKey,
    required this.result,
  });

  final List<String> cells;
  final String turn;
  final List<int> lastPath;
  final String? lastMover;
  final String lastMoveDisplay;
  final int logLength;
  final DrawTracker drawTracker;
  final String? drawKey;
  final String? result;
}
