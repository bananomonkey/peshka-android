import 'dart:convert';

import 'package:checkers_ai/checkers_position.dart';
import 'package:checkers_ai/main.dart';
import 'package:checkers_ai/screens/analysis_screen.dart';
import 'package:checkers_ai/screens/offline_screen.dart';
import 'package:checkers_ai/screens/settings_screen.dart';
import 'package:checkers_ai/widgets/board_view.dart';
import 'package:checkers_ai/state/analysis_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_bridge.dart';

void usePhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<FakeAnalysisBridge> pumpApp(
  WidgetTester tester, {
  FakeAnalysisBridge? bridge,
}) async {
  final b = bridge ?? FakeAnalysisBridge();
  addTearDown(b.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [analysisBridgeProvider.overrideWithValue(b)],
      child: const CheckersAiApp(),
    ),
  );
  await tester.pumpAndSettle();
  return b;
}

Future<void> scrollTo(WidgetTester tester, Finder target) async {
  final scrollables = find.byType(Scrollable);
  final down = scrollables.evaluate().isEmpty
      ? scrollables
      : find.byWidget(
          scrollables
              .evaluate()
              .firstWhere(
                (e) =>
                    (e.widget as Scrollable).axisDirection ==
                    AxisDirection.down,
              )
              .widget,
        );
  await tester.scrollUntilVisible(target, 280, scrollable: down);
  await tester.pump();
}

Future<void> tapA3(WidgetTester tester) async {
  final rect = tester.getRect(find.byType(BoardView));
  final cell = rect.width / 8;
  await tester.tapAt(rect.topLeft + Offset(cell * 0.5, cell * 5.5));
  await tester.pump();
}

Finder inAnalysis(Finder finder) =>
    find.descendant(of: find.byType(AnalysisScreen), matching: finder);

Finder inSettings(Finder finder) =>
    find.descendant(of: find.byType(SettingsScreen), matching: finder);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('renders analysis tab, starts analysis and switches tabs', (
    tester,
  ) async {
    usePhoneViewport(tester);
    final bridge = await pumpApp(tester);

    expect(find.text('Анализ'), findsWidgets);
    expect(inAnalysis(find.text('Начать анализ')), findsOneWidget);
    expect(inAnalysis(find.text('Анализ остановлен')), findsWidgets);
    expect(inAnalysis(find.text('Остановить')), findsOneWidget);

    await tester.tap(inAnalysis(find.text('Начать анализ')));
    await tester.pump();
    expect(bridge.calls, contains('startAnalysis'));

    await tester.tap(find.byIcon(Icons.tune_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Ваша сторона'), findsOneWidget);
    expect(find.text('Плавающие окна'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.analytics_outlined));
    await tester.pumpAndSettle();
    expect(inAnalysis(find.text('Начать анализ')), findsOneWidget);
  });

  testWidgets('swipe gestures switch tabs and keep pages alive', (
    tester,
  ) async {
    usePhoneViewport(tester);
    await pumpApp(tester);

    Finder title(String text) =>
        find.descendant(of: find.byType(AppBar), matching: find.text(text));

    // Swipe left: Анализ -> Игра. Fling from a neutral spot so horizontal
    // drags on sliders/segmented controls inside a page do not compete.
    Future<void> flingLeft() async {
      await tester.flingFrom(
        const Offset(215, 300),
        const Offset(-380, 0),
        1000,
      );
      await tester.pumpAndSettle();
    }

    await flingLeft();
    expect(title('Игра'), findsOneWidget);
    expect(find.byType(OfflineScreen), findsOneWidget);
    expect(find.text('Новая партия'), findsOneWidget);

    // Two more swipes: Настройки.
    await flingLeft();
    expect(title('Настройки'), findsOneWidget);
    expect(inSettings(find.text('Ваша сторона')), findsOneWidget);
    expect(find.text('Автоигра ботом'), findsOneWidget);

    // Swipe right all the way back to analysis.
    await tester.flingFrom(const Offset(215, 300), const Offset(380, 0), 1000);
    await tester.pumpAndSettle();
    await tester.flingFrom(const Offset(215, 300), const Offset(380, 0), 1000);
    await tester.pumpAndSettle();
    expect(title('Анализ'), findsOneWidget);
    expect(inAnalysis(find.text('Начать анализ')), findsOneWidget);
  });

  testWidgets(
    'shows recommendation card and engine metrics from native state',
    (tester) async {
      usePhoneViewport(tester);
      final bridge = await pumpApp(tester);
      final logical = CheckersPosition.initialLogical();
      final fen = CheckersPosition.toFen(logical, whiteToMove: true);

      bridge.emitState(
        nativeStateJson(
          active: true,
          turn: 'white',
          boardFound: true,
          detectionScore: 0.9,
          recognitionStatus: 'stable',
          statusText: 'Анализ активен',
          flipped: false,
          confidence: 0.91,
          engineStatus: 'ready',
          recommendation: recommendationJson(
            notation: 'c3-d4',
            display: 'c3-d4',
            captures: [5, 6],
            promoted: true,
            scorePawns: 0.25,
            depth: 10,
            nodes: 45000,
            elapsedMs: 830,
            completed: true,
          ),
          depth: 10,
          score: 25,
          nodes: 45000,
          searchElapsedMs: 830,
          logicalCells: logical,
          logicalFen: fen,
          positionKey: 'sig-1',
        ),
      );
      await tester.pumpAndSettle();

      expect(inAnalysis(find.text('c3-d4')), findsOneWidget);
      expect(inAnalysis(find.text('Взятие: 2')), findsOneWidget);
      expect(inAnalysis(find.text('Превращение в дамку')), findsOneWidget);
      expect(inAnalysis(find.text('+0.25')), findsOneWidget);
      expect(inAnalysis(find.text('45.0k')), findsOneWidget);
      expect(inAnalysis(find.text('830 мс')), findsOneWidget);
      expect(inAnalysis(find.text('Глубина')), findsOneWidget);
      expect(inAnalysis(find.text('10')), findsOneWidget);
      expect(inAnalysis(find.text('Очередь хода: Белые')), findsOneWidget);
      expect(
        inAnalysis(find.text('Уверенность распознавания: 91%')),
        findsOneWidget,
      );

      await tester.tap(inAnalysis(find.text('Остановить')));
      await tester.pump();
      expect(bridge.calls, contains('stopAnalysis'));
    },
  );

  testWidgets(
    'permission events surface notices and browser opens draughts.io',
    (tester) async {
      usePhoneViewport(tester);
      final bridge = await pumpApp(tester);

      await scrollTo(tester, find.text('Открыть draughts.io'));
      await tester.tap(find.text('Открыть draughts.io'));
      await tester.pump();
      expect(bridge.urls, ['https://draughts.io/']);

      bridge.emitPermission({'event': 'capture_denied'});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        find.text('Доступ к захвату экрана не предоставлен'),
        findsOneWidget,
      );

      bridge.emitPermission({'event': 'overlay_denied'});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        find.text(
          'Без разрешения «Поверх других окон» плавающее окно недоступно',
        ),
        findsOneWidget,
      );

      bridge.emitPermission({'event': 'service_error'});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Не удалось запустить сервис анализа'), findsOneWidget);

      bridge.emitPermission({'event': 'started'});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Запуск анализа…'), findsOneWidget);
    },
  );

  testWidgets('settings changes are optimistic and sent to native layer', (
    tester,
  ) async {
    usePhoneViewport(tester);
    final bridge = await pumpApp(tester);

    await tester.tap(find.byIcon(Icons.tune_outlined));
    await tester.pumpAndSettle();

    await tester.tap(inSettings(find.text('Чёрные')));
    await tester.pump();
    expect(bridge.lastSettingsPatch?['side'], 'black');

    await tester.tap(inSettings(find.text('Мини-окно со статусом и ходом')));
    await tester.pump();
    expect(bridge.lastSettingsPatch?['showPanel'], false);
    final panelTile = tester.widget<SwitchListTile>(
      find.widgetWithText(SwitchListTile, 'Мини-окно со статусом и ходом'),
    );
    expect(panelTile.value, isFalse);

    await scrollTo(tester, inSettings(find.text('Язык')));
    await tester.tap(inSettings(find.text('English')));
    await tester.pump();
    expect(bridge.lastSettingsPatch?['language'], 'en');
  });

  testWidgets('manual turn override calls native', (tester) async {
    usePhoneViewport(tester);
    final bridge = FakeAnalysisBridge(
      initialState: nativeStateJson(
        active: true,
        turn: 'unknown',
        needsManualTurn: true,
        recognitionStatus: 'uncertain',
        statusText: 'Ожидание хода...',
        captureStatus: 'Захват активен',
      ),
    );
    await pumpApp(tester, bridge: bridge);

    expect(
      inAnalysis(find.text('Не удалось автоматически определить очередь хода')),
      findsOneWidget,
    );
    await tester.tap(inAnalysis(find.text('Ходят белые')));
    await tester.pump();
    expect(bridge.turnOverrides, ['white']);
  });

  testWidgets('narrow 360dp phone renders all tabs without exceptions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final logical = CheckersPosition.initialLogical();
    final bridge = FakeAnalysisBridge(
      initialState: nativeStateJson(
        active: true,
        turn: 'white',
        boardFound: true,
        recognitionStatus: 'stable',
        statusText: 'Анализ активен',
        confidence: 0.91,
        engineStatus: 'ready',
        depth: 10,
        score: 25,
        nodes: 45000,
        searchElapsedMs: 830,
        recommendation: recommendationJson(
          notation: 'c3-d4',
          display: 'c3-d4',
          depth: 10,
          nodes: 45000,
          elapsedMs: 830,
          completed: true,
        ),
        legalMoves: [
          {
            'notation': 'c3-d4',
            'from': 21,
            'to': 17,
            'path': [21, 17],
          },
          {
            'notation': 'c3-b4',
            'from': 21,
            'to': 22,
            'path': [21, 22],
          },
        ],
        logicalCells: logical,
        logicalFen: CheckersPosition.toFen(logical, whiteToMove: true),
        positionKey: 'sig-1',
      ),
    );
    await pumpApp(tester, bridge: bridge);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.tune_outlined));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await scrollTo(tester, inSettings(find.text('Язык')));
    expect(tester.takeException(), isNull);
    await scrollTo(tester, inSettings(find.text('Стрелка')));
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.sports_esports_outlined));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await scrollTo(tester, find.text('Новая партия'));
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.analytics_outlined));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('status card avoids duplicated stopped/active badges', (
    tester,
  ) async {
    usePhoneViewport(tester);
    final bridge = await pumpApp(tester);

    // Inactive: stage title only, no rounded "Остановлен" pill and no copy of
    // the same phrase in the status line.
    expect(inAnalysis(find.text('Анализ остановлен')), findsOneWidget);
    expect(inAnalysis(find.text('Остановлен')), findsNothing);
    expect(inAnalysis(find.text('Активен')), findsNothing);

    bridge.emitState(
      nativeStateJson(
        active: true,
        turn: 'white',
        statusText: 'Анализ активен',
        captureStatus: 'Захват активен',
      ),
    );
    await tester.pumpAndSettle();
    expect(inAnalysis(find.text('Анализ активен')), findsOneWidget);
    expect(inAnalysis(find.text('Активен')), findsNothing);

    // A genuinely different progress message is rendered once in its own box.
    bridge.emitState(
      nativeStateJson(
        active: true,
        turn: 'black',
        statusText: 'Ход соперника — подсказка скрыта',
        captureStatus: 'Захват активен',
      ),
    );
    await tester.pumpAndSettle();
    expect(inAnalysis(find.text('Анализ активен')), findsOneWidget);
    expect(
      inAnalysis(find.text('Ход соперника — подсказка скрыта')),
      findsOneWidget,
    );
  });

  testWidgets('only-my-moves hides recommendation card and explains why', (
    tester,
  ) async {
    usePhoneViewport(tester);
    final logical = CheckersPosition.initialLogical();
    final bridge = FakeAnalysisBridge(
      initialState: nativeStateJson(
        active: true,
        turn: 'black',
        hintHidden: true,
        boardFound: true,
        recognitionStatus: 'stable',
        statusText: 'Ход соперника — подсказка скрыта',
        captureStatus: 'Захват активен',
        engineStatus: 'ready',
        recommendation: recommendationJson(
          notation: 'c3-d4',
          display: 'c3-d4',
          signature: 'sig-1',
        ),
        settings: const {'side': 'white'},
        logicalCells: logical,
        logicalFen: CheckersPosition.toFen(logical, whiteToMove: false),
        positionKey: 'sig-1',
      ),
    );
    await pumpApp(tester, bridge: bridge);

    expect(inAnalysis(find.text('Ход соперника')), findsOneWidget);
    expect(
      inAnalysis(find.textContaining('пока ходит соперник')),
      findsOneWidget,
    );
    expect(inAnalysis(find.text('Рекомендация')), findsNothing);
    expect(inAnalysis(find.text('c3-d4')), findsNothing);
    expect(inAnalysis(find.text('Нотация: c3-d4')), findsNothing);
  });

  testWidgets('settings explains every floating-panel button with its icon', (
    tester,
  ) async {
    usePhoneViewport(tester);
    await pumpApp(tester);

    await tester.tap(find.byIcon(Icons.tune_outlined));
    await tester.pumpAndSettle();

    await scrollTo(tester, find.byKey(const ValueKey('panel_legend')));
    expect(inSettings(find.text('Кнопки плавающей панели')), findsOneWidget);
    for (final glyph in ['⋮⋮', '▾/▸', '⇄', '↗', '↻', '■']) {
      expect(inSettings(find.text(glyph)), findsOneWidget);
    }
    expect(inSettings(find.text('Перетащить панель')), findsOneWidget);
    expect(inSettings(find.text('Свернуть или развернуть')), findsOneWidget);
    expect(inSettings(find.text('Переключить очередь хода')), findsOneWidget);
    expect(inSettings(find.text('Открыть приложение Peshka')), findsOneWidget);
    expect(
      inSettings(find.text('Перезапустить распознавание')),
      findsOneWidget,
    );
    expect(inSettings(find.text('Остановить анализ')), findsOneWidget);
  });

  testWidgets('Chinese language localises UI, legend and native layer', (
    tester,
  ) async {
    usePhoneViewport(tester);
    final bridge = await pumpApp(tester);

    await tester.tap(find.byIcon(Icons.tune_outlined));
    await tester.pumpAndSettle();

    await scrollTo(tester, inSettings(find.text('简体中文')));
    await tester.tap(inSettings(find.text('简体中文')));
    await tester.pump();
    expect(bridge.lastSettingsPatch?['language'], 'zh');
    expect(find.text('设置'), findsWidgets);

    await scrollTo(tester, find.byKey(const ValueKey('panel_legend')));
    expect(inSettings(find.text('悬浮面板按钮')), findsOneWidget);
    expect(inSettings(find.text('重新开始识别')), findsOneWidget);
    expect(inSettings(find.text('停止分析')), findsOneWidget);

    await tester.tap(find.byIcon(Icons.sports_esports_outlined));
    await tester.pumpAndSettle();
    expect(find.text('离线对局'), findsOneWidget);
    expect(find.text('新对局'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.analytics_outlined));
    await tester.pumpAndSettle();
    expect(inAnalysis(find.text('开始分析')), findsOneWidget);
  });

  testWidgets('settings expose auto-play switch and accessibility button', (
    tester,
  ) async {
    usePhoneViewport(tester);
    final bridge = await pumpApp(tester);

    await tester.tap(find.byIcon(Icons.tune_outlined));
    await tester.pumpAndSettle();

    final settingsScroll = find
        .descendant(
          of: find.byType(SettingsScreen),
          matching: find.byType(Scrollable),
        )
        .first;

    await tester.scrollUntilVisible(
      inSettings(find.text('Автоигра ботом')),
      200,
      scrollable: settingsScroll,
    );
    await tester.pump();
    // Service is not connected in tests, so the setup button is shown.
    expect(inSettings(find.text('Открыть спец. возможности')), findsOneWidget);

    await tester.tap(inSettings(find.text('Автоигра ботом')));
    await tester.pump();
    expect(bridge.lastSettingsPatch?['autoPlay'], isTrue);

    await tester.scrollUntilVisible(
      inSettings(find.text('5 минут на игрока')),
      250,
      scrollable: settingsScroll,
    );
    await tester.pump();
    expect(inSettings(find.text('Быстрый ход')), findsOneWidget);
    expect(inSettings(find.text('Максимум точности')), findsOneWidget);

    await tester.tap(inSettings(find.text('5 минут на игрока')));
    await tester.pump();
    expect(bridge.lastSettingsPatch?['fps'], 4);
    expect(bridge.lastSettingsPatch?['depth'], 14);
    expect(bridge.lastSettingsPatch?['timeMs'], 1500);
  });

  testWidgets('language switch updates settings and re-localises the UI', (
    tester,
  ) async {
    usePhoneViewport(tester);
    final bridge = FakeAnalysisBridge();
    bridge.offlineLegalHandler = (cells, turn) => jsonEncode({
      'ok': true,
      'moves': [
        {
          'notation': 'a3-b4',
          'from': 20,
          'to': 16,
          'path': [20, 16],
          'captures': <int>[],
          'promoted': false,
        },
      ],
    });
    await pumpApp(tester, bridge: bridge);

    await tester.tap(find.byIcon(Icons.tune_outlined));
    await tester.pumpAndSettle();

    // Switch to English via the language chips.
    await tester.tap(inSettings(find.text('English')));
    await tester.pump();
    expect(bridge.lastSettingsPatch?['language'], 'en');

    // The nav bar label is now English.
    expect(find.text('Settings'), findsWidgets);

    // Other tabs and notices follow the chosen language too.
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Settings'), findsWidgets);
    expect(inSettings(find.text('5 minutes per player')), findsOneWidget);

    await tester.tap(find.byIcon(Icons.sports_esports_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Offline game'), findsOneWidget);
    expect(find.text('Your turn — pick a piece'), findsOneWidget);
    expect(find.text('Fast'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.analytics_outlined));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Open draughts.io'));
    bridge.openUrlResult = false;
    await tester.tap(find.text('Open draughts.io'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Could not open the browser'), findsOneWidget);

    // Switch back to Russian.
    await tester.tap(find.byIcon(Icons.tune_outlined));
    await tester.pumpAndSettle();
    await tester.tap(inSettings(find.text('Русский')));
    await tester.pump();
    expect(bridge.lastSettingsPatch?['language'], 'ru');
    expect(find.text('Настройки'), findsWidgets);
  });

  testWidgets(
    'brand-new install shows language onboarding once and opens app',
    (tester) async {
      usePhoneViewport(tester);
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final bridge = FakeAnalysisBridge();
      addTearDown(bridge.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [analysisBridgeProvider.overrideWithValue(bridge)],
          child: const CheckersAiRoot(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Выберите язык'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(find.text('简体中文'), findsOneWidget);

      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();

      expect(find.text('Analysis'), findsWidgets);
      expect(find.text('Start analysis'), findsOneWidget);
      // The native layer is told about the onboarding language choice too.
      expect(bridge.languages, contains('en'));

      // Next launches skip onboarding because the choice is persisted.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('app_language'), 'en');
    },
  );

  testWidgets('offline auto-play plays the human move locally too', (
    tester,
  ) async {
    usePhoneViewport(tester);
    final bridge = FakeAnalysisBridge(
      initialState: nativeStateJson(settings: const {'autoPlay': true}),
    );
    var legalCalls = 0;
    bridge.offlineLegalHandler = (cells, turn) {
      legalCalls++;
      // Second human turn: no moves left -> the game ends.
      if (legalCalls >= 2) {
        return jsonEncode({'ok': true, 'moves': <Object>[]});
      }
      return jsonEncode({
        'ok': true,
        'moves': [
          {
            'notation': 'a3-b4',
            'from': 20,
            'to': 16,
            'path': [20, 16],
            'captures': <int>[],
            'promoted': false,
          },
        ],
      });
    };
    bridge.offlineBestHandler = (cells, turn, depth, timeMs) {
      if (turn == 'white') {
        return jsonEncode({
          'ok': true,
          'from': 20,
          'to': 16,
          'notation': 'a3-b4',
          'path': [20, 16],
          'captures': <int>[],
          'promoted': false,
          'score': 5,
          'depth': depth,
          'nodes': 100,
          'elapsedMs': 10,
        });
      }
      return jsonEncode({
        'ok': true,
        'from': 8,
        'to': 12,
        'notation': 'b6-a5',
        'path': [8, 12],
        'captures': <int>[],
        'promoted': false,
        'score': 5,
        'depth': depth,
        'nodes': 100,
        'elapsedMs': 10,
      });
    };
    await pumpApp(tester, bridge: bridge);
    await tester.tap(find.byIcon(Icons.sports_esports_outlined));
    await tester.pumpAndSettle();

    // Auto-play engages on the human's turn: the bot played white's move.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(bridge.offlineBestCalls.length, greaterThanOrEqualTo(2));
    final board = tester.widget<BoardView>(find.byType(BoardView));
    expect(board.cells[CheckersPosition.sqToIndex(20)], '.');
    expect(board.cells[CheckersPosition.sqToIndex(16)], 'w');
    // White ran out of moves -> the game ends instead of looping forever.
    expect(find.textContaining('Партия окончена'), findsOneWidget);
  });

  testWidgets('offline game applies human tap move and bot answer on board', (
    tester,
  ) async {
    usePhoneViewport(tester);
    final bridge = FakeAnalysisBridge();
    bridge.offlineLegalHandler = (cells, turn) => jsonEncode({
      'ok': true,
      'moves': [
        {
          'notation': 'a3-b4',
          'from': 20,
          'to': 16,
          'path': [20, 16],
          'captures': <int>[],
          'promoted': false,
        },
      ],
    });
    bridge.offlineBestHandler = (cells, turn, depth, timeMs) => jsonEncode({
      'ok': true,
      'from': 8,
      'to': 12,
      'notation': 'b6-a5',
      'path': [8, 12],
      'captures': <int>[],
      'promoted': false,
      'score': 5,
      'depth': depth,
      'nodes': 500,
      'elapsedMs': 25,
    });
    await pumpApp(tester, bridge: bridge);
    await tester.tap(find.byIcon(Icons.sports_esports_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Офлайн-игра'), findsOneWidget);
    expect(find.text('Ваш ход — выберите шашку'), findsOneWidget);
    expect(find.textContaining('Вы: белые'), findsOneWidget);

    // Tap white man a3 (row 5, col 0) on our own board.
    final boardFinder = find.byType(BoardView);
    final rect = tester.getRect(boardFinder);
    final cell = rect.width / 8;
    await tester.tapAt(rect.topLeft + Offset(cell * 0.5, cell * 5.5));
    await tester.pump();
    expect(find.text('Шашка a3: выберите клетку или ход'), findsOneWidget);
    expect(find.widgetWithText(ActionChip, 'a3-b4'), findsOneWidget);

    await tester.tap(find.widgetWithText(ActionChip, 'a3-b4'));
    await tester.pumpAndSettle();

    expect(bridge.offlineBestCalls.length, 1);
    expect(bridge.offlineBestCalls.single['turn'], 'black');
    expect(bridge.offlineBestCalls.single['depth'], 12);
    expect(bridge.offlineBestCalls.single['timeMs'], 1500);
    expect(bridge.offlineLegalCalls.length, 2);
    expect(find.text('Последний ход: Чёрные: b6-a5'), findsOneWidget);
    expect(find.textContaining('Белые: a3-b4'), findsOneWidget);
    expect(find.textContaining('Чёрные: b6-a5'), findsWidgets);
    expect(find.text('Ваш ход — выберите шашку'), findsOneWidget);

    final board = tester.widget<BoardView>(boardFinder);
    expect(board.cells[CheckersPosition.sqToIndex(20)], '.');
    expect(board.cells[CheckersPosition.sqToIndex(16)], 'w');
    expect(board.cells[CheckersPosition.sqToIndex(8)], '.');
    expect(board.cells[CheckersPosition.sqToIndex(12)], 'b');
  });

  testWidgets(
    'offline game multi-capture uses source and final square, then offers variants',
    (tester) async {
      usePhoneViewport(tester);
      final bridge = FakeAnalysisBridge();
      const pathA = [20, 13, 6, 1, 4];
      const pathB = [20, 17, 10, 3, 4];
      final notationA = pathA
          .map(CheckersPosition.sqToNotation)
          .join(':');
      final notationB = pathB
          .map(CheckersPosition.sqToNotation)
          .join(':');
      bridge.offlineLegalHandler = (cells, turn) => jsonEncode({
        'ok': true,
        'moves': [
          {
            'notation': notationA,
            'from': 20,
            'to': 4,
            'path': pathA,
            'captures': [8, 9, 10, 11],
            'promoted': false,
          },
          {
            'notation': notationB,
            'from': 20,
            'to': 4,
            'path': pathB,
            'captures': [12, 14, 15, 18],
            'promoted': false,
          },
        ],
      });
      bridge.offlineBestHandler = (cells, turn, depth, timeMs) => jsonEncode({
        'ok': true,
        'from': 8,
        'to': 12,
        'notation': 'b6-a5',
        'path': [8, 12],
        'captures': <int>[],
        'promoted': false,
        'score': 0,
        'depth': depth,
        'nodes': 100,
        'elapsedMs': 10,
      });
      await pumpApp(tester, bridge: bridge);
      await tester.tap(find.byIcon(Icons.sports_esports_outlined));
      await tester.pumpAndSettle();

      final boardFinder = find.byType(BoardView);
      final rect = tester.getRect(boardFinder);
      final cell = rect.width / 8;
      final (sourceRow, sourceCol) = CheckersPosition.sqToRowCol(20);
      final (destRow, destCol) = CheckersPosition.sqToRowCol(4);
      await tester.tapAt(
        rect.topLeft +
            Offset((sourceCol + 0.5) * cell, (sourceRow + 0.5) * cell),
      );
      await tester.pump();
      expect(find.widgetWithText(ActionChip, notationA), findsOneWidget);
      expect(find.widgetWithText(ActionChip, notationB), findsOneWidget);

      // Destination is the final landing square, not an intermediate square.
      await tester.tapAt(
        rect.topLeft + Offset((destCol + 0.5) * cell, (destRow + 0.5) * cell),
      );
      await tester.pump();
      expect(
        find.text('Несколько вариантов — выберите ход в списке ниже'),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(ActionChip, notationA));
      await tester.pumpAndSettle();
      expect(bridge.offlineBestCalls.length, 1);
      expect(find.textContaining('Белые: $notationA'), findsWidgets);
      final board = tester.widget<BoardView>(boardFinder);
      expect(
        board.cells[CheckersPosition.sqToIndex(20)],
        '.',
      );
      expect(
        board.cells[CheckersPosition.sqToIndex(4)],
        'w',
      );
      for (final cap in [8, 9, 10, 11]) {
        expect(board.cells[CheckersPosition.sqToIndex(cap)], '.');
      }
    },
  );

  testWidgets('offline game lets the bot open when the human plays black', (
    tester,
  ) async {
    usePhoneViewport(tester);
    final bridge = FakeAnalysisBridge();
    bridge.offlineLegalHandler = (cells, turn) => jsonEncode({
      'ok': true,
      'moves': [
        {
          'notation': 'b6-a5',
          'from': 8,
          'to': 12,
          'path': [8, 12],
          'captures': <int>[],
          'promoted': false,
        },
      ],
    });
    bridge.offlineBestHandler = (cells, turn, depth, timeMs) => jsonEncode({
      'ok': true,
      'from': 20,
      'to': 16,
      'notation': 'a3-b4',
      'path': [20, 16],
      'captures': <int>[],
      'promoted': false,
      'score': 0,
      'depth': depth,
      'nodes': 100,
      'elapsedMs': 10,
    });
    await pumpApp(tester, bridge: bridge);
    await tester.tap(find.byIcon(Icons.sports_esports_outlined));
    await tester.pumpAndSettle();

    await tester.tap(find.text('За чёрных'));
    await tester.pumpAndSettle();

    expect(bridge.offlineBestCalls.length, 1);
    expect(bridge.offlineBestCalls.single['turn'], 'white');
    expect(find.textContaining('Вы: чёрные'), findsOneWidget);
    expect(find.text('Ход чёрных'), findsOneWidget);
    expect(find.text('Ваш ход — выберите шашку'), findsOneWidget);
    expect(find.textContaining('Белые: a3-b4'), findsWidgets);
    final board = tester.widget<BoardView>(find.byType(BoardView));
    expect(board.cells[CheckersPosition.sqToIndex(20)], '.');
    expect(board.cells[CheckersPosition.sqToIndex(16)], 'w');
  });

  testWidgets('offline game undo restores the previous human turn', (
    tester,
  ) async {
    usePhoneViewport(tester);
    final bridge = FakeAnalysisBridge();
    bridge.offlineLegalHandler = (cells, turn) => jsonEncode({
      'ok': true,
      'moves': [
        {
          'notation': 'a3-b4',
          'from': 20,
          'to': 16,
          'path': [20, 16],
          'captures': <int>[],
          'promoted': false,
        },
      ],
    });
    bridge.offlineBestHandler = (cells, turn, depth, timeMs) => jsonEncode({
      'ok': true,
      'from': 8,
      'to': 12,
      'notation': 'b6-a5',
      'path': [8, 12],
      'captures': <int>[],
      'promoted': false,
      'score': 5,
      'depth': depth,
      'nodes': 500,
      'elapsedMs': 25,
    });
    await pumpApp(tester, bridge: bridge);
    await tester.tap(find.byIcon(Icons.sports_esports_outlined));
    await tester.pumpAndSettle();

    // Human plays a3-b4, bot answers b6-a5.
    await tapA3(tester);
    await tester.tap(find.widgetWithText(ActionChip, 'a3-b4'));
    await tester.pumpAndSettle();
    expect(find.text('Последний ход: Чёрные: b6-a5'), findsOneWidget);

    // Undo removes the bot reply and the human move together.
    await tester.tap(find.text('Отменить ход'));
    await tester.pumpAndSettle();
    final board = tester.widget<BoardView>(find.byType(BoardView));
    expect(board.cells[CheckersPosition.sqToIndex(20)], 'w');
    expect(board.cells[CheckersPosition.sqToIndex(16)], '.');
    expect(board.cells[CheckersPosition.sqToIndex(8)], 'b');
    expect(find.text('Ваш ход — выберите шашку'), findsOneWidget);
  });

  testWidgets('offline game save and resume restores the board', (
    tester,
  ) async {
    usePhoneViewport(tester);
    final bridge = FakeAnalysisBridge();
    bridge.offlineLegalHandler = (cells, turn) => jsonEncode({
      'ok': true,
      'moves': [
        {
          'notation': 'a3-b4',
          'from': 20,
          'to': 16,
          'path': [20, 16],
          'captures': <int>[],
          'promoted': false,
        },
      ],
    });
    bridge.offlineBestHandler = (cells, turn, depth, timeMs) => jsonEncode({
      'ok': true,
      'from': 8,
      'to': 12,
      'notation': 'b6-a5',
      'path': [8, 12],
      'captures': <int>[],
      'promoted': false,
      'score': 5,
      'depth': depth,
      'nodes': 500,
      'elapsedMs': 25,
    });
    await pumpApp(tester, bridge: bridge);
    await tester.tap(find.byIcon(Icons.sports_esports_outlined));
    await tester.pumpAndSettle();

    await tapA3(tester);
    await tester.tap(find.widgetWithText(ActionChip, 'a3-b4'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сохранить'));
    await tester.pumpAndSettle();

    // Start a new game, then resume the saved one.
    await tester.tap(find.text('Новая партия'));
    await tester.pumpAndSettle();
    var board = tester.widget<BoardView>(find.byType(BoardView));
    expect(board.cells[CheckersPosition.sqToIndex(20)], 'w');

    await tester.tap(find.text('Продолжить'));
    await tester.pumpAndSettle();
    board = tester.widget<BoardView>(find.byType(BoardView));
    expect(board.cells[CheckersPosition.sqToIndex(20)], '.');
    expect(board.cells[CheckersPosition.sqToIndex(16)], 'w');
    expect(board.cells[CheckersPosition.sqToIndex(8)], '.');
    expect(board.cells[CheckersPosition.sqToIndex(12)], 'b');
    expect(find.textContaining('Чёрные: b6-a5'), findsWidgets);
  });

  testWidgets('offline game exports PDN and imports it back', (tester) async {
    usePhoneViewport(tester);
    final bridge = FakeAnalysisBridge();
    bridge.offlineLegalHandler = (cells, turn) => jsonEncode({
      'ok': true,
      'moves': [
        {
          'notation': 'a3-b4',
          'from': 20,
          'to': 16,
          'path': [20, 16],
          'captures': <int>[],
          'promoted': false,
        },
      ],
    });
    bridge.offlineBestHandler = (cells, turn, depth, timeMs) => jsonEncode({
      'ok': true,
      'from': 8,
      'to': 12,
      'notation': 'b6-a5',
      'path': [8, 12],
      'captures': <int>[],
      'promoted': false,
      'score': 5,
      'depth': depth,
      'nodes': 500,
      'elapsedMs': 25,
    });
    await pumpApp(tester, bridge: bridge);
    await tester.tap(find.byIcon(Icons.sports_esports_outlined));
    await tester.pumpAndSettle();

    await tapA3(tester);
    await tester.tap(find.widgetWithText(ActionChip, 'a3-b4'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Экспорт PDN'));
    await tester.pumpAndSettle();
    expect(find.text('PDN партии'), findsOneWidget);
    expect(find.textContaining('1. a3-b4 b6-a5'), findsOneWidget);
    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Новая партия'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Импорт PDN'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      '[Event "Offline game"]\n1. a3-b4 b6-a5 *',
    );
    await tester.tap(find.text('Загрузить'));
    await tester.pumpAndSettle();

    final board = tester.widget<BoardView>(find.byType(BoardView));
    expect(board.cells[CheckersPosition.sqToIndex(20)], '.');
    expect(board.cells[CheckersPosition.sqToIndex(16)], 'w');
    expect(board.cells[CheckersPosition.sqToIndex(8)], '.');
    expect(board.cells[CheckersPosition.sqToIndex(12)], 'b');
  });

  testWidgets('update check reports when the app is up to date', (
    tester,
  ) async {
    usePhoneViewport(tester);
    final bridge = FakeAnalysisBridge()
      ..checkUpdateResult = jsonEncode({
        'ok': true,
        'currentVersion': '1.1.1',
        'latestVersion': '1.1.1',
        'updateAvailable': false,
        'releaseUrl': 'https://github.com/bananamonkey/peshka-android/releases/tag/v1.1.1',
        'apkUrl': 'https://github.com/bananamonkey/peshka-android/releases/download/v1.1.1/Peshka-1.1.1.apk',
      });
    await pumpApp(tester, bridge: bridge);
    await tester.tap(find.byIcon(Icons.tune_outlined));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.byKey(const ValueKey('check_updates')));
    await tester.tap(find.byKey(const ValueKey('check_updates')));
    await tester.pump();
    await tester.pump();

    expect(bridge.updateCheckCalls, hasLength(1));
    expect(find.text('У вас последняя версия (1.1.1).'), findsOneWidget);
    expect(find.byKey(const ValueKey('download_apk')), findsNothing);
  });

  testWidgets('update available offers APK and GitHub release buttons', (
    tester,
  ) async {
    usePhoneViewport(tester);
    const apkUrl =
        'https://github.com/bananamonkey/peshka-android/releases/download/v1.2.0/Peshka-1.2.0.apk';
    const releaseUrl =
        'https://github.com/bananamonkey/peshka-android/releases/tag/v1.2.0';
    final bridge = FakeAnalysisBridge()
      ..checkUpdateResult = jsonEncode({
        'ok': true,
        'currentVersion': '1.1.1',
        'latestVersion': '1.2.0',
        'updateAvailable': true,
        'releaseUrl': releaseUrl,
        'apkUrl': apkUrl,
      });
    await pumpApp(tester, bridge: bridge);
    await tester.tap(find.byIcon(Icons.tune_outlined));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.byKey(const ValueKey('check_updates')));
    await tester.tap(find.byKey(const ValueKey('check_updates')));
    await tester.pump();
    await tester.pump();

    expect(find.text('Доступна версия 1.2.0.'), findsOneWidget);
    await scrollTo(tester, find.byKey(const ValueKey('download_apk')));
    await tester.tap(find.byKey(const ValueKey('download_apk')));
    await tester.pump();
    expect(bridge.urls, [apkUrl]);

    await scrollTo(tester, find.byKey(const ValueKey('open_release')));
    await tester.tap(find.byKey(const ValueKey('open_release')));
    await tester.pump();
    expect(bridge.urls, [apkUrl, releaseUrl]);
  });

  testWidgets('update check failure and browser failure are shown honestly', (
    tester,
  ) async {
    usePhoneViewport(tester);
    final bridge = FakeAnalysisBridge()
      ..checkUpdateResult = jsonEncode({'ok': false, 'error': 'network'});
    await pumpApp(tester, bridge: bridge);
    await tester.tap(find.byIcon(Icons.tune_outlined));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.byKey(const ValueKey('check_updates')));
    await tester.tap(find.byKey(const ValueKey('check_updates')));
    await tester.pump();
    await tester.pump();
    expect(find.text('Не удалось проверить обновления'), findsOneWidget);

    bridge.checkUpdateResult = jsonEncode({
      'ok': true,
      'latestVersion': '1.2.0',
      'updateAvailable': true,
      'apkUrl': '',
      'releaseUrl':
          'https://github.com/bananamonkey/peshka-android/releases/tag/v1.2.0',
    });
    bridge.openUrlResult = false;
    await tester.tap(find.byKey(const ValueKey('check_updates')));
    await tester.pump();
    await tester.pump();
    await scrollTo(tester, find.byKey(const ValueKey('open_release')));
    await tester.tap(find.byKey(const ValueKey('open_release')));
    await tester.pump();
    expect(find.text('Не удалось открыть браузер'), findsOneWidget);
  });
}
