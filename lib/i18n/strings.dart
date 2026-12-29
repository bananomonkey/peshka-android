import 'package:flutter/material.dart';

/// Supported languages and their native names (shown in the language picker).
class AppLanguage {
  const AppLanguage(this.code, this.name, this.localName);

  final String code;
  final String name;
  final String localName;

  static const List<AppLanguage> all = [
    AppLanguage('ru', 'Russian', 'Русский'),
    AppLanguage('en', 'English', 'English'),
    AppLanguage('es', 'Spanish', 'Español'),
    AppLanguage('pt', 'Portuguese', 'Português'),
    AppLanguage('fr', 'French', 'Français'),
    AppLanguage('de', 'German', 'Deutsch'),
    AppLanguage('tr', 'Turkish', 'Türkçe'),
    AppLanguage('zh', 'Chinese', '简体中文'),
  ];

  static AppLanguage byCode(String? code) =>
      all.firstWhere((l) => l.code == code, orElse: () => all.first);

  static const String defaultCode = 'ru';
}

/// Simple dictionary-backed localization for the Flutter UI. Avoids pulling in
/// flutter_localizations so tests and the app stay lightweight; the language
/// is stored separately in SharedPreferences.
class AppStrings {
  const AppStrings(this.locale);

  final Locale locale;

  String get code => locale.languageCode;

  static const AppStrings ru = AppStrings(Locale('ru'));
  static const AppStrings en = AppStrings(Locale('en'));
  static const AppStrings es = AppStrings(Locale('es'));
  static const AppStrings pt = AppStrings(Locale('pt'));
  static const AppStrings fr = AppStrings(Locale('fr'));
  static const AppStrings de = AppStrings(Locale('de'));
  static const AppStrings tr = AppStrings(Locale('tr'));
  static const AppStrings zh = AppStrings(Locale('zh'));

  static AppStrings forCode(String code) => switch (code) {
    'en' => en,
    'es' => es,
    'pt' => pt,
    'fr' => fr,
    'de' => de,
    'tr' => tr,
    'zh' => zh,
    _ => ru,
  };

  String get navAnalysis => _t(
    'Анализ',
    'Analysis',
    'Análisis',
    'Análise',
    'Analyse',
    'Analyse',
    'Analiz',
    '分析',
  );
  String get navGame =>
      _t('Игра', 'Game', 'Juego', 'Jogo', 'Jeu', 'Spiel', 'Oyun', '对局');
  String get navSettings => _t(
    'Настройки',
    'Settings',
    'Ajustes',
    'Configurações',
    'Réglages',
    'Einstellungen',
    'Ayarlar',
    '设置',
  );

  String get appTitle => 'Peshka';

  // Analysis tab
  String get analysisActive => _t(
    'Анализ активен',
    'Analysis active',
    'Análisis activo',
    'Análise ativa',
    'Analyse active',
    'Analyse aktiv',
    'Analiz aktif',
    '分析进行中',
  );
  String get analysisStopped => _t(
    'Анализ остановлен',
    'Analysis stopped',
    'Análisis detenido',
    'Análise interrompida',
    'Analyse arrêtée',
    'Analyse gestoppt',
    'Analiz durduruldu',
    '分析已停止',
  );
  String get startAnalysis => _t(
    'Начать анализ',
    'Start analysis',
    'Iniciar análisis',
    'Iniciar análise',
    'Démarrer l’analyse',
    'Analyse starten',
    'Analizi başlat',
    '开始分析',
  );
  String get stop => _t(
    'Остановить',
    'Stop',
    'Detener',
    'Parar',
    'Arrêter',
    'Stoppen',
    'Durdur',
    '停止',
  );
  String get openDraughts => _t(
    'Открыть draughts.io',
    'Open draughts.io',
    'Abrir draughts.io',
    'Abrir draughts.io',
    'Ouvrir draughts.io',
    'draughts.io öffnen',
    'draughts.io aç',
    '打开 draughts.io',
  );
  String get localNote => _t(
    'Всё работает локально на устройстве; интернет нужен только для проверки обновлений.',
    'Everything works locally on your device; internet is only used when you check for updates.',
    'Todo funciona localmente en el dispositivo; internet solo se usa al buscar actualizaciones.',
    'Tudo funciona localmente no dispositivo; a internet só é usada ao verificar atualizações.',
    'Tout fonctionne localement sur l’appareil ; internet n’est utilisé que pour vérifier les mises à jour.',
    'Alles läuft lokal auf dem Gerät; Internet wird nur für die Update-Suche verwendet.',
    'Her şey cihazda yerel olarak çalışır; internet yalnızca güncelleme denetiminde kullanılır.',
    '一切都在设备本地运行；仅检查更新时才会联网。',
  );
  String get permissionNote => _t(
    'При первом запуске Android запросит разрешения на показ поверх других окон и захват экрана.',
    'On first start Android will ask for overlay and screen-capture permissions.',
    'En el primer inicio Android pedirá permisos para mostrarse sobre otras apps y para capturar la pantalla.',
    'No primeiro início o Android pedirá permissões de sobreposição e captura de tela.',
    'Au premier lancement Android demandera les autorisations de superposition et de capture d’écran.',
    'Beim ersten Start fragt Android nach Overlay- und Bildschirmaufnahme-Berechtigungen.',
    'İlk açılışta Android, diğer uygulamaların üzerinde gösterme ve ekran yakalama izinlerini isteyecek.',
    '首次启动时，Android 会请求悬浮窗和录制屏幕权限。',
  );
  String get chooseTurn => _t(
    'Выберите, кто ходит сейчас. Рекомендация пересчитается сразу.',
    'Choose who moves now. The recommendation will update right away.',
    'Elige quién juega ahora. La recomendación se recalculará de inmediato.',
    'Escolha quem joga agora. A recomendação será recalculada imediatamente.',
    'Choisissez qui joue maintenant. La recommandation sera recalculée immédiatement.',
    'Wähle, wer jetzt zieht. Die Empfehlung wird sofort neu berechnet.',
    'Sıranın kimde olduğunu seçin. Öneri hemen güncellenecek.',
    '选择当前行棋方，推荐走法会立即重新计算。',
  );
  String get whiteToMove => _t(
    'Ходят белые',
    'White to move',
    'Juegan blancas',
    'Jogam as brancas',
    'Aux blancs de jouer',
    'Weiß ist am Zug',
    'Sıra beyazda',
    '轮到白方',
  );
  String get blackToMove => _t(
    'Ходят чёрные',
    'Black to move',
    'Juegan negras',
    'Jogam as pretas',
    'Aux noirs de jouer',
    'Schwarz ist am Zug',
    'Sıra siyahta',
    '轮到黑方',
  );
  String get turnUnknownTitle => _t(
    'Не удалось автоматически определить очередь хода',
    'Could not automatically detect whose turn it is',
    'No se pudo detectar automáticamente el turno',
    'Não foi possível detectar automaticamente de quem é a vez',
    'Impossible de déterminer automatiquement le tour de jeu',
    'Wer am Zug ist, konnte nicht automatisch erkannt werden',
    'Sıra otomatik olarak belirlenemedi',
    '无法自动判断轮到哪一方',
  );
  String get position => _t(
    'Позиция',
    'Position',
    'Posición',
    'Posição',
    'Position',
    'Stellung',
    'Pozisyon',
    '局面',
  );
  String get recognized => _t(
    'Распознана',
    'Recognized',
    'Reconocida',
    'Reconhecida',
    'Reconnue',
    'Erkannt',
    'Tanındı',
    '已识别',
  );
  String get noData => _t(
    'Нет данных',
    'No data',
    'Sin datos',
    'Sem dados',
    'Aucune donnée',
    'Keine Daten',
    'Veri yok',
    '暂无数据',
  );
  String get yourSide => _t(
    'Ваша сторона:',
    'Your side:',
    'Tu lado:',
    'Seu lado:',
    'Votre côté :',
    'Deine Seite:',
    'Tarafınız:',
    '你执哪方：',
  );
  String get turnQueue => _t(
    'Очередь хода:',
    'Turn:',
    'Turno:',
    'Vez:',
    'Trait :',
    'Am Zug:',
    'Sıra:',
    '行棋方：',
  );
  String get turnUndetermined => _t(
    'не определена',
    'undetermined',
    'sin determinar',
    'indeterminada',
    'indéterminé',
    'unbestimmt',
    'belirsiz',
    '未确定',
  );
  String get confidenceLabel => _t(
    'Уверенность распознавания:',
    'Recognition confidence:',
    'Confianza del reconocimiento:',
    'Confiança do reconhecimento:',
    'Fiabilité de la reconnaissance :',
    'Erkennungssicherheit:',
    'Tanıma güveni:',
    '识别置信度：',
  );
  String get opponentTurn => _t(
    'Ход соперника',
    'Opponent’s turn',
    'Turno del rival',
    'Vez do adversário',
    'Tour de l’adversaire',
    'Gegner am Zug',
    'Rakibin sırası',
    '轮到对手',
  );
  String get hintHiddenText => _t(
    'Подсказка и стрелка скрыты, пока ходит соперник. Когда очередь вернётся к вам, ход появится автоматически.',
    'The hint and arrow are hidden while the opponent moves. They reappear when it’s your turn.',
    'La pista y la flecha están ocultas mientras juega el rival. Vuelven cuando es tu turno.',
    'A dica e a seta ficam ocultas enquanto o adversário joga. Elas voltam na sua vez.',
    'L’indice et la flèche sont masqués pendant le tour de l’adversaire. Ils réapparaissent à votre tour.',
    'Hinweis und Pfeil sind versteckt, solange der Gegner zieht. Sie erscheinen wieder bei deinem Zug.',
    'Rakip oynarken ipucu ve ok gizlidir. Sıra size geldiğinde yeniden görünürler.',
    '对手走棋时，提示和箭头会隐藏；轮到你时自动重新显示。',
  );
  String get recommendationTitle => _t(
    'Рекомендация',
    'Recommendation',
    'Recomendación',
    'Recomendação',
    'Recommandation',
    'Empfehlung',
    'Öneri',
    '推荐走法',
  );
  String get searchingMove => _t(
    'Поиск лучшего хода…',
    'Searching for the best move…',
    'Buscando la mejor jugada…',
    'Procurando a melhor jogada…',
    'Recherche du meilleur coup…',
    'Suche nach dem besten Zug…',
    'En iyi hamle aranıyor…',
    '正在搜索最佳走法…',
  );
  String get chooseTurnToSearch => _t(
    'Выберите очередь хода, чтобы запустить поиск.',
    'Choose the turn to start the search.',
    'Elige el turno para iniciar la búsqueda.',
    'Escolha a vez para iniciar a busca.',
    'Choisissez qui joue pour lancer la recherche.',
    'Wähle den Zug, um die Suche zu starten.',
    'Aramayı başlatmak için sırayı seçin.',
    '请选择行棋方以开始搜索。',
  );
  String get moveAppearsWhenStable => _t(
    'Ход появится после стабилизации позиции.',
    'The move appears once the position stabilizes.',
    'La jugada aparece al estabilizarse la posición.',
    'A jogada aparece quando a posição estabiliza.',
    'Le coup apparaît une fois la position stabilisée.',
    'Der Zug erscheint, sobald die Stellung stabil ist.',
    'Konum sabitlenince hamle görünecek.',
    '局面稳定后将显示走法。',
  );
  String get startAndOpen => _t(
    'Запустите анализ и откройте игру.',
    'Start the analysis and open the game.',
    'Inicia el análisis y abre el juego.',
    'Inicie a análise e abra o jogo.',
    'Démarrez l’analyse et ouvrez le jeu.',
    'Starte die Analyse und öffne das Spiel.',
    'Analizi başlatın ve oyunu açın.',
    '开始分析并打开游戏。',
  );
  String get engineError => _t(
    'Ошибка движка:',
    'Engine error:',
    'Error del motor:',
    'Erro do motor:',
    'Erreur du moteur :',
    'Engine-Fehler:',
    'Motor hatası:',
    '引擎错误：',
  );
  String get depthLabel => _t(
    'Глубина',
    'Depth',
    'Profundidad',
    'Profundidade',
    'Profondeur',
    'Tiefe',
    'Derinlik',
    '深度',
  );
  String get scoreLabel => _t(
    'Оценка',
    'Score',
    'Evaluación',
    'Avaliação',
    'Évaluation',
    'Bewertung',
    'Değerlendirme',
    '评估',
  );
  String get nodesLabel =>
      _t('Узлы', 'Nodes', 'Nodos', 'Nós', 'Nœuds', 'Knoten', 'Düğüm', '节点');
  String get searchTimeLabel => _t(
    'Время поиска',
    'Search time',
    'Tiempo de búsqueda',
    'Tempo de busca',
    'Temps de recherche',
    'Suchzeit',
    'Arama süresi',
    '搜索时间',
  );
  String get ms => _t('мс', 'ms', 'ms', 'ms', 'ms', 'ms', 'ms', '毫秒');
  String get capturesLabel => _t(
    'Взятие:',
    'Captures:',
    'Capturas:',
    'Capturas:',
    'Prise :',
    'Schläge:',
    'Taş alma:',
    '吃子：',
  );
  String get promotionPill => _t(
    'Превращение в дамку',
    'Promotion to king',
    'Coronación',
    'Promoção a dama',
    'Promotion en dame',
    'Umwandlung zur Dame',
    'Dama olma',
    '升为王棋',
  );
  String get matePill =>
      _t('Мат', 'Mate', 'Mate', 'Mate', 'Mat', 'Matt', 'Mat', '绝杀');
  String get mateShort =>
      _t('мат', 'mate', 'mate', 'mate', 'mat', 'Matt', 'mat', '绝杀');
  String get timeLimitPill => _t(
    'Лимит времени',
    'Time limit',
    'Límite de tiempo',
    'Limite de tempo',
    'Limite de temps',
    'Zeitlimit',
    'Süre sınırı',
    '时间限制',
  );
  String get notationLabel => _t(
    'Нотация:',
    'Notation:',
    'Notación:',
    'Notação:',
    'Notation :',
    'Notation:',
    'Gösterim:',
    '记谱：',
  );
  String get positionNotRecognized => _t(
    'Запустите анализ, чтобы увидеть позицию',
    'Start the analysis to see the position',
    'Inicia el análisis para ver la posición',
    'Inicie a análise para ver a posição',
    'Démarrez l’analyse pour voir la position',
    'Starte die Analyse, um die Stellung zu sehen',
    'Pozisyonu görmek için analizi başlatın',
    '开始分析以查看局面',
  );
  String get recognitionFailed => _t(
    'Не удалось распознать позицию',
    'Failed to recognize the position',
    'No se pudo reconocer la posición',
    'Não foi possível reconhecer a posição',
    'Impossible de reconnaître la position',
    'Stellung konnte nicht erkannt werden',
    'Pozisyon tanınamadı',
    '无法识别局面',
  );
  String get noticeStateLoadFailed => _t(
    'Не удалось получить состояние Android-слоя',
    'Could not get the Android layer state',
    'No se pudo obtener el estado de la capa de Android',
    'Não foi possível obter o estado da camada Android',
    'Impossible d’obtenir l’état de la couche Android',
    'Status der Android-Schicht konnte nicht gelesen werden',
    'Android katmanı durumu alınamadı',
    '无法获取 Android 层状态',
  );
  String get noticeStarted => _t(
    'Запуск анализа…',
    'Starting analysis…',
    'Iniciando análisis…',
    'Iniciando análise…',
    'Démarrage de l’analyse…',
    'Analyse wird gestartet…',
    'Analiz başlatılıyor…',
    '正在启动分析…',
  );
  String get noticeOverlayDenied => _t(
    'Без разрешения «Поверх других окон» плавающее окно недоступно',
    'Without the “Display over other apps” permission the floating window is unavailable',
    'Sin el permiso «Mostrar sobre otras apps», la ventana flotante no está disponible',
    'Sem a permissão “Exibir sobre outros apps”, a janela flutuante fica indisponível',
    'Sans l’autorisation « Afficher par-dessus les autres applications », la fenêtre flottante est indisponible',
    'Ohne die Berechtigung „Über anderen Apps anzeigen“ ist das schwebende Fenster nicht verfügbar',
    '“Diğer uygulamaların üzerinde göster” izni olmadan yüzen pencere kullanılamaz',
    '没有“显示在其他应用上层”权限，无法使用悬浮窗',
  );
  String get noticeCaptureDenied => _t(
    'Доступ к захвату экрана не предоставлен',
    'Screen capture access was not granted',
    'No se concedió acceso a la captura de pantalla',
    'O acesso à captura de tela não foi concedido',
    'L’accès à la capture d’écran n’a pas été accordé',
    'Zugriff auf die Bildschirmaufnahme wurde nicht erteilt',
    'Ekran yakalama erişimi verilmedi',
    '未授予录制屏幕权限',
  );
  String get noticeServiceError => _t(
    'Не удалось запустить сервис анализа',
    'Could not start the analysis service',
    'No se pudo iniciar el servicio de análisis',
    'Não foi possível iniciar o serviço de análise',
    'Impossible de démarrer le service d’analyse',
    'Analysedienst konnte nicht gestartet werden',
    'Analiz hizmeti başlatılamadı',
    '无法启动分析服务',
  );
  String get noticeStartFailed => _t(
    'Не удалось запустить анализ',
    'Could not start the analysis',
    'No se pudo iniciar el análisis',
    'Não foi possível iniciar a análise',
    'Impossible de démarrer l’analyse',
    'Analyse konnte nicht gestartet werden',
    'Analiz başlatılamadı',
    '无法启动分析',
  );
  String get noticeStopFailed => _t(
    'Не удалось остановить анализ',
    'Could not stop the analysis',
    'No se pudo detener el análisis',
    'Não foi possível interromper a análise',
    'Impossible d’arrêter l’analyse',
    'Analyse konnte nicht gestoppt werden',
    'Analiz durdurulamadı',
    '无法停止分析',
  );
  String get noticeSaveSettingsFailed => _t(
    'Не удалось сохранить настройки',
    'Could not save the settings',
    'No se pudo guardar la configuración',
    'Não foi possível salvar as configurações',
    'Impossible d’enregistrer les réglages',
    'Einstellungen konnten nicht gespeichert werden',
    'Ayarlar kaydedilemedi',
    '无法保存设置',
  );
  String get noticeTurnOverrideFailed => _t(
    'Не удалось изменить очередь хода',
    'Could not change whose turn it is',
    'No se pudo cambiar el turno',
    'Não foi possível alterar de quem é a vez',
    'Impossible de modifier le tour de jeu',
    'Wer am Zug ist, konnte nicht geändert werden',
    'Sıra değiştirilemedi',
    '无法更改行棋方',
  );
  String get noticeOpenBrowserFailed => _t(
    'Не удалось открыть браузер',
    'Could not open the browser',
    'No se pudo abrir el navegador',
    'Não foi possível abrir o navegador',
    'Impossible d’ouvrir le navigateur',
    'Browser konnte nicht geöffnet werden',
    'Tarayıcı açılamadı',
    '无法打开浏览器',
  );

  // Offline game
  String get offlineTitle => _t(
    'Офлайн-игра',
    'Offline game',
    'Juego sin conexión',
    'Jogo offline',
    'Jeu hors ligne',
    'Offline-Spiel',
    'Çevrimdışı oyun',
    '离线对局',
  );
  String get offlineSubtitle => _t(
    'Партия против встроенного движка на своей доске',
    'Play against the built-in engine on your own board',
    'Juega contra el motor integrado en tu propio tablero',
    'Jogue contra o motor integrado no seu próprio tabuleiro',
    'Jouez contre le moteur intégré sur votre propre plateau',
    'Spiele gegen die eingebaute Engine auf deinem eigenen Brett',
    'Kendi tahtanızda yerleşik motora karşı oynayın',
    '在自己的棋盘上与内置引擎对弈',
  );
  String get newGame => _t(
    'Новая партия',
    'New game',
    'Nueva partida',
    'Nova partida',
    'Nouvelle partie',
    'Neues Spiel',
    'Yeni oyun',
    '新对局',
  );
  String get playWhite => _t(
    'За белых',
    'Play white',
    'Jugar blancas',
    'Jogar com as brancas',
    'Jouer les blancs',
    'Weiß spielen',
    'Beyazlarla oyna',
    '执白',
  );
  String get playBlack => _t(
    'За чёрных',
    'Play black',
    'Jugar negras',
    'Jogar com as pretas',
    'Jouer les noirs',
    'Schwarz spielen',
    'Siyahlarla oyna',
    '执黑',
  );
  String get yourMovePick => _t(
    'Ваш ход — выберите шашку',
    'Your turn — pick a piece',
    'Tu turno — elige una pieza',
    'Sua vez — escolha uma peça',
    'À vous de jouer — choisissez une pièce',
    'Du bist am Zug — wähle einen Stein',
    'Sıra sizde — bir taş seçin',
    '轮到你 — 请选择一枚棋子',
  );
  String get opponentThinking => _t(
    'Соперник думает…',
    'Opponent is thinking…',
    'El rival está pensando…',
    'O adversário está pensando…',
    'L’adversaire réfléchit…',
    'Der Gegner denkt nach…',
    'Rakip düşünüyor…',
    '对手思考中…',
  );
  String get whiteTurn => _t(
    'Ход белых',
    'White to move',
    'Juegan blancas',
    'Jogam as brancas',
    'Aux blancs',
    'Weiß am Zug',
    'Sıra beyazda',
    '轮到白方',
  );
  String get blackTurn => _t(
    'Ход чёрных',
    'Black to move',
    'Juegan negras',
    'Jogam as pretas',
    'Aux noirs',
    'Schwarz am Zug',
    'Sıra siyahta',
    '轮到黑方',
  );
  String get lastMove => _t(
    'Последний ход:',
    'Last move:',
    'Última jugada:',
    'Última jogada:',
    'Dernier coup :',
    'Letzter Zug:',
    'Son hamle:',
    '上一步：',
  );
  String get gameLog => _t(
    'Ходы партии',
    'Game log',
    'Historial de la partida',
    'Histórico da partida',
    'Historique de la partie',
    'Zugverlauf',
    'Oyun geçmişi',
    '对局记录',
  );
  String get gameOverNoMoves => _t(
    'Партия окончена: у {1} нет ходов',
    'Game over: {1} has no moves',
    'Partida terminada: {1} no tienen jugadas',
    'Partida encerrada: {1} não têm jogadas',
    'Partie terminée : {1} n’ont plus de coups',
    'Spiel beendet: {1} hat keine Züge',
    'Oyun bitti: {1}ın hamlesi kalmadı',
    '对局结束：{1}无棋可走',
  );
  String get whites => _t(
    'белых',
    'white',
    'las blancas',
    'as brancas',
    'les blancs',
    'Weiß',
    'beyaz',
    '白方',
  );
  String get blacks => _t(
    'чёрных',
    'black',
    'las negras',
    'as pretas',
    'les noirs',
    'Schwarz',
    'siyah',
    '黑方',
  );
  String get youLabel =>
      _t('Вы:', 'You:', 'Tú:', 'Você:', 'Vous :', 'Du:', 'Siz:', '你：');
  String get yourPieces => _t(
    'ваши фигуры:',
    'your pieces:',
    'tus piezas:',
    'suas peças:',
    'vos pièces :',
    'deine Steine:',
    'taşlarınız:',
    '你的棋子：',
  );
  String get searchingLegal => _t(
    'Поиск легальных ходов…',
    'Finding legal moves…',
    'Buscando jugadas legales…',
    'Procurando jogadas legais…',
    'Recherche des coups légaux…',
    'Suche nach legalen Zügen…',
    'Geçerli hamleler aranıyor…',
    '正在查找合法走法…',
  );
  String get pieceNoMoves => _t(
    'У шашки {1} нет ходов',
    'Piece {1} has no moves',
    'La pieza en {1} no tiene jugadas',
    'A peça em {1} não tem jogadas',
    'La pièce en {1} n’a pas de coups',
    'Stein auf {1} hat keine Züge',
    '{1} taşının hamlesi yok',
    '{1} 格棋子无棋可走',
  );
  String get piecePickCell => _t(
    'Шашка {1}: выберите клетку или ход',
    'Piece {1}: choose a square or a move',
    'Pieza en {1}: elige una casilla o una jugada',
    'Peça em {1}: escolha uma casa ou uma jogada',
    'Pièce en {1} : choisissez une case ou un coup',
    'Stein auf {1}: wähle ein Feld oder einen Zug',
    '{1} taşı: bir kare veya hamle seçin',
    '位于 {1} 的棋子：选择目标格或走法',
  );
  String get multipleChoices => _t(
    'Несколько вариантов — выберите ход в списке ниже',
    'Several options — pick a move from the list below',
    'Varias opciones — elige una jugada de la lista',
    'Várias opções — escolha uma jogada da lista',
    'Plusieurs options — choisissez un coup dans la liste',
    'Mehrere Optionen — wähle einen Zug aus der Liste',
    'Birkaç seçenek — listeden bir hamle seçin',
    '有多个选择 — 请从下方列表中选择走法',
  );
  String get engineErrorShort => _t(
    'Ошибка движка:',
    'Engine error:',
    'Error del motor:',
    'Erro do motor:',
    'Erreur du moteur :',
    'Engine-Fehler:',
    'Motor hatası:',
    '引擎错误：',
  );
  String get engineNoConnection => _t(
    'Нет связи с движком',
    'No connection to the engine',
    'Sin conexión con el motor',
    'Sem conexão com o motor',
    'Pas de connexion au moteur',
    'Keine Verbindung zur Engine',
    'Motora bağlantı yok',
    '未连接到引擎',
  );
  String get engineBadResponse => _t(
    'Некорректный ответ движка',
    'Invalid engine response',
    'Respuesta del motor no válida',
    'Resposta inválida do motor',
    'Réponse du moteur invalide',
    'Ungültige Engine-Antwort',
    'Geçersiz motor yanıtı',
    '引擎响应无效',
  );
  String get engineNoMove => _t(
    'нет хода',
    'no move',
    'sin jugada',
    'sem jogada',
    'aucun coup',
    'kein Zug',
    'hamle yok',
    '无走法',
  );
  String get engineNotConfigured => _t(
    'движок не настроен',
    'engine is not configured',
    'motor no configurado',
    'motor não configurado',
    'moteur non configuré',
    'Engine nicht konfiguriert',
    'motor yapılandırılmadı',
    '引擎未配置',
  );
  String get engineEmptyResponse => _t(
    'пустой ответ движка',
    'empty engine response',
    'respuesta vacía del motor',
    'resposta vazia do motor',
    'réponse vide du moteur',
    'leere Engine-Antwort',
    'boş motor yanıtı',
    '引擎响应为空',
  );
  String get fast => _t(
    'Быстро',
    'Fast',
    'Rápido',
    'Rápido',
    'Rapide',
    'Schnell',
    'Hızlı',
    '快速',
  );
  String get standard => _t(
    'Стандарт',
    'Standard',
    'Estándar',
    'Padrão',
    'Standard',
    'Standard',
    'Standart',
    '标准',
  );
  String get strong =>
      _t('Сильно', 'Strong', 'Fuerte', 'Forte', 'Fort', 'Stark', 'Güçlü', '强');
  String get gameOverPill => _t(
    'окончена',
    'finished',
    'terminada',
    'encerrada',
    'terminée',
    'beendet',
    'bitti',
    '已结束',
  );
  String get waitingPill => _t(
    'ожидание',
    'waiting',
    'esperando',
    'aguardando',
    'en attente',
    'wartet',
    'bekliyor',
    '等待中',
  );
  String get yourTurnPill => _t(
    'ваш ход',
    'your turn',
    'tu turno',
    'sua vez',
    'à vous',
    'du bist dran',
    'sıra sizde',
    '轮到你',
  );
  String get botPill =>
      _t('бот', 'bot', 'bot', 'bot', 'bot', 'Bot', 'bot', '电脑');
  String get preparing => _t(
    'Подготовка партии…',
    'Preparing the game…',
    'Preparando la partida…',
    'Preparando a partida…',
    'Préparation de la partie…',
    'Spiel wird vorbereitet…',
    'Oyun hazırlanıyor…',
    '正在准备对局…',
  );
  String get offlineLocalNote => _t(
    'Вы играете на собственной доске, движок отвечает за соперника.',
    'You play on your own board; the engine answers for the opponent.',
    'Juegas en tu propio tablero; el motor responde por el rival.',
    'Você joga no seu próprio tabuleiro; o motor responde pelo adversário.',
    'Vous jouez sur votre propre plateau ; le moteur répond pour l’adversaire.',
    'Du spielst auf deinem eigenen Brett; die Engine antwortet für den Gegner.',
    'Kendi tahtanızda oynarsınız; motor rakibin yerine oynar.',
    '你在自己的棋盘上走棋，引擎替对手走棋。',
  );

  String get undoMove => _t(
    'Отменить ход',
    'Undo move',
    'Deshacer jugada',
    'Desfazer jogada',
    'Annuler le coup',
    'Zug zurücknehmen',
    'Hamleyi geri al',
    '悔棋',
  );
  String get saveGame => _t(
    'Сохранить',
    'Save',
    'Guardar',
    'Salvar',
    'Enregistrer',
    'Speichern',
    'Kaydet',
    '保存',
  );
  String get resumeGame => _t(
    'Продолжить',
    'Resume',
    'Continuar',
    'Continuar',
    'Reprendre',
    'Fortsetzen',
    'Devam et',
    '继续',
  );
  String get gameSaved => _t(
    'Партия сохранена',
    'Game saved',
    'Partida guardada',
    'Partida salva',
    'Partie enregistrée',
    'Spiel gespeichert',
    'Oyun kaydedildi',
    '对局已保存',
  );
  String get noSavedGame => _t(
    'Нет сохранённой партии',
    'No saved game',
    'No hay partida guardada',
    'Nenhuma partida salva',
    'Aucune partie enregistrée',
    'Kein gespeichertes Spiel',
    'Kayıtlı oyun yok',
    '暂无保存的对局',
  );
  String get exportPdn => _t(
    'Экспорт PDN',
    'Export PDN',
    'Exportar PDN',
    'Exportar PDN',
    'Exporter PDN',
    'PDN exportieren',
    'PDN dışa aktar',
    '导出 PDN',
  );
  String get importPdn => _t(
    'Импорт PDN',
    'Import PDN',
    'Importar PDN',
    'Importar PDN',
    'Importer PDN',
    'PDN importieren',
    'PDN içe aktar',
    '导入 PDN',
  );
  String get pdnExportTitle => _t(
    'PDN партии',
    'Game PDN',
    'PDN de la partida',
    'PDN da partida',
    'PDN de la partie',
    'PDN der Partie',
    'Oyun PDN’si',
    '对局 PDN',
  );
  String get pdnImportTitle => _t(
    'Вставьте PDN',
    'Paste PDN',
    'Pegar PDN',
    'Colar PDN',
    'Coller un PDN',
    'PDN einfügen',
    'PDN yapıştır',
    '粘贴 PDN',
  );
  String get copy => _t(
    'Копировать',
    'Copy',
    'Copiar',
    'Copiar',
    'Copier',
    'Kopieren',
    'Kopyala',
    '复制',
  );
  String get close => _t(
    'Закрыть',
    'Close',
    'Cerrar',
    'Fechar',
    'Fermer',
    'Schließen',
    'Kapat',
    '关闭',
  );
  String get load => _t(
    'Загрузить',
    'Load',
    'Cargar',
    'Carregar',
    'Charger',
    'Laden',
    'Yükle',
    '导入',
  );
  String get pdnCopied => _t(
    'PDN скопирован в буфер обмена',
    'PDN copied to clipboard',
    'PDN copiado al portapapeles',
    'PDN copiado para a área de transferência',
    'PDN copié dans le presse-papiers',
    'PDN in die Zwischenablage kopiert',
    'PDN panoya kopyalandı',
    'PDN 已复制到剪贴板',
  );
  String get pdnImportFailed => _t(
    'Не удалось разобрать PDN',
    'Could not parse the PDN',
    'No se pudo interpretar el PDN',
    'Não foi possível interpretar o PDN',
    'Impossible d’interpréter le PDN',
    'PDN konnte nicht gelesen werden',
    'PDN ayrıştırılamadı',
    '无法解析 PDN',
  );
  String get pdnImported => _t(
    'Партия загружена из PDN',
    'Game loaded from PDN',
    'Partida cargada desde PDN',
    'Partida carregada do PDN',
    'Partie chargée depuis le PDN',
    'Spiel aus PDN geladen',
    'Oyun PDN’den yüklendi',
    '已从 PDN 导入对局',
  );
  String get drawPill => _t(
    'ничья',
    'draw',
    'tablas',
    'empate',
    'nulle',
    'Remis',
    'berabere',
    '和棋',
  );
  String get drawRepetition => _t(
    'Ничья: позиция повторилась трижды',
    'Draw: the position repeated three times',
    'Tablas: la posición se repitió tres veces',
    'Empate: a posição se repetiu três vezes',
    'Nulle : la position s’est répétée trois fois',
    'Remis: die Stellung ist dreimal vorgekommen',
    'Berabere: pozisyon üç kez tekrarlandı',
    '和棋：同一局面出现三次',
  );
  String get drawKingMoves => _t(
    'Ничья: 15 ходов дамками без взятий',
    'Draw: 15 moves by each side with kings only and no captures',
    'Tablas: 15 jugadas por bando solo con damas y sin capturas',
    'Empate: 15 jogadas de cada lado só com damas e sem capturas',
    'Nulle : 15 coups par camp uniquement avec les dames et sans prise',
    'Remis: 15 Züge je Seite nur mit Damen ohne Schlagzug',
    'Berabere: her iki taraf da taş almadan yalnızca damalarla 15\'er hamle yaptı',
    '和棋：双方仅用王棋走满 15 步且无吃子',
  );
  String get fairPlayTitle => _t(
    'Честная игра',
    'Fair play',
    'Juego limpio',
    'Jogo limpo',
    'Fair-play',
    'Faires Spiel',
    'Adil oyun',
    '公平对弈',
  );
  String get fairPlayNote => _t(
    'Peshka — помощник для тренировки и анализа. Использовать подсказки или автоигру в партиях против других людей без их согласия нечестно.',
    'Peshka is a training and analysis assistant. Using hints or auto-play against other people without their consent is unfair.',
    'Peshka es un asistente de entrenamiento y análisis. Usar pistas o el autojuego contra otras personas sin su consentimiento es injusto.',
    'Peshka é um assistente de treino e análise. Usar dicas ou o jogo automático contra outras pessoas sem o consentimento delas é injusto.',
    'Peshka est un assistant d’entraînement et d’analyse. Utiliser les indices ou le jeu automatique contre d’autres personnes sans leur accord est déloyal.',
    'Peshka ist ein Trainings- und Analysehelfer. Hinweise oder Autospiel gegen andere Personen ohne deren Zustimmung einzusetzen ist unfair.',
    'Peshka bir antrenman ve analiz yardımcısıdır. İpuçlarını veya otomatik oyun özelliğini diğer oyuncuların onayı olmadan onlara karşı kullanmak adil değildir.',
    'Peshka 是训练与分析助手。未经对方同意，在与他人对局时使用提示或自动走棋是不公平的。',
  );

  // Settings
  String get yourSideTitle => _t(
    'Ваша сторона',
    'Your side',
    'Tu lado',
    'Seu lado',
    'Votre côté',
    'Deine Seite',
    'Tarafınız',
    '你执哪方',
  );
  String get yourSideSubtitle => _t(
    'Нужна для ориентации доски и стрелки',
    'Used for board orientation and the arrow',
    'Para la orientación del tablero y la flecha',
    'Para a orientação do tabuleiro e a seta',
    'Pour l’orientation du plateau et la flèche',
    'Für Brettausrichtung und Pfeil',
    'Tahta yönü ve ok için',
    '用于确定棋盘方向和箭头',
  );
  String get sideAutoHint => _t(
    'В режиме «Авто» сторона определяется по начальной расстановке или по большинству фигур в нижней половине доски. Если ваши шашки показаны сверху — укажите сторону вручную.',
    'In “Auto” mode the side is detected from the starting layout or the majority of pieces in the bottom half of the board. If your pieces appear on top, pick your side manually.',
    'En modo “Auto” el lado se detecta por la disposición inicial o la mayoría de piezas en la mitad inferior. Si tus piezas aparecen arriba, elige tu lado manualmente.',
    'No modo “Auto”, o lado é detectado pela disposição inicial ou pela maioria das peças na metade inferior. Se suas peças aparecem em cima, escolha seu lado manualmente.',
    'En mode « Auto », le camp est détecté d’après la disposition de départ ou la majorité des pièces dans la moitié inférieure. Si vos pièces apparaissent en haut, choisissez votre camp manuellement.',
    'Im Modus „Auto“ wird die Seite aus der Startaufstellung oder der Mehrheit der Steine in der unteren Brett-Hälfte erkannt. Stehen deine Steine oben, wähle deine Seite manuell.',
    '“Otomatik” modunda taraf, başlangıç diziliminden veya tahtanın alt yarısındaki taş çoğunluğuna göre belirlenir. Taşlarınız üstteyse tarafınızı elle seçin.',
    '在“自动”模式下，系统根据初始布局或棋盘下半部分的多数棋子判断你执哪方。如果你的棋子在顶部，请手动选择。',
  );
  String get autoPlayTitle => _t(
    'Автоигра',
    'Auto-play',
    'Autojuego',
    'Jogo automático',
    'Jeu automatique',
    'Autospiel',
    'Otomatik oyun',
    '自动对局',
  );
  String get autoPlaySubtitle => _t(
    'Бот сам делает ход за вас',
    'The bot plays your moves for you',
    'El bot hace las jugadas por ti',
    'O bot faz suas jogadas por você',
    'Le bot joue vos coups à votre place',
    'Der Bot spielt deine Züge für dich',
    'Bot sizin yerinize oynar',
    '电脑代你走棋',
  );
  String get autoPlaySwitch => _t(
    'Автоигра ботом',
    'Bot auto-play',
    'Autojuego del bot',
    'Jogo automático do bot',
    'Jeu automatique du bot',
    'Bot-Autospiel',
    'Bot otomatik oynatma',
    '电脑自动走棋',
  );
  String get autoPlayActiveHint => _t(
    'Активна. Тапает ход, который рекомендует бот, когда ходит ваша сторона.',
    'Active. It taps the move the bot recommends when it’s your turn.',
    'Activo. Toca la jugada que recomienda el bot en tu turno.',
    'Ativo. Toca a jogada que o bot recomenda na sua vez.',
    'Actif. Il joue le coup recommandé par le bot lorsque c’est à votre tour.',
    'Aktiv. Tippt den vom Bot empfohlenen Zug an, wenn du am Zug bist.',
    'Aktif. Sıra sizdeyken botun önerdiği hamleye dokunur.',
    '已启用。轮到你时，会自动点击电脑推荐的走法。',
  );
  String get autoPlayNeedAccessibility => _t(
    'Включите службу «Peshka — автоигра» в спец. возможностях телефона.',
    'Enable the “Peshka — auto-play” service in accessibility settings.',
    'Activa el servicio “Peshka — autojuego” en los ajustes de accesibilidad.',
    'Ative o serviço “Peshka — jogo automático” nas configurações de acessibilidade.',
    'Activez le service « Peshka — jeu automatique » dans les paramètres d’accessibilité.',
    'Aktiviere den Dienst „Peshka — Autospiel“ in den Barrierefreiheits-Einstellungen.',
    'Erişilebilirlik ayarlarından “Peshka — otomatik oyun” hizmetini etkinleştirin.',
    '请在无障碍设置中启用“Peshka — 自动对局”服务。',
  );
  String get accessibilityConnected => _t(
    'Служба доступности подключена',
    'Accessibility service connected',
    'Servicio de accesibilidad conectado',
    'Serviço de acessibilidade conectado',
    'Service d’accessibilité connecté',
    'Barrierefreiheitsdienst verbunden',
    'Erişilebilirlik hizmeti bağlı',
    '无障碍服务已连接',
  );
  String get openAccessibility => _t(
    'Открыть спец. возможности',
    'Open accessibility settings',
    'Abrir ajustes de accesibilidad',
    'Abrir acessibilidade',
    'Ouvrir les paramètres d’accessibilité',
    'Barrierefreiheit öffnen',
    'Erişilebilirlik ayarlarını aç',
    '打开无障碍设置',
  );
  String get autoPlaySafetyNote => _t(
    'Бот нажимает клетки только на ходе вашей стороны и не работает, пока открыто само приложение Peshka.',
    'The bot only taps on your turn and never while the Peshka app itself is open.',
    'El bot solo toca en tu turno y nunca con la app de Peshka abierta.',
    'O bot só toca na sua vez e nunca enquanto o app Peshka estiver aberto.',
    'Le bot n’appuie sur les cases qu’à votre tour et jamais lorsque l’application Peshka est ouverte.',
    'Der Bot tippt nur bei deinem Zug und nie, wenn die Peshka-App offen ist.',
    'Bot yalnızca sıra sizdeyken dokunur ve Peshka uygulaması açıkken asla çalışmaz.',
    '电脑只会在轮到你时点击，且 Peshka 应用打开时不会运行。',
  );
  String get floatingWindows => _t(
    'Плавающие окна',
    'Floating windows',
    'Ventanas flotantes',
    'Janelas flutuantes',
    'Fenêtres flottantes',
    'Schwebende Fenster',
    'Yüzen pencereler',
    '悬浮窗',
  );
  String get floatingWindowsSubtitle => _t(
    'Работают поверх draughts.io',
    'Work on top of draughts.io',
    'Funcionan sobre draughts.io',
    'Funcionam sobre draughts.io',
    'S’affichent par-dessus draughts.io',
    'Über draughts.io',
    'draughts.io üzerinde çalışır',
    '可显示在 draughts.io 上层',
  );
  String get showPanelSwitch => _t(
    'Мини-окно со статусом и ходом',
    'Mini window with status and move',
    'Mini ventana con estado y jugada',
    'Mini janela com status e jogada',
    'Mini-fenêtre avec statut et coup',
    'Mini-Fenster mit Status und Zug',
    'Durum ve hamle mini penceresi',
    '带状态和走法的迷你窗口',
  );
  String get showPanelHint => _t(
    'Можно перетаскивать за заголовок и сворачивать',
    'Drag it by the header and collapse it',
    'Se puede arrastrar por la cabecera y contraer',
    'Pode ser arrastada pelo cabeçalho e recolhida',
    'Faites glisser par l’en-tête et réduisez-la',
    'Per Kopfzeile ziehbar und einklappbar',
    'Başlığından sürüklenebilir ve daraltılabilir',
    '可拖动标题栏移动并折叠',
  );
  String get showArrowSwitch => _t(
    'Стрелка рекомендуемого хода',
    'Recommended-move arrow',
    'Flecha de la jugada recomendada',
    'Seta da jogada recomendada',
    'Flèche du coup recommandé',
    'Pfeil für empfohlenen Zug',
    'Önerilen hamle oku',
    '推荐走法箭头',
  );
  String get showArrowHint => _t(
    'Прозрачная стрелка поверх доски, не перехватывает нажатия',
    'A transparent arrow over the board; it doesn’t intercept taps',
    'Flecha transparente sobre el tablero; no intercepta toques',
    'Seta transparente sobre o tabuleiro; não intercepta toques',
    'Flèche transparente sur le plateau ; n’intercepte pas les appuis tactiles',
    'Transparenter Pfeil über dem Brett; blockiert keine Berührungen',
    'Tahtanın üzerinde saydam ok; dokunuşları engellemez',
    '棋盘上的透明箭头，不会拦截点击',
  );
  String get arrowTitle =>
      _t('Стрелка', 'Arrow', 'Flecha', 'Seta', 'Flèche', 'Pfeil', 'Ok', '箭头');
  String get arrowSubtitle => _t(
    'Цвет, толщина и прозрачность',
    'Color, thickness and opacity',
    'Color, grosor y opacidad',
    'Cor, espessura e opacidade',
    'Couleur, épaisseur et opacité',
    'Farbe, Dicke und Deckkraft',
    'Renk, kalınlık ve opaklık',
    '颜色、粗细和透明度',
  );
  String get colorLabel => _t(
    'Цвет:',
    'Color:',
    'Color:',
    'Cor:',
    'Couleur :',
    'Farbe:',
    'Renk:',
    '颜色：',
  );
  String get hueLabel =>
      _t('Оттенок', 'Hue', 'Tono', 'Matiz', 'Teinte', 'Farbton', 'Ton', '色相');
  String get thicknessLabel => _t(
    'Толщина линии',
    'Line thickness',
    'Grosor de línea',
    'Espessura da linha',
    'Épaisseur du trait',
    'Linienstärke',
    'Çizgi kalınlığı',
    '线条粗细',
  );
  String get opacityLabel => _t(
    'Прозрачность',
    'Opacity',
    'Opacidad',
    'Opacidade',
    'Opacité',
    'Deckkraft',
    'Opaklık',
    '透明度',
  );
  String get perfTitle => _t(
    'Производительность',
    'Performance',
    'Rendimiento',
    'Desempenho',
    'Performances',
    'Leistung',
    'Performans',
    '性能',
  );
  String get perfSubtitle => _t(
    'Больше глубина и время — точнее, но медленнее',
    'More depth and time — more accurate but slower',
    'Más profundidad y tiempo — más preciso pero más lento',
    'Mais profundidade e tempo — mais preciso, porém mais lento',
    'Plus de profondeur et de temps — plus précis mais plus lent',
    'Mehr Tiefe und Zeit — genauer, aber langsamer',
    'Daha fazla derinlik ve süre — daha isabetli ama daha yavaş',
    '深度越大、时间越长，越准确但越慢',
  );
  String get fpsLabel => _t(
    'Частота захвата экрана',
    'Capture rate',
    'Frecuencia de captura',
    'Frequência de captura',
    'Fréquence de capture',
    'Aufnahmerate',
    'Yakalama hızı',
    '屏幕录制帧率',
  );
  String get depthSliderLabel => _t(
    'Максимальная глубина поиска',
    'Max search depth',
    'Profundidad máxima de búsqueda',
    'Profundidade máxima de busca',
    'Profondeur maximale de recherche',
    'Maximale Suchtiefe',
    'Maksimum arama derinliği',
    '最大搜索深度',
  );
  String get timeSliderLabel => _t(
    'Лимит времени на ход',
    'Time limit per move',
    'Límite de tiempo por jugada',
    'Limite de tempo por jogada',
    'Limite de temps par coup',
    'Zeitlimit pro Zug',
    'Hamle başına süre',
    '每步时间限制',
  );
  String get fpsUnit =>
      _t('кадр/с', 'fps', 'fps', 'fps', 'ips', 'fps', 'k/s', '帧/秒');
  String get languageTitle => _t(
    'Язык',
    'Language',
    'Idioma',
    'Idioma',
    'Langue',
    'Sprache',
    'Dil',
    '语言',
  );
  String get languageSubtitle => _t(
    'Язык интерфейса и панели поверх игры',
    'Interface and overlay panel language',
    'Idioma de la interfaz y del panel superpuesto',
    'Idioma da interface e do painel flutuante',
    'Langue de l’interface et du panneau flottant',
    'Sprache der Oberfläche und des Overlay-Panels',
    'Arayüz ve yüzen panel dili',
    '界面和悬浮面板语言',
  );
  String get sideAuto =>
      _t('Авто', 'Auto', 'Auto', 'Auto', 'Auto', 'Auto', 'Otomatik', '自动');
  String get sideWhite => _t(
    'Белые',
    'White',
    'Blancas',
    'Brancas',
    'Blancs',
    'Weiß',
    'Beyaz',
    '白方',
  );
  String get sideBlack => _t(
    'Чёрные',
    'Black',
    'Negras',
    'Pretas',
    'Noirs',
    'Schwarz',
    'Siyah',
    '黑方',
  );
  String get chooseLanguageTitle => _t(
    'Выберите язык',
    'Choose your language',
    'Elige tu idioma',
    'Escolha o seu idioma',
    'Choisissez votre langue',
    'Wähle deine Sprache',
    'Dilinizi seçin',
    '选择你的语言',
  );
  // Floating panel button legend (shown in Settings)
  String get panelButtonsTitle => _t(
    'Кнопки плавающей панели',
    'Floating panel buttons',
    'Botones del panel flotante',
    'Botões do painel flutuante',
    'Boutons du panneau flottant',
    'Schaltflächen des schwebenden Panels',
    'Yüzen panel düğmeleri',
    '悬浮面板按钮',
  );
  String get panelButtonsSubtitle => _t(
    'Что означают значки в заголовке панели',
    'What the icons in the panel header mean',
    'Qué significan los iconos de la cabecera del panel',
    'O que significam os ícones no cabeçalho do painel',
    'Ce que signifient les icônes de l’en-tête du panneau',
    'Was die Symbole in der Panel-Kopfzeile bedeuten',
    'Panel başlığındaki simgelerin anlamı',
    '面板标题栏图标含义',
  );
  String get panelButtonDrag => _t(
    'Перетащить панель',
    'Drag the panel',
    'Arrastrar el panel',
    'Arrastar o painel',
    'Faire glisser le panneau',
    'Panel verschieben',
    'Paneli sürükle',
    '拖动面板',
  );
  String get panelButtonCollapse => _t(
    'Свернуть или развернуть',
    'Collapse or expand',
    'Contraer o expandir',
    'Recolher ou expandir',
    'Réduire ou agrandir',
    'Einklappen oder ausklappen',
    'Daralt veya genişlet',
    '折叠或展开',
  );
  String get panelButtonFlip => _t(
    'Переключить очередь хода',
    'Switch whose turn it is',
    'Cambiar el turno',
    'Alternar a vez',
    'Changer qui joue',
    'Am Zug wechseln',
    'Sırayı değiştir',
    '切换行棋方',
  );
  String get panelButtonOpen => _t(
    'Открыть приложение Peshka',
    'Open the Peshka app',
    'Abrir la app Peshka',
    'Abrir o app Peshka',
    'Ouvrir l’application Peshka',
    'Peshka-App öffnen',
    'Peshka uygulamasını aç',
    '打开 Peshka 应用',
  );
  String get panelButtonRestart => _t(
    'Перезапустить распознавание',
    'Restart recognition',
    'Reiniciar el reconocimiento',
    'Reiniciar o reconhecimento',
    'Relancer la reconnaissance',
    'Erkennung neu starten',
    'Tanımayı yeniden başlat',
    '重新开始识别',
  );
  String get panelButtonStop => _t(
    'Остановить анализ',
    'Stop the analysis',
    'Detener el análisis',
    'Parar a análise',
    'Arrêter l’analyse',
    'Analyse stoppen',
    'Analizi durdur',
    '停止分析',
  );
  String get panelLegendNote => _t(
    'Панель показывает статус, вашу сторону, очередь хода, рекомендацию, оценку и глубину поиска.',
    'The panel shows status, your side, whose turn it is, the recommendation, evaluation and search depth.',
    'El panel muestra el estado, tu lado, el turno, la recomendación, la evaluación y la profundidad de búsqueda.',
    'O painel mostra o status, o seu lado, a vez, a recomendação, a avaliação e a profundidade da busca.',
    'Le panneau affiche le statut, votre côté, le tour de jeu, la recommandation, l’évaluation et la profondeur de recherche.',
    'Das Panel zeigt Status, deine Seite, Zug, Empfehlung, Bewertung und Suchtiefe.',
    'Panel durumu, tarafınızı, sırayı, öneriyi, değerlendirmeyi ve arama derinliğini gösterir.',
    '面板显示状态、你执哪方、行棋方、推荐走法、评估和搜索深度。',
  );
  String get pieceWhiteMan => _t(
    'Белая простая',
    'White man',
    'Ficha blanca',
    'Peça simples branca',
    'Pion blanc',
    'Weißer Stein',
    'Beyaz taş',
    '白兵',
  );
  String get pieceWhiteKing => _t(
    'Белая дамка',
    'White king',
    'Dama blanca',
    'Dama branca',
    'Dame blanche',
    'Weiße Dame',
    'Beyaz dama',
    '白王棋',
  );
  String get pieceBlackMan => _t(
    'Чёрная простая',
    'Black man',
    'Ficha negra',
    'Peça simples preta',
    'Pion noir',
    'Schwarzer Stein',
    'Siyah taş',
    '黑兵',
  );
  String get pieceBlackKing => _t(
    'Чёрная дамка',
    'Black king',
    'Dama negra',
    'Dama preta',
    'Dame noire',
    'Schwarze Dame',
    'Siyah dama',
    '黑王棋',
  );
  String get pieceEmpty =>
      _t('Пусто', 'Empty', 'Vacío', 'Vazio', 'Vide', 'Leer', 'Boş', '空');
  String get manualSuffix => _t(
    'вручную',
    'manual',
    'manual',
    'manual',
    'en manuel',
    'manuell',
    'elle',
    '手动',
  );
  String get presetFiveMinutes => _t(
    '5 минут на игрока',
    '5 minutes per player',
    '5 minutos por jugador',
    '5 minutos por jogador',
    '5 minutes par joueur',
    '5 Minuten pro Spieler',
    'Oyuncu başına 5 dakika',
    '每位玩家 5 分钟',
  );
  String get presetFastMove => _t(
    'Быстрый ход',
    'Quick move',
    'Jugada rápida',
    'Jogada rápida',
    'Coup rapide',
    'Schneller Zug',
    'Hızlı hamle',
    '快速走棋',
  );
  String get presetMaxAccuracy => _t(
    'Максимум точности',
    'Maximum accuracy',
    'Máxima precisión',
    'Máxima precisão',
    'Précision maximale',
    'Maximale Genauigkeit',
    'Maksimum doğruluk',
    '最高精度',
  );

  // Updates
  String get updateTitle => _t(
    'Обновления',
    'Updates',
    'Actualizaciones',
    'Atualizações',
    'Mises à jour',
    'Updates',
    'Güncellemeler',
    '更新',
  );
  String get updateSubtitle => _t(
    'Проверка новой версии через GitHub',
    'Check for a new version on GitHub',
    'Comprobar si hay una versión nueva en GitHub',
    'Verificar se há uma nova versão no GitHub',
    'Vérifier s’il existe une nouvelle version sur GitHub',
    'Prüft auf GitHub, ob eine neue Version verfügbar ist',
    'GitHub üzerinden yeni sürümü denetle',
    '通过 GitHub 检查新版本',
  );
  String get checkUpdates => _t(
    'Проверить обновления',
    'Check for updates',
    'Buscar actualizaciones',
    'Verificar atualizações',
    'Vérifier les mises à jour',
    'Nach Updates suchen',
    'Güncellemeleri kontrol et',
    '检查更新',
  );
  String get checkingUpdates => _t(
    'Проверка…',
    'Checking…',
    'Comprobando…',
    'Verificando…',
    'Vérification…',
    'Suche…',
    'Kontrol ediliyor…',
    '正在检查…',
  );
  String get upToDate => _t(
    'У вас последняя версия ({1}).',
    'You have the latest version ({1}).',
    'Tienes la última versión ({1}).',
    'Você está na versão mais recente ({1}).',
    'Votre version est à jour ({1}).',
    'Du hast die neueste Version ({1}).',
    'En güncel sürümü kullanıyorsunuz ({1}).',
    '已是最新版本（{1}）。',
  );
  String get updateAvailable => _t(
    'Доступна версия {1}.',
    'Version {1} is available.',
    'Está disponible la versión {1}.',
    'A versão {1} está disponível.',
    'La version {1} est disponible.',
    'Version {1} ist verfügbar.',
    '{1} sürümü mevcut.',
    '发现新版本：{1}。',
  );
  String get downloadApk => _t(
    'Скачать APK',
    'Download APK',
    'Descargar APK',
    'Baixar APK',
    'Télécharger l’APK',
    'APK herunterladen',
    'APK’yı indir',
    '下载 APK',
  );
  String get openRelease => _t(
    'Открыть релиз на GitHub',
    'Open release on GitHub',
    'Abrir la versión en GitHub',
    'Abrir versão no GitHub',
    'Ouvrir la version sur GitHub',
    'Release auf GitHub öffnen',
    'GitHub’daki sürümü aç',
    '打开 GitHub 发布页',
  );
  String get updateCheckFailed => _t(
    'Не удалось проверить обновления',
    'Could not check for updates',
    'No se pudo comprobar si hay actualizaciones',
    'Não foi possível verificar atualizações',
    'Impossible de vérifier les mises à jour',
    'Updates konnten nicht geprüft werden',
    'Güncellemeler kontrol edilemedi',
    '无法检查更新',
  );

  // Status mapping (native sends English keys; we display localized text).
  String statusText(String status) {
    return switch (status) {
      'statusStopped' || 'Анализ остановлен' => analysisStopped,
      'statusRecognition' || 'Распознавание доски...' => _t(
        'Распознавание доски...',
        'Looking for the board...',
        'Buscando el tablero...',
        'Procurando o tabuleiro...',
        'Recherche du plateau...',
        'Suche nach dem Brett...',
        'Tahta aranıyor...',
        '正在寻找棋盘...',
      ),
      'statusActive' || 'Анализ активен' => analysisActive,
      'statusWaitFrame' || 'Ожидание первого кадра' => _t(
        'Ожидание первого кадра',
        'Waiting for the first frame',
        'Esperando el primer fotograma',
        'Aguardando o primeiro quadro',
        'En attente de la première image',
        'Warte auf erstes Bild',
        'İlk kare bekleniyor',
        '等待第一帧',
      ),
      'statusCaptureActive' || 'Захват активен' => _t(
        'Захват активен',
        'Capture active',
        'Captura activa',
        'Captura ativa',
        'Capture active',
        'Aufnahme aktiv',
        'Yakalama aktif',
        '录制屏幕中',
      ),
      'statusCaptureStopped' || 'Захват остановлен' => _t(
        'Захват остановлен',
        'Capture stopped',
        'Captura detenida',
        'Captura interrompida',
        'Capture arrêtée',
        'Aufnahme gestoppt',
        'Yakalama durduruldu',
        '录制屏幕已停止',
      ),
      'statusManualTurn' || 'Ожидание хода...' => _t(
        'Ожидание хода...',
        'Waiting for your move...',
        'Esperando tu jugada...',
        'Aguardando sua jogada...',
        'En attente de votre coup...',
        'Warte auf deinen Zug...',
        'Hamleniz bekleniyor...',
        '等待你走棋...',
      ),
      'statusHidden' || 'Ход соперника — подсказка скрыта' => _t(
        'Ход соперника — подсказка скрыта',
        'Opponent’s turn — hint hidden',
        'Turno del rival — pista oculta',
        'Vez do adversário — dica oculta',
        'Tour de l’adversaire — indice masqué',
        'Gegner am Zug — Hinweis versteckt',
        'Rakibin sırası — ipucu gizli',
        '轮到对手 — 提示已隐藏',
      ),
      'statusRecognitionFailed' ||
      'Не удалось распознать позицию' => recognitionFailed,
      _ => status,
    };
  }

  String side(String? side, {bool capitalized = false}) {
    final text = switch (side) {
      'white' => _t(
        'белые',
        'white',
        'blancas',
        'brancas',
        'blancs',
        'weiß',
        'beyaz',
        '白方',
      ),
      'black' => _t(
        'чёрные',
        'black',
        'negras',
        'pretas',
        'noirs',
        'schwarz',
        'siyah',
        '黑方',
      ),
      'auto' => _t(
        'авто',
        'auto',
        'auto',
        'auto',
        'auto',
        'auto',
        'otomatik',
        '自动',
      ),
      _ => _t(
        'не определены',
        'unknown',
        'desconocido',
        'desconhecido',
        'indéterminé',
        'unbekannt',
        'bilinmiyor',
        '未知',
      ),
    };
    if (!capitalized || text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  String turn(String turn, {bool capitalized = false}) {
    if (turn == 'unknown') {
      return _t(
        'не определён',
        'undetermined',
        'sin determinar',
        'indeterminada',
        'indéterminé',
        'unbestimmt',
        'belirsiz',
        '未确定',
      );
    }
    return side(turn, capitalized: capitalized);
  }

  String recognition(String status) => switch (status) {
    'stable' => _t(
      'Позиция стабильна',
      'Position stable',
      'Posición estable',
      'Posição estável',
      'Position stable',
      'Stellung stabil',
      'Pozisyon sabit',
      '局面稳定',
    ),
    'uncertain' => _t(
      'Неуверенное распознавание',
      'Uncertain recognition',
      'Reconocimiento incierto',
      'Reconhecimento incerto',
      'Reconnaissance incertaine',
      'Unsichere Erkennung',
      'Belirsiz tanıma',
      '识别结果不确定',
    ),
    'searching' => _t(
      'Поиск доски',
      'Looking for the board',
      'Buscando el tablero',
      'Procurando o tabuleiro',
      'Recherche du plateau',
      'Suche nach dem Brett',
      'Tahta aranıyor',
      '正在寻找棋盘',
    ),
    'off' => _t(
      'Ожидание запуска',
      'Awaiting start',
      'Esperando inicio',
      'Aguardando início',
      'En attente de démarrage',
      'Warte auf Start',
      'Başlatma bekleniyor',
      '等待启动',
    ),
    _ => status,
  };

  String engine(String status) => switch (status) {
    'searching' => _t(
      'Поиск хода',
      'Searching move',
      'Buscando jugada',
      'Procurando jogada',
      'Recherche du coup',
      'Zugsuche',
      'Hamle aranıyor',
      '正在搜索走法',
    ),
    'ready' => _t(
      'Готово',
      'Ready',
      'Listo',
      'Pronto',
      'Prêt',
      'Bereit',
      'Hazır',
      '就绪',
    ),
    'error' => _t(
      'Ошибка',
      'Error',
      'Error',
      'Erro',
      'Erreur',
      'Fehler',
      'Hata',
      '错误',
    ),
    _ => _t(
      'Ожидание',
      'Waiting',
      'Esperando',
      'Aguardando',
      'En attente',
      'Wartet',
      'Bekleniyor',
      '等待中',
    ),
  };

  String _t(
    String ru,
    String en,
    String es,
    String pt,
    String fr,
    String de,
    String tr,
    String zh,
  ) {
    return switch (code) {
      'en' => en,
      'es' => es,
      'pt' => pt,
      'fr' => fr,
      'de' => de,
      'tr' => tr,
      'zh' => zh,
      _ => ru,
    };
  }
}
