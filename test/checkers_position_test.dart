import 'package:checkers_ai/checkers_position.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('coordinates', () {
    test('dark-square parity and 32 playable squares', () {
      var playable = 0;
      for (var row = 0; row < 8; row++) {
        for (var col = 0; col < 8; col++) {
          if (CheckersPosition.playable(row, col)) playable++;
        }
      }
      expect(playable, 32);
      expect(CheckersPosition.playable(0, 0), isFalse);
      expect(CheckersPosition.playable(0, 1), isTrue);
      expect(CheckersPosition.playable(7, 0), isTrue);
      expect(CheckersPosition.playable(-1, 1), isFalse);
      expect(CheckersPosition.playable(8, 1), isFalse);
    });

    test('sqToRowCol / rowColToSq round trip for all 32 squares', () {
      final seen = <int>{};
      for (var sq = 0; sq < 32; sq++) {
        final (row, col) = CheckersPosition.sqToRowCol(sq);
        expect(row, inInclusiveRange(0, 7));
        expect(col, inInclusiveRange(0, 7));
        expect(CheckersPosition.playable(row, col), isTrue);
        expect(CheckersPosition.rowColToSq(row, col), sq);
        seen.add(row * 8 + col);
        expect(CheckersPosition.isPlayableIndex(row * 8 + col), isTrue);
      }
      expect(seen.length, 32);
      expect(CheckersPosition.rowColToSq(0, 0), -1);
      expect(CheckersPosition.isPlayableIndex(-1), isFalse);
      expect(CheckersPosition.isPlayableIndex(64), isFalse);
      expect(CheckersPosition.isPlayableIndex(0), isFalse);
    });

    test('squares match the Go engine numbering (row 0 = rank 8)', () {
      expect(CheckersPosition.sqToRowCol(0), (0, 1));
      expect(CheckersPosition.sqToRowCol(3), (0, 7));
      expect(CheckersPosition.sqToRowCol(4), (1, 0));
      expect(CheckersPosition.sqToRowCol(31), (7, 6));
      expect(CheckersPosition.sqToNotation(0), 'b8');
      expect(CheckersPosition.sqToNotation(4), 'a7');
      expect(CheckersPosition.sqToNotation(28), 'a1');
      expect(CheckersPosition.sqToNotation(31), 'g1');
    });

    test('notation round trip and invalid notations', () {
      for (var sq = 0; sq < 32; sq++) {
        final name = CheckersPosition.sqToNotation(sq);
        expect(CheckersPosition.notationToSq(name), sq);
      }
      expect(CheckersPosition.notationToSq('a1'), 28);
      expect(CheckersPosition.notationToSq('b8'), 0);
      expect(CheckersPosition.notationToSq('a8'), isNull);
      expect(CheckersPosition.notationToSq('h1'), isNull);
      expect(CheckersPosition.notationToSq('i1'), isNull);
      expect(CheckersPosition.notationToSq('a9'), isNull);
      expect(CheckersPosition.notationToSq('a0'), isNull);
      expect(CheckersPosition.notationToSq('a'), isNull);
      expect(CheckersPosition.notationToSq('a11'), isNull);
      expect(CheckersPosition.notationToSq('ab'), isNull);
    });
  });

  group('initial position', () {
    test('12 white men, 12 black men, 32 dark squares', () {
      final board = CheckersPosition.initialLogical();
      expect(board.length, 64);
      final counts = CheckersPosition.counts(board);
      expect(counts['whiteMen'], 12);
      expect(counts['whiteKings'], 0);
      expect(counts['blackMen'], 12);
      expect(counts['blackKings'], 0);
      var lightSquaresWithPieces = 0;
      for (var i = 0; i < 64; i++) {
        final row = i ~/ 8;
        final col = i % 8;
        if (CheckersPosition.isPiece(board[i]) &&
            !CheckersPosition.playable(row, col)) {
          lightSquaresWithPieces++;
        }
      }
      expect(lightSquaresWithPieces, 0);
      expect(CheckersPosition.hasAnyPiece(board), isTrue);
      expect(CheckersPosition.structurallyValid(board), isTrue);
    });

    test('FEN matches PDN format for white and black to move', () {
      final board = CheckersPosition.initialLogical();
      expect(
        CheckersPosition.toFen(board, whiteToMove: true),
        'W:W21,22,23,24,25,26,27,28,29,30,31,32:B1,2,3,4,5,6,7,8,9,10,11,12',
      );
      expect(
        CheckersPosition.toFen(board, whiteToMove: false),
        'B:W21,22,23,24,25,26,27,28,29,30,31,32:B1,2,3,4,5,6,7,8,9,10,11,12',
      );
    });

    test('kings are encoded with K prefix in FEN', () {
      final board = CheckersPosition.emptyBoard();
      final whiteKingIndex = 1; // b8
      final blackKingIndex = 62; // g1
      board[whiteKingIndex] = 'W';
      board[blackKingIndex] = 'B';
      final fen = CheckersPosition.toFen(board, whiteToMove: false);
      expect(fen, 'B:WK1:BK32');
    });
  });

  group('rotation (flipped physical <-> logical)', () {
    test('flip is an involution and moves top-left to bottom-right', () {
      final board = CheckersPosition.initialLogical();
      final physical = CheckersPosition.logicalToPhysical(board, true);
      expect(physical[1], 'w');
      expect(physical[62], 'b');
      expect(physical[0], '.');
      final back = CheckersPosition.physicalToLogical(physical, true);
      expect(back, board);
      expect(CheckersPosition.physicalToLogical(physical, false), physical);
    });

    test('flip preserves piece counts and round-trips the FEN', () {
      final board = CheckersPosition.initialLogical();
      board[1] = 'W';
      board[3] = 'B';
      final rotated = CheckersPosition.logicalToPhysical(board, true);
      expect(CheckersPosition.counts(rotated), CheckersPosition.counts(board));
      expect(rotated[62], 'W');
      expect(rotated[60], 'B');
      final restored = CheckersPosition.physicalToLogical(rotated, true);
      expect(
        CheckersPosition.toFen(restored, whiteToMove: true),
        CheckersPosition.toFen(board, whiteToMove: true),
      );
      expect(restored, board);
    });

    test('returns independent copies when not flipped', () {
      final board = CheckersPosition.initialLogical();
      final copy = CheckersPosition.logicalToPhysical(board, false);
      expect(copy[1], 'b');
      copy[1] = '.';
      expect(board[1], 'b');
    });
  });

  group('validation and metadata', () {
    test('empty board is invalid', () {
      expect(
        CheckersPosition.structurallyValid(CheckersPosition.emptyBoard()),
        isFalse,
      );
      expect(
        CheckersPosition.hasAnyPiece(CheckersPosition.emptyBoard()),
        isFalse,
      );
    });

    test('more than 12 pieces per side is invalid', () {
      final board = CheckersPosition.emptyBoard();
      for (var sq = 20; sq < 32; sq++) {
        final (row, col) = CheckersPosition.sqToRowCol(sq);
        board[row * 8 + col] = 'w';
      }
      expect(CheckersPosition.structurallyValid(board), isTrue);
      final (r13, c13) = CheckersPosition.sqToRowCol(16);
      board[r13 * 8 + c13] = 'w';
      expect(CheckersPosition.structurallyValid(board), isFalse);
      board[r13 * 8 + c13] = 'b';
      expect(CheckersPosition.structurallyValid(board), isTrue);
    });

    test('white man on rank 8 and black man on rank 1 are invalid', () {
      final whiteOnTop = List<String>.filled(64, '.');
      whiteOnTop[1] = 'w'; // b8
      expect(CheckersPosition.structurallyValid(whiteOnTop), isFalse);
      whiteOnTop[1] = 'W'; // promoted king is allowed
      expect(CheckersPosition.structurallyValid(whiteOnTop), isTrue);

      final blackOnBottom = List<String>.filled(64, '.');
      blackOnBottom[62] = 'b'; // g1
      expect(CheckersPosition.structurallyValid(blackOnBottom), isFalse);
      blackOnBottom[62] = 'B';
      expect(CheckersPosition.structurallyValid(blackOnBottom), isTrue);
    });

    test('wrong board length is rejected', () {
      expect(CheckersPosition.structurallyValid(const []), isFalse);
      expect(
        CheckersPosition.structurallyValid(List<String>.filled(63, '.')),
        isFalse,
      );
    });

    test('piece helpers', () {
      expect(CheckersPosition.isWhitePiece('w'), isTrue);
      expect(CheckersPosition.isWhitePiece('W'), isTrue);
      expect(CheckersPosition.isWhitePiece('b'), isFalse);
      expect(CheckersPosition.isBlackPiece('B'), isTrue);
      expect(CheckersPosition.isKing('W'), isTrue);
      expect(CheckersPosition.isKing('w'), isFalse);
      expect(CheckersPosition.isKing('B'), isTrue);
      expect(CheckersPosition.isPiece('.'), isFalse);
      expect(CheckersPosition.isPiece('?'), isFalse);
      expect(CheckersPosition.pieceLabel('w'), 'Белая простая');
      expect(CheckersPosition.pieceLabel('W'), 'Белая дамка');
      expect(CheckersPosition.pieceLabel('b'), 'Чёрная простая');
      expect(CheckersPosition.pieceLabel('B'), 'Чёрная дамка');
      expect(CheckersPosition.pieceLabel('.'), 'Пусто');
    });

    test('signature is the raw 64-char cell dump', () {
      final board = CheckersPosition.initialLogical();
      final sig = CheckersPosition.signature(board);
      expect(sig.length, 64);
      expect(sig, board.join());
      board[1] = 'W';
      expect(CheckersPosition.signature(board), isNot(sig));
    });
  });

  group('applyMove and offline helpers', () {
    test('applies a quiet move and clears the origin', () {
      final board = CheckersPosition.initialLogical();
      // a3 (row 5, col 0) -> b4 (row 4, col 1)
      final next = CheckersPosition.applyMove(
        board,
        from: 20,
        to: 16,
        captures: const [],
      );
      expect(next[5 * 8 + 0], '.');
      expect(next[4 * 8 + 1], 'w');
      // Original board isn't mutated.
      expect(board[5 * 8 + 0], 'w');
      expect(CheckersPosition.counts(next)['whiteMen'], 12);
      expect(CheckersPosition.counts(next)['blackMen'], 12);
    });

    test('removes captured pieces of a multi-capture series', () {
      final board = CheckersPosition.emptyBoard();
      board[CheckersPosition.sqToIndex(31)] = 'w';
      board[CheckersPosition.sqToIndex(26)] = 'b';
      board[CheckersPosition.sqToIndex(17)] = 'b';
      final next = CheckersPosition.applyMove(
        board,
        from: 31,
        to: 13,
        captures: const [26, 17],
      );
      expect(CheckersPosition.pieceAtSq(next, 31), '.');
      expect(CheckersPosition.pieceAtSq(next, 26), '.');
      expect(CheckersPosition.pieceAtSq(next, 17), '.');
      expect(CheckersPosition.pieceAtSq(next, 13), 'w');
      expect(CheckersPosition.counts(next)['blackMen'], 0);
    });

    test('promotes white and black men on the back rank or when promoted', () {
      final whiteBoard = CheckersPosition.emptyBoard();
      whiteBoard[CheckersPosition.sqToIndex(5)] = 'w'; // b8? sq 5 row1 col2 c7
      final whiteNext = CheckersPosition.applyMove(
        whiteBoard,
        from: 5,
        to: 0,
        captures: const [],
      );
      expect(CheckersPosition.pieceAtSq(whiteNext, 0), 'W');

      final blackBoard = CheckersPosition.emptyBoard();
      blackBoard[CheckersPosition.sqToIndex(26)] = 'b';
      final blackNext = CheckersPosition.applyMove(
        blackBoard,
        from: 26,
        to: 31,
        captures: const [],
      );
      expect(CheckersPosition.pieceAtSq(blackNext, 31), 'B');

      // Mid-series promotion flag converts a man even if it is not on the
      // final rank in the resulting board (series continues as a king).
      final midBoard = CheckersPosition.emptyBoard();
      midBoard[CheckersPosition.sqToIndex(5)] = 'w';
      final midNext = CheckersPosition.applyMove(
        midBoard,
        from: 5,
        to: 9,
        captures: const [],
        promoted: true,
      );
      expect(CheckersPosition.pieceAtSq(midNext, 9), 'W');
    });

    test('coordinate helpers and own-piece checks', () {
      expect(CheckersPosition.indexToSq(CheckersPosition.sqToIndex(20)), 20);
      expect(CheckersPosition.sqToIndex(20), 5 * 8 + 0);
      expect(CheckersPosition.indexToSq(0), -1); // light square
      final board = CheckersPosition.initialLogical();
      expect(CheckersPosition.pieceAtSq(board, 20), 'w');
      expect(CheckersPosition.pieceAtSq(board, 8), 'b');
      expect(CheckersPosition.pieceAtSq(board, -1), isNull);
      expect(CheckersPosition.pieceAtSq(board, 32), isNull);
      expect(CheckersPosition.isOwnPiece('w', true), isTrue);
      expect(CheckersPosition.isOwnPiece('W', true), isTrue);
      expect(CheckersPosition.isOwnPiece('b', true), isFalse);
      expect(CheckersPosition.isOwnPiece('b', false), isTrue);
      expect(CheckersPosition.isOwnPiece('B', false), isTrue);
      expect(CheckersPosition.isOwnPiece('.', false), isFalse);
    });
  });
}
