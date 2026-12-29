package io.checkersai.checkers_ai

import android.content.Context
import android.content.SharedPreferences

/**
 * Lightweight runtime localization for native UI strings (status text, the
 * floating panel, the capture notification and service errors). The language
 * is stored in the same native prefs that Flutter settings write to, so the
 * panel and notification text follows the user's choice without restarting
 * the foreground service.
 */
object NativeStrings {
    const val DEFAULT = "ru"
    private val supported = setOf("ru", "en", "es", "pt", "fr", "de", "tr", "zh")

    @Volatile
    private var prefs: SharedPreferences? = null

    fun init(context: Context) {
        if (prefs != null) return
        prefs = context.applicationContext
            .getSharedPreferences("checkers_ai_native", Context.MODE_PRIVATE)
    }

    fun language(): String {
        val l = prefs?.getString("language", DEFAULT) ?: DEFAULT
        return if (l in supported) l else DEFAULT
    }

    fun setLanguage(code: String) {
        if (code in supported) prefs?.edit()?.putString("language", code)?.apply()
    }

    fun get(key: String): String =
        table[key]?.get(language()) ?: table[key]?.get(DEFAULT) ?: key

    /** Formats a localized template with positional {1}, {2}, ... arguments. */
    fun format(key: String, vararg args: Any): String {
        var s = get(key)
        for ((i, a) in args.withIndex()) s = s.replace("{${i + 1}}", a.toString())
        return s
    }

    /** Short lower-case side name used inside panel sentences. */
    fun side(side: String): String = when (side) {
        "white" -> get("sideWhite")
        "black" -> get("sideBlack")
        else -> get("sideUnknown")
    }

    private val table: Map<String, Map<String, String>> = mapOf(
        // ----- Analysis statuses -----
        "statusStopped" to mapOf(
            "ru" to "Анализ остановлен", "en" to "Analysis stopped",
            "es" to "Análisis detenido", "pt" to "Análise interrompida",
            "fr" to "Analyse arrêtée", "de" to "Analyse gestoppt", "tr" to "Analiz durduruldu",
            "zh" to "分析已停止"
        ),
        "statusRecognition" to mapOf(
            "ru" to "Распознавание доски...", "en" to "Looking for the board...",
            "es" to "Buscando el tablero...", "pt" to "Procurando o tabuleiro...",
            "fr" to "Recherche du plateau...", "de" to "Suche nach dem Brett...",
            "tr" to "Tahta aranıyor...",
            "zh" to "正在寻找棋盘..."
        ),
        "statusActive" to mapOf(
            "ru" to "Анализ активен", "en" to "Analysis active",
            "es" to "Análisis activo", "pt" to "Análise ativa",
            "fr" to "Analyse active", "de" to "Analyse aktiv", "tr" to "Analiz aktif",
            "zh" to "分析进行中"
        ),
        "statusWaitFrame" to mapOf(
            "ru" to "Ожидание первого кадра", "en" to "Waiting for the first frame",
            "es" to "Esperando el primer fotograma", "pt" to "Aguardando o primeiro quadro",
            "fr" to "En attente de la première image", "de" to "Warte auf erstes Bild",
            "tr" to "İlk kare bekleniyor",
            "zh" to "等待第一帧"
        ),
        "statusCaptureActive" to mapOf(
            "ru" to "Захват активен", "en" to "Capture active",
            "es" to "Captura activa", "pt" to "Captura ativa",
            "fr" to "Capture active", "de" to "Aufnahme aktiv", "tr" to "Yakalama aktif",
            "zh" to "录制屏幕中"
        ),
        "statusCaptureStopped" to mapOf(
            "ru" to "Захват остановлен", "en" to "Capture stopped",
            "es" to "Captura detenida", "pt" to "Captura interrompida",
            "fr" to "Capture arrêtée", "de" to "Aufnahme gestoppt", "tr" to "Yakalama durduruldu",
            "zh" to "录制屏幕已停止"
        ),
        "statusManualTurn" to mapOf(
            "ru" to "Ожидание хода...", "en" to "Waiting for your move...",
            "es" to "Esperando tu jugada...", "pt" to "Aguardando sua jogada...",
            "fr" to "En attente de votre coup...", "de" to "Warte auf deinen Zug...",
            "tr" to "Hamleniz bekleniyor...",
            "zh" to "等待你走棋..."
        ),
        "statusHidden" to mapOf(
            "ru" to "Ход соперника — подсказка скрыта", "en" to "Opponent's turn — hint hidden",
            "es" to "Turno del rival — pista oculta", "pt" to "Vez do adversário — dica oculta",
            "fr" to "Tour de l'adversaire — indice masqué", "de" to "Gegner am Zug — Hinweis versteckt",
            "tr" to "Rakibin sırası — ipucu gizli",
            "zh" to "轮到对手 — 提示已隐藏"
        ),
        "statusRecognitionFailed" to mapOf(
            "ru" to "Не удалось распознать позицию", "en" to "Failed to recognize the position",
            "es" to "No se pudo reconocer la posición", "pt" to "Não foi possível reconhecer a posição",
            "fr" to "Impossible de reconnaître la position", "de" to "Stellung konnte nicht erkannt werden",
            "tr" to "Pozisyon tanınamadı",
            "zh" to "无法识别局面"
        ),
        "engineErrorMsg" to mapOf(
            "ru" to "Ошибка движка", "en" to "Engine error",
            "es" to "Error del motor", "pt" to "Erro do motor",
            "fr" to "Erreur du moteur", "de" to "Engine-Fehler", "tr" to "Motor hatası",
            "zh" to "引擎错误"
        ),

        // ----- Floating panel -----
        "sideWhite" to mapOf(
            "ru" to "белые", "en" to "white", "es" to "blancas", "pt" to "brancas",
            "fr" to "blancs", "de" to "weiß", "tr" to "beyaz",
            "zh" to "白方"
        ),
        "sideBlack" to mapOf(
            "ru" to "чёрные", "en" to "black", "es" to "negras", "pt" to "pretas",
            "fr" to "noirs", "de" to "schwarz", "tr" to "siyah",
            "zh" to "黑方"
        ),
        "sideUnknown" to mapOf(
            "ru" to "не определены", "en" to "unknown", "es" to "desconocido",
            "pt" to "desconhecido", "fr" to "indéterminé", "de" to "unbekannt",
            "tr" to "bilinmiyor",
            "zh" to "未知"
        ),
        "panelSideAuto" to mapOf(
            "ru" to "Сторона: авто ({1})", "en" to "Side: auto ({1})",
            "es" to "Lado: auto ({1})", "pt" to "Lado: auto ({1})",
            "fr" to "Côté : auto ({1})", "de" to "Seite: auto ({1})", "tr" to "Taraf: otomatik ({1})",
            "zh" to "你执哪方：自动（{1}）"
        ),
        "panelSide" to mapOf(
            "ru" to "Сторона: {1}", "en" to "Side: {1}",
            "es" to "Lado: {1}", "pt" to "Lado: {1}",
            "fr" to "Côté : {1}", "de" to "Seite: {1}", "tr" to "Taraf: {1}",
            "zh" to "你执哪方：{1}"
        ),
        "turnChoose" to mapOf(
            "ru" to "Очередь: выберите в приложении", "en" to "Turn: choose in the app",
            "es" to "Turno: elige en la app", "pt" to "Vez: escolha no app",
            "fr" to "Trait : choisissez dans l'application", "de" to "Am Zug: in der App wählen",
            "tr" to "Sıra: uygulamada seçin",
            "zh" to "行棋方：请在应用中选择"
        ),
        "turnLabel" to mapOf(
            "ru" to "Очередь: {1}", "en" to "Turn: {1}",
            "es" to "Turno: {1}", "pt" to "Vez: {1}",
            "fr" to "Trait : {1}", "de" to "Am Zug: {1}", "tr" to "Sıra: {1}",
            "zh" to "行棋方：{1}"
        ),
        "moveHidden" to mapOf(
            "ru" to "Ход: скрыт (ход соперника)", "en" to "Move: hidden (opponent's turn)",
            "es" to "Jugada: oculta (turno del rival)", "pt" to "Jogada: oculta (vez do adversário)",
            "fr" to "Coup : masqué (tour de l'adversaire)", "de" to "Zug: versteckt (Gegner am Zug)",
            "tr" to "Hamle: gizli (rakibin sırası)",
            "zh" to "走法：已隐藏（轮到对手）"
        ),
        "moveLabel" to mapOf(
            "ru" to "Ход: {1}", "en" to "Move: {1}",
            "es" to "Jugada: {1}", "pt" to "Jogada: {1}",
            "fr" to "Coup : {1}", "de" to "Zug: {1}", "tr" to "Hamle: {1}",
            "zh" to "走法：{1}"
        ),
        "moveSearch" to mapOf(
            "ru" to "Ход: поиск…", "en" to "Move: searching…",
            "es" to "Jugada: buscando…", "pt" to "Jogada: procurando…",
            "fr" to "Coup : recherche…", "de" to "Zug: Suche…", "tr" to "Hamle: aranıyor…",
            "zh" to "走法：搜索中…"
        ),
        "moveEngineError" to mapOf(
            "ru" to "Ход: ошибка движка", "en" to "Move: engine error",
            "es" to "Jugada: error del motor", "pt" to "Jogada: erro do motor",
            "fr" to "Coup : erreur du moteur", "de" to "Zug: Engine-Fehler",
            "tr" to "Hamle: motor hatası",
            "zh" to "走法：引擎错误"
        ),
        "moveNone" to mapOf(
            "ru" to "Ход: —", "en" to "Move: —", "es" to "Jugada: —", "pt" to "Jogada: —",
            "fr" to "Coup : —", "de" to "Zug: —", "tr" to "Hamle: —",
            "zh" to "走法：—"
        ),
        "summaryOpponent" to mapOf(
            "ru" to "ход соперника", "en" to "opponent's turn", "es" to "turno del rival",
            "pt" to "vez do adversário", "fr" to "tour de l'adversaire", "de" to "Gegner am Zug",
            "tr" to "rakibin sırası",
            "zh" to "轮到对手"
        ),
        "summarySearch" to mapOf(
            "ru" to "поиск…", "en" to "searching…", "es" to "buscando…", "pt" to "procurando…",
            "fr" to "recherche…", "de" to "Suche…", "tr" to "aranıyor…",
            "zh" to "搜索中…"
        ),
        "evalLabel" to mapOf(
            "ru" to "Оценка: {1}", "en" to "Score: {1}",
            "es" to "Evaluación: {1}", "pt" to "Avaliação: {1}",
            "fr" to "Évaluation : {1}", "de" to "Bewertung: {1}", "tr" to "Değerlendirme: {1}",
            "zh" to "评估：{1}"
        ),
        "evalMate" to mapOf(
            "ru" to "Оценка: мат", "en" to "Score: mate", "es" to "Evaluación: mate",
            "pt" to "Avaliação: mate", "fr" to "Évaluation : mat", "de" to "Bewertung: Matt",
            "tr" to "Değerlendirme: mat",
            "zh" to "评估：绝杀"
        ),
        "evalNone" to mapOf(
            "ru" to "Оценка: —", "en" to "Score: —", "es" to "Evaluación: —",
            "pt" to "Avaliação: —", "fr" to "Évaluation : —", "de" to "Bewertung: —",
            "tr" to "Değerlendirme: —",
            "zh" to "评估：—"
        ),
        "depthLabel" to mapOf(
            "ru" to "Глубина: {1} · {2} мс", "en" to "Depth: {1} · {2} ms",
            "es" to "Profundidad: {1} · {2} ms", "pt" to "Profundidade: {1} · {2} ms",
            "fr" to "Profondeur : {1} · {2} ms", "de" to "Tiefe: {1} · {2} ms",
            "tr" to "Derinlik: {1} · {2} ms",
            "zh" to "深度：{1} · {2} 毫秒"
        ),
        "depthLabelShort" to mapOf(
            "ru" to "Глубина: {1}", "en" to "Depth: {1}", "es" to "Profundidad: {1}",
            "pt" to "Profundidade: {1}", "fr" to "Profondeur : {1}", "de" to "Tiefe: {1}",
            "tr" to "Derinlik: {1}",
            "zh" to "深度：{1}"
        ),
        "depthNone" to mapOf(
            "ru" to "Глубина: —", "en" to "Depth: —", "es" to "Profundidad: —",
            "pt" to "Profundidade: —", "fr" to "Profondeur : —", "de" to "Tiefe: —",
            "tr" to "Derinlik: —",
            "zh" to "深度：—"
        ),
        "cdDrag" to mapOf(
            "ru" to "Перетащить панель", "en" to "Drag panel", "es" to "Arrastrar panel",
            "pt" to "Arrastar o painel", "fr" to "Faire glisser le panneau", "de" to "Panel ziehen",
            "tr" to "Paneli sürükle",
            "zh" to "拖动面板"
        ),
        "cdCollapse" to mapOf(
            "ru" to "Свернуть или развернуть", "en" to "Collapse or expand",
            "es" to "Contraer o expandir", "pt" to "Recolher ou expandir",
            "fr" to "Réduire ou agrandir", "de" to "Einklappen oder aufklappen",
            "tr" to "Daralt veya genişlet",
            "zh" to "折叠或展开"
        ),
        "cdFlip" to mapOf(
            "ru" to "Переключить очередь хода", "en" to "Switch turn",
            "es" to "Cambiar turno", "pt" to "Alternar vez",
            "fr" to "Changer qui joue", "de" to "Am Zug wechseln", "tr" to "Sırayı değiştir",
            "zh" to "切换行棋方"
        ),
        "cdOpen" to mapOf(
            "ru" to "Открыть приложение", "en" to "Open app",
            "es" to "Abrir la app", "pt" to "Abrir o app",
            "fr" to "Ouvrir l'application", "de" to "App öffnen", "tr" to "Uygulamayı aç",
            "zh" to "打开应用"
        ),
        "cdRestart" to mapOf(
            "ru" to "Перезапустить распознавание", "en" to "Restart recognition",
            "es" to "Reiniciar reconocimiento", "pt" to "Reiniciar o reconhecimento",
            "fr" to "Relancer la reconnaissance", "de" to "Erkennung neu starten",
            "tr" to "Tanımayı yeniden başlat", "zh" to "重新开始识别"
        ),
        "cdStop" to mapOf(
            "ru" to "Остановить анализ", "en" to "Stop analysis",
            "es" to "Detener análisis", "pt" to "Parar a análise",
            "fr" to "Arrêter l'analyse", "de" to "Analyse stoppen", "tr" to "Analizi durdur",
            "zh" to "停止分析"
        ),

        // ----- Capture notification -----
        "notifChannelName" to mapOf(
            "ru" to "Захват экрана", "en" to "Screen capture",
            "es" to "Captura de pantalla", "pt" to "Captura de tela",
            "fr" to "Capture d'écran", "de" to "Bildschirmaufnahme", "tr" to "Ekran yakalama",
            "zh" to "屏幕录制"
        ),
        "notifChannelDesc" to mapOf(
            "ru" to "Анализ доски и рекомендуемый ход", "en" to "Board analysis and recommended move",
            "es" to "Análisis del tablero y jugada recomendada", "pt" to "Análise do tabuleiro e jogada recomendada",
            "fr" to "Analyse du plateau et coup recommandé", "de" to "Brettanalyse und empfohlener Zug",
            "tr" to "Tahta analizi ve önerilen hamle",
            "zh" to "棋盘分析与推荐走法"
        ),
        "notifContent" to mapOf(
            "ru" to "Анализ доски активен", "en" to "Board analysis active",
            "es" to "Análisis del tablero activo", "pt" to "Análise do tabuleiro ativa",
            "fr" to "Analyse du plateau active", "de" to "Brettanalyse aktiv",
            "tr" to "Tahta analizi aktif",
            "zh" to "棋盘分析进行中"
        ),
        "notifStop" to mapOf(
            "ru" to "Остановить", "en" to "Stop", "es" to "Detener", "pt" to "Parar",
            "fr" to "Arrêter", "de" to "Stoppen", "tr" to "Durdur",
            "zh" to "停止"
        ),

        // ----- Service / capture errors -----
        "errOverlay" to mapOf(
            "ru" to "Нет разрешения на показ поверх других окон",
            "en" to "No permission to draw over other apps",
            "es" to "Sin permiso para mostrarse sobre otras apps",
            "pt" to "Sem permissão para exibir sobre outros apps",
            "fr" to "Pas d'autorisation d'afficher par-dessus les autres applications",
            "de" to "Keine Berechtigung, über anderen Apps zu zeichnen",
            "tr" to "Diğer uygulamaların üzerinde gösterme izni yok",
            "zh" to "没有悬浮窗权限"
        ),
        "errProjection" to mapOf(
            "ru" to "Не удалось получить доступ к захвату экрана",
            "en" to "Could not access screen capture",
            "es" to "No se pudo acceder a la captura de pantalla",
            "pt" to "Não foi possível acessar a captura de tela",
            "fr" to "Impossible d'accéder à la capture d'écran",
            "de" to "Zugriff auf Bildschirmaufnahme fehlgeschlagen",
            "tr" to "Ekran yakalamaya erişilemedi",
            "zh" to "无法获取录制屏幕权限"
        ),
        "errOverlays" to mapOf(
            "ru" to "Не удалось показать плавающие окна: {1}",
            "en" to "Could not show floating windows: {1}",
            "es" to "No se pudieron mostrar las ventanas flotantes: {1}",
            "pt" to "Não foi possível mostrar as janelas flutuantes: {1}",
            "fr" to "Impossible d'afficher les fenêtres flottantes : {1}",
            "de" to "Schwebende Fenster konnten nicht angezeigt werden: {1}",
            "tr" to "Yüzen pencereler gösterilemedi: {1}",
            "zh" to "无法显示悬浮窗：{1}"
        ),
        "errCaptureStart" to mapOf(
            "ru" to "Не удалось запустить захват экрана: {1}",
            "en" to "Could not start screen capture: {1}",
            "es" to "No se pudo iniciar la captura de pantalla: {1}",
            "pt" to "Não foi possível iniciar a captura de tela: {1}",
            "fr" to "Impossible de démarrer la capture d'écran : {1}",
            "de" to "Bildschirmaufnahme konnte nicht gestartet werden: {1}",
            "tr" to "Ekran yakalama başlatılamadı: {1}",
            "zh" to "无法启动屏幕录制：{1}"
        ),
        "errCaptureResize" to mapOf(
            "ru" to "Не удалось изменить размер захвата: {1}",
            "en" to "Could not resize capture: {1}",
            "es" to "No se pudo cambiar el tamaño de la captura: {1}",
            "pt" to "Não foi possível redimensionar a captura: {1}",
            "fr" to "Impossible de redimensionner la capture : {1}",
            "de" to "Größe der Aufnahme konnte nicht geändert werden: {1}",
            "tr" to "Yakalama yeniden boyutlandırılamadı: {1}",
            "zh" to "无法调整录制尺寸：{1}"
        ),
        "errFrame" to mapOf(
            "ru" to "Сбой захвата кадра: {1}", "en" to "Frame capture failure: {1}",
            "es" to "Fallo al capturar el fotograma: {1}", "pt" to "Falha ao capturar o quadro: {1}",
            "fr" to "Échec de la capture d'image : {1}", "de" to "Bildaufnahme fehlgeschlagen: {1}",
            "tr" to "Kare yakalama hatası: {1}",
            "zh" to "帧采集失败：{1}"
        ),
        "errUnexpectedFormat" to mapOf(
            "ru" to "Неожиданный формат кадра (pixelStride={1})",
            "en" to "Unexpected frame format (pixelStride={1})",
            "es" to "Formato de fotograma inesperado (pixelStride={1})",
            "pt" to "Formato de quadro inesperado (pixelStride={1})",
            "fr" to "Format d'image inattendu (pixelStride={1})",
            "de" to "Unerwartetes Bildformat (pixelStride={1})",
            "tr" to "Beklenmeyen kare biçimi (pixelStride={1})",
            "zh" to "帧格式异常（pixelStride={1}）"
        ),
        "errIncomplete" to mapOf(
            "ru" to "Неполный кадр захвата", "en" to "Incomplete capture frame",
            "es" to "Fotograma de captura incompleto", "pt" to "Quadro de captura incompleto",
            "fr" to "Image capturée incomplète", "de" to "Unvollständiges Aufnahmebild",
            "tr" to "Eksik yakalama karesi",
            "zh" to "采集帧不完整"
        ),
        "errBadArgs" to mapOf(
            "ru" to "Ожидается JSON-строка настроек", "en" to "Expected a JSON settings string",
            "es" to "Se esperaba una cadena JSON de ajustes", "pt" to "Era esperada uma string JSON de configurações",
            "fr" to "Chaîne JSON de paramètres attendue", "de" to "JSON-String erwartet",
            "tr" to "JSON ayar dizesi bekleniyor",
            "zh" to "应为 JSON 格式的设置字符串"
        ),
        "errBadPosition" to mapOf(
            "ru" to "Некорректная позиция", "en" to "Invalid position",
            "es" to "Posición no válida", "pt" to "Posição inválida",
            "fr" to "Position invalide", "de" to "Ungültige Stellung", "tr" to "Geçersiz pozisyon",
            "zh" to "无效局面"
        ),
        "errGeneric" to mapOf(
            "ru" to "ошибка", "en" to "error",
            "es" to "error", "pt" to "erro",
            "fr" to "erreur", "de" to "Fehler", "tr" to "hata",
            "zh" to "错误"
        )
    )
}
