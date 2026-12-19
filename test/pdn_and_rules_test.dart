import 'package:checkers_ai/checkers_position.dart';
import 'package:checkers_ai/offline_rules.dart';
import 'package:checkers_ai/pdn.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('PDN parser reads headers, comments, move numbers and result', () {
    final pdn = parsePdn('''
[Event "Offline game"]
[Result "1-0"]
[FEN "W:W31:B1"]
{opening}
1. c3-d4 f6-e5 2. d4:c5!? 1-0
''');
    expect(pdn, isNotNull);
    expect(pdn!.headers['event'], 'Offline game');
    expect(pdn.fen, 'W:W31:B1');
    expect(pdn.moves, ['c3-d4', 'f6-e5', 'd4:c5']);
    expect(pdn.result, '1-0');
  });

  test('PDN builder writes headers, numbering and result', () {
    final pdn = buildPdn(
      headers: {'Event': 'Offline game', 'Result': '0-1'},
      moves: const [
        (mover: 'white', notation: 'c3-d4'),
        (mover: 'black', notation: 'f6-e5'),
        (mover: 'white', notation: 'd4:c5'),
      ],
      startTurn: 'white',
      result: 'black',
    );
    expect(pdn, contains('[Event "Offline game"]'));
    expect(pdn, contains('1. c3-d4 f6-e5 2. d4:c5 0-1'));
  });

  test('move token splitting handles captures and quiet moves', () {
    expect(moveTokenSquares('c3:e5:g7!'), ['c3', 'e5', 'g7']);
    expect(moveTokenSquares('a3-b4'), ['a3', 'b4']);
  });

  test('FEN parser round-trips a board with kings and turn', () {
    final cells = CheckersPosition.emptyBoard();
    final a1 = CheckersPosition.sqToIndex(28);
    final b8 = CheckersPosition.sqToIndex(0);
    cells[a1] = 'W';
    cells[b8] = 'b';
    final fen = CheckersPosition.toFen(cells, whiteToMove: false);
    final parsed = CheckersPosition.fromFen(fen);
    expect(parsed, isNotNull);
    expect(parsed!.turn, 'black');
    expect(parsed.cells.join(), cells.join());
  });

  test('FEN parser rejects malformed input', () {
    expect(CheckersPosition.fromFen('W:W1:B2:extra'), isNull);
    expect(CheckersPosition.fromFen('X:W1:B2'), isNull);
    expect(CheckersPosition.fromFen('W:W33:B2'), isNull);
    expect(CheckersPosition.fromFen('W:W:B'), isNull);
  });

  test('DrawTracker detects threefold repetition', () {
    final cells = CheckersPosition.initialLogical();
    var tracker = DrawTracker.initial();
    for (var i = 0; i < 3; i++) {
      tracker = tracker.record(cells, 'white', capture: false, movedMan: true);
    }
    expect(tracker.drawReasonKey, 'repetition');
    expect(tracker.isDraw, isTrue);
  });

  test('DrawTracker counts quiet king moves and resets on capture or man', () {
    List<String> kingsBoard(int step) {
      final board = CheckersPosition.emptyBoard();
      board[step % 28] = 'W';
      board[63] = 'B';
      return board;
    }

    var tracker = DrawTracker.initial();
    for (var i = 0; i < 29; i++) {
      tracker = tracker.record(
        kingsBoard(i),
        i.isEven ? 'white' : 'black',
        capture: false,
        movedMan: false,
      );
    }
    expect(tracker.quietKingPlies, 29);
    expect(tracker.drawReasonKey, isNull);
    tracker = tracker.record(
      kingsBoard(29),
      'white',
      capture: false,
      movedMan: false,
    );
    expect(tracker.drawReasonKey, 'kingMoves');

    final reset = tracker.record(
      kingsBoard(29),
      'black',
      capture: true,
      movedMan: false,
    );
    expect(reset.quietKingPlies, 0);
  });

  test('DrawTracker serialises to and from JSON', () {
    final tracker = DrawTracker.initial().record(
      CheckersPosition.initialLogical(),
      'white',
      capture: false,
      movedMan: true,
    );
    final restored = DrawTracker.fromJson(tracker.toJson());
    expect(restored.positionCounts, tracker.positionCounts);
    expect(restored.quietKingPlies, tracker.quietKingPlies);
  });
}
