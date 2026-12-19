/// Minimal PDN (Portable Draughts Notation) reader and writer used by the
/// offline game. It keeps the original move tokens and headers so a game can
/// be exported and imported without losing information.
class PdnGame {
  const PdnGame({
    required this.headers,
    required this.moves,
    this.fen,
    this.result,
  });

  final Map<String, String> headers;
  final String? fen;
  final List<String> moves;
  final String? result;
}

final RegExp _headerRe = RegExp(
  r'^\s*\[([A-Za-z0-9_]+)\s+"([^"]*)"\]\s*$',
  multiLine: true,
);

final RegExp _commentRe = RegExp(r'\{[^}]*\}');
final RegExp _lineCommentRe = RegExp(r';[^\n]*');
final RegExp _moveNumberRe = RegExp(r'^\d+\.(?:\.\.\.)?$|^\d+\.\.\.$');
final RegExp _resultRe = RegExp(r'^(?:1-0|0-1|1/2-1/2|\*)$');

/// Parses a PDN string. Returns null when there is neither a FEN header nor a
/// move token.
PdnGame? parsePdn(String input) {
  final headers = <String, String>{};
  final text = input.replaceAll('\r\n', '\n').replaceAll('\r', '\n');

  for (final match in _headerRe.allMatches(text)) {
    final key = match.group(1)!;
    final value = match.group(2)!.trim();
    headers[key.toLowerCase()] = value;
  }

  var body = text.replaceAll(_headerRe, ' ');
  body = body.replaceAll(_commentRe, ' ');
  body = body.replaceAll(_lineCommentRe, ' ');

  final moves = <String>[];
  String? result;
  for (final rawToken in body.split(RegExp(r'\s+'))) {
    var token = rawToken.trim();
    if (token.isEmpty) continue;
    if (_resultRe.hasMatch(token)) {
      result = token;
      continue;
    }
    if (_moveNumberRe.hasMatch(token)) continue;
    // Strip common annotation suffixes.
    token = token.replaceAll(RegExp(r'[!?]+$'), '');
    if (token.isEmpty) continue;
    if (_resultRe.hasMatch(token)) {
      result = token;
      continue;
    }
    // Keep only move-like tokens (square separators or a valid path).
    if (!token.contains('-') && !token.contains(':') && !token.contains('x')) {
      continue;
    }
    moves.add(token);
  }

  final fen = headers['fen'];
  if ((fen == null || fen.isEmpty) && moves.isEmpty) return null;
  return PdnGame(
    headers: headers,
    fen: (fen == null || fen.isEmpty) ? null : fen,
    moves: List.unmodifiable(moves),
    result: result ?? headers['result'],
  );
}

/// Normalizes a PDN/engine move token for comparison.
String normalizeMoveToken(String token) => token
    .toLowerCase()
    .replaceAll(RegExp(r'\s+'), '')
    .replaceAll(RegExp(r'[!?]+$'), '')
    .replaceAll('x', ':');

/// Splits a move token such as `c3:e5:g7` or `c3-e5` into square names.
List<String> moveTokenSquares(String token) {
  final cleaned = token
      .toLowerCase()
      .replaceAll(RegExp(r'[!?]+$'), '')
      .replaceAll(RegExp(r'\s+'), '');
  final parts = cleaned.split(RegExp(r'[-:x]'));
  final squares = <String>[];
  for (final part in parts) {
    if (RegExp(r'^[a-h][1-8]$').hasMatch(part)) squares.add(part);
  }
  return squares;
}

/// Returns the PDN result token for the given game result.
String pdnResultFor(String? result) => switch (result) {
  'white' => '1-0',
  'black' => '0-1',
  'draw' => '1/2-1/2',
  _ => '*',
};

/// Builds a PDN document from game headers and move records.
String buildPdn({
  required Map<String, String> headers,
  required List<({String mover, String notation})> moves,
  required String startTurn,
  required String? result,
}) {
  final buffer = StringBuffer();
  headers.forEach((key, value) => buffer.writeln('[$key "$value"]'));
  buffer.writeln();

  var moveNumber = 1;
  var blackPending = false;
  final tokens = <String>[];
  for (final move in moves) {
    if (move.mover == 'white') {
      tokens.add('$moveNumber. ${move.notation}');
      blackPending = true;
    } else if (blackPending) {
      tokens.add(move.notation);
      moveNumber++;
      blackPending = false;
    } else {
      tokens.add('$moveNumber. ... ${move.notation}');
      moveNumber++;
    }
  }
  tokens.add(pdnResultFor(result));
  buffer.writeln(tokens.join(' '));
  return buffer.toString();
}
