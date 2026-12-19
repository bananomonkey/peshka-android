import 'i18n/strings.dart';

/// Pure Dart helpers mirroring the native 8x8/32-square coordinate model.
///
/// Row 0 is rank 8 (top of the logical board), row 7 is rank 1. Playable
/// (dark) squares satisfy `(row + col).isOdd`, matching the Go engine.
class CheckersPosition {
  CheckersPosition._();

  static const int boardSize = 8;
  static const int squares = 32;
  static const int cells = 64;

  static bool playable(int row, int col) =>
      row >= 0 && row < 8 && col >= 0 && col < 8 && ((row + col) & 1) == 1;

  static (int, int) sqToRowCol(int sq) {
    final row = sq ~/ 4;
    var col = (sq % 4) * 2;
    if (row.isEven) col += 1;
    return (row, col);
  }

  static int rowColToSq(int row, int col) {
    if (!playable(row, col)) return -1;
    return row * 4 + col ~/ 2;
  }

  static String sqToNotation(int sq) {
    final (row, col) = sqToRowCol(sq);
    return '${String.fromCharCode('a'.codeUnitAt(0) + col)}${8 - row}';
  }

  static int? notationToSq(String notation) {
    if (notation.length != 2) return null;
    final col = notation.codeUnitAt(0) - 'a'.codeUnitAt(0);
    final rank = int.tryParse(notation[1]);
    if (rank == null) return null;
    final sq = rowColToSq(8 - rank, col);
    return sq < 0 ? null : sq;
  }

  static List<String> emptyBoard() => List<String>.filled(cells, '.');

  static List<String> initialLogical() {
    final board = emptyBoard();
    for (var row = 0; row < 3; row++) {
      for (var col = 0; col < 8; col++) {
        if (playable(row, col)) board[row * 8 + col] = 'b';
      }
    }
    for (var row = 5; row < 8; row++) {
      for (var col = 0; col < 8; col++) {
        if (playable(row, col)) board[row * 8 + col] = 'w';
      }
    }
    return board;
  }

  static bool isPlayableIndex(int index) =>
      index >= 0 && index < cells && playable(index ~/ 8, index % 8);

  static List<String> physicalToLogical(List<String> physical, bool flipped) {
    if (!flipped) return List<String>.of(physical);
    final out = emptyBoard();
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        out[(7 - r) * 8 + (7 - c)] = physical[r * 8 + c];
      }
    }
    return out;
  }

  static List<String> logicalToPhysical(List<String> logical, bool flipped) {
    if (!flipped) return List<String>.of(logical);
    final out = emptyBoard();
    for (var r = 0; r < 8; r++) {
      for (var c = 0; c < 8; c++) {
        out[(7 - r) * 8 + (7 - c)] = logical[r * 8 + c];
      }
    }
    return out;
  }

  static String signature(List<String> cells) => cells.join();

  static String toFen(List<String> logical, {required bool whiteToMove}) {
    final white = <int>[];
    final black = <int>[];
    for (var sq = 0; sq < squares; sq++) {
      final (row, col) = sqToRowCol(sq);
      final code = logical[row * 8 + col];
      if (code == 'w') white.add(sq + 1);
      if (code == 'W') {
        white.add(-(sq + 1)); // encoded marker for king, expanded below
      }
      if (code == 'b') black.add(sq + 1);
      if (code == 'B') black.add(-(sq + 1));
    }
    String format(List<int> list) =>
        list.map((value) => value > 0 ? '$value' : 'K${-value}').join(',');
    return '${whiteToMove ? 'W' : 'B'}:W${format(white)}:B${format(black)}';
  }

  /// Parses a PDN FEN such as `W:W1,K5:B7,12` into a logical board and turn.
  /// Returns null when the string is malformed.
  static ({List<String> cells, String turn})? fromFen(String fen) {
    final parts = fen.trim().split(':');
    if (parts.length != 3) return null;
    final turn = switch (parts[0].toUpperCase()) {
      'W' => 'white',
      'B' => 'black',
      _ => null,
    };
    if (turn == null) return null;
    final board = emptyBoard();
    var white = 0;
    var black = 0;

    bool place(String side, String list) {
      final label = side.toUpperCase();
      if (!list.startsWith(label)) return false;
      final body = list.substring(1);
      if (body.isEmpty) return true;
      for (final raw in body.split(',')) {
        final token = raw.trim().toUpperCase();
        if (token.isEmpty) continue;
        final isKing = token.startsWith('K');
        final number = int.tryParse(isKing ? token.substring(1) : token);
        if (number == null || number < 1 || number > squares) return false;
        final sq = number - 1;
        final (row, col) = sqToRowCol(sq);
        final code = switch ((side.toUpperCase(), isKing)) {
          ('W', false) => 'w',
          ('W', true) => 'W',
          ('B', false) => 'b',
          _ => 'B',
        };
        board[row * 8 + col] = code;
        if (side.toUpperCase() == 'W') {
          white++;
        } else {
          black++;
        }
      }
      return true;
    }

    if (!place('W', parts[1]) || !place('B', parts[2])) return null;
    if (white > 12 || black > 12 || white + black == 0) return null;
    return (cells: board, turn: turn);
  }

  static bool isWhitePiece(String code) => code == 'w' || code == 'W';
  static bool isBlackPiece(String code) => code == 'b' || code == 'B';
  static bool isKing(String code) => code == 'W' || code == 'B';
  static bool isPiece(String code) =>
      code == 'w' || code == 'W' || code == 'b' || code == 'B';

  static bool hasAnyPiece(List<String> cells) => cells.any(isPiece);

  static String pieceLabel(String code, [AppStrings strings = AppStrings.ru]) =>
      switch (code) {
        'w' => strings.pieceWhiteMan,
        'W' => strings.pieceWhiteKing,
        'b' => strings.pieceBlackMan,
        'B' => strings.pieceBlackKing,
        _ => strings.pieceEmpty,
      };

  static String pieceSymbol(String code) => switch (code) {
    'w' => '○',
    'W' => '♔',
    'b' => '●',
    'B' => '♚',
    _ => '·',
  };

  static Map<String, int> counts(List<String> cells) {
    var whiteMen = 0, whiteKings = 0, blackMen = 0, blackKings = 0;
    for (final code in cells) {
      switch (code) {
        case 'w':
          whiteMen++;
        case 'W':
          whiteKings++;
        case 'b':
          blackMen++;
        case 'B':
          blackKings++;
      }
    }
    return {
      'whiteMen': whiteMen,
      'whiteKings': whiteKings,
      'blackMen': blackMen,
      'blackKings': blackKings,
    };
  }

  static String? pieceAtSq(List<String> logical, int sq) {
    if (sq < 0 || sq >= squares) return null;
    final (row, col) = sqToRowCol(sq);
    return logical[row * 8 + col];
  }

  static int sqToIndex(int sq) {
    final (row, col) = sqToRowCol(sq);
    return row * 8 + col;
  }

  static int indexToSq(int index) => rowColToSq(index ~/ 8, index % 8);

  static bool isOwnPiece(String code, bool white) =>
      white ? isWhitePiece(code) : isBlackPiece(code);

  /// Applies an engine move (including a full capture series) to a logical
  /// 64-cell board, mirroring native PositionModel.applyEngineMove.
  static List<String> applyMove(
    List<String> logical, {
    required int from,
    required int to,
    required List<int> captures,
    bool promoted = false,
  }) {
    final out = List<String>.of(logical);
    final (fr, fc) = sqToRowCol(from);
    final (tr, tc) = sqToRowCol(to);
    final moving = out[fr * 8 + fc];
    out[fr * 8 + fc] = '.';
    for (final cap in captures) {
      final (cr, cc) = sqToRowCol(cap);
      out[cr * 8 + cc] = '.';
    }
    var placed = moving;
    if (promoted && (moving == 'w' || moving == 'b')) {
      placed = moving == 'w' ? 'W' : 'B';
    }
    if (placed == 'w' && tr == 0) placed = 'W';
    if (placed == 'b' && tr == 7) placed = 'B';
    out[tr * 8 + tc] = placed;
    return out;
  }

  /// Structural validation used by the manual editor before calling native.
  /// The native controller remains the authoritative validator.
  static bool structurallyValid(List<String> logical) {
    if (logical.length != cells) return false;
    final c = counts(logical);
    final white = c['whiteMen']! + c['whiteKings']!;
    final black = c['blackMen']! + c['blackKings']!;
    if (white > 12 || black > 12 || white + black == 0) return false;
    for (var sq = 0; sq < squares; sq++) {
      final (row, col) = sqToRowCol(sq);
      final code = logical[row * 8 + col];
      if (code == 'w' && row == 0) return false;
      if (code == 'b' && row == 7) return false;
    }
    return true;
  }
}
