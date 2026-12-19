import 'dart:convert';

import 'package:checkers_ai/checkers_position.dart';
import 'package:checkers_ai/models.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_bridge.dart';

void main() {
  group('AnalysisState.initial', () {
    test('is stopped, empty and safe to render', () {
      final state = AnalysisState.initial();
      expect(state.active, isFalse);
      expect(state.statusText, 'statusStopped');
      expect(state.captureStatus, 'statusCaptureStopped');
      expect(state.turn, 'unknown');
      expect(state.needsManualTurn, isFalse);
      expect(state.engineStatus, 'idle');
      expect(state.recommendation, isNull);
      expect(state.legalMoves, isEmpty);
      expect(state.history, isEmpty);
      expect(state.physicalCells.length, 64);
      expect(state.physicalCells.every((c) => c == '?'), isTrue);
      expect(state.cellConfidence.length, 64);
      expect(state.hasRecognizedPosition, isFalse);
      expect(state.resolvedLogicalCells.length, 64);
      expect(CheckersPosition.hasAnyPiece(state.resolvedLogicalCells), isFalse);
      expect(state.settings.side, SideSetting.auto);
      expect(state.settings.fps, 3);
      expect(state.settings.depth, 12);
      expect(state.settings.timeMs, 2500);
      expect(state.settings.arrowColor, 0xFFFFB300);
      expect(state.settings.arrowThickness, 6);
      expect(state.settings.arrowAlpha, closeTo(0.88, 1e-9));
      expect(state.settings.language, 'ru');
      expect(state.settings.autoPlay, isFalse);
      expect(state.accessibilityReady, isFalse);
      expect(state.hintHidden, isFalse);
    });

    test('empty native JSON parses with defaults', () {
      final state = AnalysisState.fromNativeJson('{}');
      expect(state.active, isFalse);
      expect(state.physicalCells.length, 64);
      expect(state.physicalCells.every((c) => c == '?'), isTrue);
      expect(state.cellConfidence.length, 64);
      expect(state.logicalCells, isNull);
      expect(state.recommendation, isNull);
      expect(state.settings.side, SideSetting.auto);
      expect(state.hasRecognizedPosition, isFalse);
    });

    test('malformed JSON throws FormatException', () {
      expect(
        () => AnalysisState.fromNativeJson('not json'),
        throwsFormatException,
      );
      expect(() => AnalysisState.fromNativeJson('[]'), throwsFormatException);
    });
  });

  group('native state parsing', () {
    final logical = CheckersPosition.initialLogical();
    final fen = CheckersPosition.toFen(logical, whiteToMove: true);

    String rawState() => nativeStateJson(
      active: true,
      captureStatus: 'Захват активен',
      boardFound: true,
      detectionScore: 0.87,
      recognitionStatus: 'stable',
      statusText: 'Анализ активен',
      error: null,
      turn: 'black',
      needsManualTurn: false,
      hintHidden: true,
      userSide: 'auto',
      resolvedUserSide: 'black',
      flipped: true,
      confidence: 0.91,
      engineStatus: 'ready',
      recommendation: recommendationJson(
        notation: 'a3-c5',
        display: 'a3-c5',
        from: 20,
        to: 12,
        path: [20, 12],
        pathNames: ['a3', 'c5'],
        captures: [5],
        promoted: true,
        score: -35,
        scorePawns: -0.35,
        depth: 14,
        nodes: 123456,
        elapsedMs: 2100,
        completed: false,
        signature: 'sig-1',
        sideToMove: 'black',
        mate: false,
      ),
      legalMoves: [
        {
          'notation': 'a3-c5',
          'from': 20,
          'to': 12,
          'path': [20, 12],
        },
        {
          'notation': 'a3-b4',
          'from': 20,
          'to': 21,
          'path': [20, 21],
        },
      ],
      depth: 14,
      score: -35,
      nodes: 123456,
      searchElapsedMs: 2100,
      timings: {
        'captureMs': 12,
        'visionMs': 7,
        'engineMs': 2100,
        'overlayMs': 4,
      },
      settings: {
        'side': 'black',
        'fps': 4,
        'depth': 16,
        'timeMs': 4000,
        'autoPlay': true,
        'showPanel': false,
        'showArrow': true,
        'arrowColor': 0xFF4FC3F7.toSigned(32),
        'arrowThickness': 9.0,
        'arrowAlpha': 0.7,
      },
      logicalCells: logical,
      logicalFen: fen,
      captureWidth: 720,
      captureHeight: 1600,
      accessibilityReady: true,
      history: [
        {
          'time': 1700000000000,
          'signature': 'sig-1',
          'fen': fen,
          'turn': 'black',
          'pieces': 24,
          'confidence': 0.91,
          'transitionOk': true,
          'move': 'e7 → d6',
          'movePath': [9, 6],
        },
      ],
      positionKey: 'sig-1',
    );

    test('parses every field of a realistic native payload', () {
      final state = AnalysisState.fromNativeJson(rawState());
      expect(state.active, isTrue);
      expect(state.captureStatus, 'Захват активен');
      expect(state.boardFound, isTrue);
      expect(state.board!.left, 90.0);
      expect(state.board!.top, 420.0);
      expect(state.board!.size, 900.0);
      expect(state.detectionScore, 0.87);
      expect(state.recognitionStatus, 'stable');
      expect(state.statusText, 'Анализ активен');
      expect(state.error, isNull);
      expect(state.turn, 'black');
      expect(state.needsManualTurn, isFalse);
      expect(state.hintHidden, isTrue);
      expect(state.userSide, 'auto');
      expect(state.resolvedUserSide, 'black');
      expect(state.flipped, isTrue);
      expect(state.confidence, 0.91);
      expect(state.engineStatus, 'ready');
      expect(state.depth, 14);
      expect(state.score, -35);
      expect(state.nodes, 123456);
      expect(state.searchElapsedMs, 2100);
      expect(state.timings.captureMs, 12);
      expect(state.timings.visionMs, 7);
      expect(state.timings.engineMs, 2100);
      expect(state.timings.overlayMs, 4);
      expect(state.captureWidth, 720);
      expect(state.captureHeight, 1600);
      expect(state.logicalFen, fen);
      expect(state.logicalCells, logical);
      expect(state.positionKey, 'sig-1');
      expect(state.cellConfidence[1], 0.92);
      expect(state.cellConfidence[0], 0.0);
      expect(state.resolvedLogicalCells, logical);
      expect(state.hasRecognizedPosition, isTrue);

      final rec = state.recommendation!;
      expect(rec.notation, 'a3-c5');
      expect(rec.display, 'a3-c5');
      expect(rec.from, 20);
      expect(rec.to, 12);
      expect(rec.path, [20, 12]);
      expect(rec.pathNames, ['a3', 'c5']);
      expect(rec.captures, [5]);
      expect(rec.promoted, isTrue);
      expect(rec.score, -35);
      expect(rec.scorePawns, closeTo(-0.35, 1e-9));
      expect(rec.depth, 14);
      expect(rec.nodes, 123456);
      expect(rec.elapsedMs, 2100);
      expect(rec.completed, isFalse);
      expect(rec.signature, 'sig-1');
      expect(rec.sideToMove, 'black');
      expect(rec.mate, isFalse);
      expect(rec.formattedScore, '-0.35');

      expect(state.legalMoves.length, 2);
      expect(state.legalMoves.first.notation, 'a3-c5');
      expect(state.legalMoves.first.path, [20, 12]);
      expect(state.legalMoves.last.notation, 'a3-b4');

      expect(state.history.length, 1);
      final entry = state.history.first;
      expect(entry.time, 1700000000000);
      expect(entry.signature, 'sig-1');
      expect(entry.fen, fen);
      expect(entry.turn, 'black');
      expect(entry.pieces, 24);
      expect(entry.confidence, 0.91);
      expect(entry.transitionOk, isTrue);
      expect(entry.move, 'e7 → d6');
      expect(entry.movePath, [9, 6]);

      expect(state.settings.side, SideSetting.black);
      expect(state.settings.fps, 4);
      expect(state.settings.depth, 16);
      expect(state.settings.timeMs, 4000);
      expect(state.settings.autoPlay, isTrue);
      expect(state.accessibilityReady, isTrue);
      expect(state.settings.showPanel, isFalse);
      expect(state.settings.showArrow, isTrue);
      expect(state.settings.arrowColor, 0xFF4FC3F7);
      expect(state.settings.arrowThickness, 9.0);
      expect(state.settings.arrowAlpha, closeTo(0.7, 1e-9));
      expect(state.settings.language, 'ru');
    });

    test('physicalCells derived from logicalCells respect flipped flag', () {
      final state = AnalysisState.fromNativeJson(rawState());
      final expectedPhysical = CheckersPosition.logicalToPhysical(
        logical,
        true,
      );
      expect(state.physicalCells, expectedPhysical);
    });

    test('wrong cell array lengths are normalised safely', () {
      final raw = jsonDecode(rawState()) as Map<String, dynamic>;
      raw['physicalCells'] = ['w', 'b'];
      raw['logicalCells'] = List<String>.filled(10, 'w');
      raw['cellConfidence'] = [1, 2];
      raw['legalMoves'] = 'oops';
      raw['history'] = {'not': 'a list'};
      raw['recommendation'] = 'oops';
      final state = AnalysisState.fromNativeJson(jsonEncode(raw));
      expect(state.physicalCells.length, 64);
      expect(state.physicalCells.every((c) => c == '?'), isTrue);
      expect(state.logicalCells, isNull);
      expect(state.cellConfidence.length, 64);
      expect(state.legalMoves, isEmpty);
      expect(state.history, isEmpty);
      expect(state.recommendation, isNull);
      expect(state.hasRecognizedPosition, isFalse);
    });

    test(
      'resolvedLogicalCells flips raw physical cells when logical missing',
      () {
        final physical = CheckersPosition.logicalToPhysical(logical, true);
        final state = AnalysisState.fromNativeJson(
          jsonEncode({'physicalCells': physical, 'flipped': true}),
        );
        expect(state.logicalCells, isNull);
        expect(state.resolvedLogicalCells, logical);
        expect(state.hasRecognizedPosition, isTrue);
      },
    );

    test('copyWith keeps notice, noticeSeq and unrelated fields', () {
      final base = AnalysisState.fromNativeJson(rawState());
      final updated = base.copyWith(
        notice: 'Привет',
        noticeSeq: 3,
        settings: base.settings.copyWith(fps: 2),
      );
      expect(updated.notice, 'Привет');
      expect(updated.noticeSeq, 3);
      expect(updated.settings.fps, 2);
      expect(updated.settings.depth, 16);
      expect(updated.active, isTrue);
      expect(updated.logicalCells, base.logicalCells);
      final cleared = updated.copyWith(settings: base.settings);
      expect(cleared.notice, 'Привет');
    });
  });

  group('AnalysisSettings', () {
    test('fromJson clamps out-of-range values', () {
      final settings = AnalysisSettings.fromJson(const {
        'side': 'weird',
        'fps': 99,
        'depth': 0,
        'timeMs': 10,
        'arrowThickness': 99,
        'arrowAlpha': 0,
        'language': 'en',
      });
      expect(settings.side, SideSetting.auto);
      expect(settings.fps, 5);
      expect(settings.depth, 1);
      expect(settings.timeMs, 200);
      expect(settings.arrowThickness, 16.0);
      expect(settings.arrowAlpha, 0.15);
      expect(settings.language, 'en');
    });

    test('fromJson accepts valid side and language values', () {
      final settings = AnalysisSettings.fromJson(const {
        'side': 'white',
        'fps': 4,
        'depth': 20,
        'timeMs': 5000,
        'arrowColor': 0xFFFF6B6B,
        'language': 'tr',
      });
      expect(settings.side, SideSetting.white);
      expect(settings.fps, 4);
      expect(settings.depth, 20);
      expect(settings.timeMs, 5000);
      expect(settings.arrowColor, 0xFFFF6B6B);
      expect(settings.language, 'tr');
    });

    test('applyPatch updates selected values and clamps ranges', () {
      const base = AnalysisSettings();
      final next = base.applyPatch({
        'side': 'black',
        'fps': 100,
        'depth': 50,
        'timeMs': 99999,
        'autoPlay': true,
        'showPanel': false,
        'showArrow': false,
        'arrowColor': 0xFF69F0AE,
        'arrowThickness': 1,
        'arrowAlpha': 2.0,
        'language': 'es',
        'unknown': 'ignored',
      });
      expect(next.side, SideSetting.black);
      expect(next.fps, 5);
      expect(next.depth, 30);
      expect(next.timeMs, 10000);
      expect(next.autoPlay, isTrue);
      expect(next.showPanel, isFalse);
      expect(next.showArrow, isFalse);
      expect(next.arrowColor, 0xFF69F0AE);
      expect(next.arrowThickness, 2.0);
      expect(next.arrowAlpha, 1.0);
      expect(next.language, 'es');
    });

    test('applyPatch leaves unrelated values untouched', () {
      const base = AnalysisSettings(language: 'fr');
      expect(base.applyPatch({'depth': 8}).language, 'fr');
      final cleared = base.applyPatch({'language': 'pt'});
      expect(cleared.language, 'pt');
    });

    test('transparency is 1 - alpha and stays in 0..1', () {
      const settings = AnalysisSettings(arrowAlpha: 0.88);
      expect(settings.transparency, closeTo(0.12, 1e-9));
      const opaque = AnalysisSettings(arrowAlpha: 1.0);
      expect(opaque.transparency, 0.0);
    });

    test('toNativePatch serialises signed 32-bit color and language', () {
      const settings = AnalysisSettings(
        side: SideSetting.black,
        arrowColor: 0xFFFFB300,
        language: 'de',
      );
      final patch = settings.toNativePatch();
      final decoded = jsonDecode(jsonEncode(patch)) as Map<String, dynamic>;
      expect(decoded['side'], 'black');
      expect(decoded['autoPlay'], isFalse);
      const enabled = AnalysisSettings(autoPlay: true);
      expect(enabled.toNativePatch()['autoPlay'], isTrue);
      expect(decoded['arrowColor'], 0xFFFFB300.toSigned(32));
      expect(decoded['language'], 'de');
      expect(const AnalysisSettings().toNativePatch()['language'], 'ru');
    });
  });

  group('MoveRecommendation', () {
    test('falls back to derived display and path when fields are missing', () {
      final rec = MoveRecommendation.fromJson(const {
        'from': 20,
        'to': 12,
        'score': 150,
      });
      expect(rec.path, [20, 12]);
      expect(rec.display, 'a3 → a5');
      expect(rec.pathNames, ['a3', 'a5']);
      expect(rec.scorePawns, closeTo(1.5, 1e-9));
      expect(rec.completed, isTrue);
      expect(rec.mate, isFalse);
      expect(rec.formattedScore, '+1.50');
    });

    test('empty display derives from explicit pathNames', () {
      final rec = MoveRecommendation.fromJson(const {
        'path': [4, 12],
        'pathNames': ['a7', 'a5'],
        'scorePawns': -0.5,
      });
      expect(rec.display, 'a7 → a5');
      expect(rec.formattedScore, '-0.50');
    });

    test('mate flag uses explicit value, else large score', () {
      final explicit = MoveRecommendation.fromJson(const {
        'mate': true,
        'scorePawns': 3.0,
      });
      expect(explicit.mate, isTrue);
      expect(explicit.formattedScore, '#');
      final huge = MoveRecommendation.fromJson(const {'score': -100000});
      expect(huge.mate, isTrue);
      expect(huge.formattedScore, '#');
    });

    test('zero score is unsigned', () {
      final rec = MoveRecommendation.fromJson(const {'scorePawns': 0.0});
      expect(rec.formattedScore, '0.00');
    });
  });

  group('side parsing', () {
    test('SideSetting.parse maps wire values and defaults to auto', () {
      expect(SideSetting.parse('auto'), SideSetting.auto);
      expect(SideSetting.parse('white'), SideSetting.white);
      expect(SideSetting.parse('black'), SideSetting.black);
      expect(SideSetting.parse('nonsense'), SideSetting.auto);
      expect(SideSetting.parse(null), SideSetting.auto);
      expect(SideSetting.white.wire, 'white');
    });
  });

  group('offline models', () {
    test('OfflineMove parses and falls back to from/to path and notation', () {
      final move = OfflineMove.fromJson(const {
        'notation': 'c3-d4',
        'from': 20,
        'to': 16,
        'path': [20, 16],
        'captures': <int>[],
        'promoted': false,
      });
      expect(move.notation, 'c3-d4');
      expect(move.from, 20);
      expect(move.to, 16);
      expect(move.path, [20, 16]);
      expect(move.captures, isEmpty);
      expect(move.promoted, isFalse);
      expect(move.display, 'c3-d4');

      final noPath = OfflineMove.fromJson(const {'from': 20, 'to': 16});
      expect(noPath.path, [20, 16]);
      expect(noPath.display, 'a3 → b4');
    });

    test('OfflineBotResult handles success and engine errors', () {
      final ok = OfflineBotResult.fromJson(const {
        'ok': true,
        'from': 8,
        'to': 12,
        'notation': 'b6-a5',
        'path': [8, 12],
        'captures': [20],
        'promoted': true,
        'score': 42,
        'depth': 12,
        'nodes': 1234,
        'elapsedMs': 350,
      });
      expect(ok.ok, isTrue);
      expect(ok.error, isNull);
      expect(ok.move!.notation, 'b6-a5');
      expect(ok.move!.captures, [20]);
      expect(ok.move!.promoted, isTrue);
      expect(ok.score, 42);
      expect(ok.depth, 12);
      expect(ok.nodes, 1234);
      expect(ok.elapsedMs, 350);

      final fail = OfflineBotResult.fromJson(const {
        'ok': false,
        'error': 'нет хода',
      });
      expect(fail.ok, isFalse);
      expect(fail.move, isNull);
      expect(fail.error, 'нет хода');

      final empty = OfflineBotResult.fromJson(const {});
      expect(empty.ok, isFalse);
      expect(empty.error, isNull);
    });
  });
}
