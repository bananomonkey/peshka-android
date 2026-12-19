import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../checkers_position.dart';
import '../i18n/strings.dart';
import '../models.dart';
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
  bool _busy = false;
  bool _gameOver = false;
  int _generation = 0;

  bool get _humanTurn => _turn == _humanSide;

  @override
  void initState() {
    super.initState();
    Future.microtask(_startNewGame);
  }

  @override
  void dispose() {
    _generation++;
    try {
      ref.read(analysisBridgeProvider).offlineCancel();
    } catch (_) {}
    super.dispose();
  }

  Future<void> _startNewGame({String? side}) async {
    _generation++;
    final gen = _generation;
    try {
      await ref.read(analysisBridgeProvider).offlineCancel();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _cells = CheckersPosition.initialLogical();
      _turn = 'white';
      _humanSide = side ?? _humanSide;
      _moves = const [];
      _selectedSq = null;
      _targets = const [];
      _lastPath = const [];
      _lastMover = null;
      _lastMoveDisplay = '—';
      _log.clear();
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

  void _applyMove(OfflineMove move, {bool fromBot = false}) {
    if (_gameOver) return;
    if (!fromBot && _busy) return;
    if (!fromBot && !_humanTurn) return;
    final mover = _turn;
    final nextCells = CheckersPosition.applyMove(
      _cells,
      from: move.from,
      to: move.to,
      captures: move.captures,
      promoted: move.promoted,
    );
    final nextTurn = mover == 'white' ? 'black' : 'white';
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
    });
    _generation++;
    final gen = _generation;
    if (!mounted || gen != _generation) return;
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
        ? strings.gameOverPill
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
