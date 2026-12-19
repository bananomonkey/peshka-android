import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../i18n/strings.dart';
import '../models.dart';
import '../services/analysis_bridge.dart';
import 'language_providers.dart';

final analysisBridgeProvider = Provider<AnalysisBridge>((ref) {
  return NativeAnalysisBridge();
});

final analysisProvider = NotifierProvider<AnalysisNotifier, AnalysisState>(
  AnalysisNotifier.new,
);

/// Flutter-side view of the native AnalysisController.
///
/// All analysis, stabilization, engine calls and overlay updates happen in
/// Android; this notifier only mirrors native state and sends user commands.
class AnalysisNotifier extends Notifier<AnalysisState> {
  AnalysisBridge get _bridge => ref.read(analysisBridgeProvider);
  AppStrings get _strings => ref.read(stringsProvider);

  @override
  AnalysisState build() {
    final bridge = ref.watch(analysisBridgeProvider);
    var disposed = false;
    final stateSub = bridge.states.listen((raw) {
      if (!disposed) _applyState(raw);
    }, onError: (_) {});
    final permissionSub = bridge.permissionEvents.listen((event) {
      if (!disposed) _onPermissionEvent(event);
    }, onError: (_) {});
    // Keep the native panel language in sync with the app language.
    ref.listen<String>(languageProvider, (previous, next) {
      if (previous != next) _bridge.setLanguage(next).catchError((_) {});
    });
    ref.onDispose(() {
      disposed = true;
      stateSub.cancel();
      permissionSub.cancel();
    });
    Future.microtask(() async {
      // Sync the native panel/notification language with the stored choice
      // even before the user opens Settings (e.g. right after onboarding).
      try {
        await bridge.setLanguage(ref.read(languageProvider));
      } catch (_) {}
      try {
        final raw = await bridge.getState();
        if (!disposed) _applyState(raw);
      } catch (_) {
        if (!disposed) {
          _showNotice(_strings.noticeStateLoadFailed);
        }
      }
    });
    return AnalysisState.initial();
  }

  void _applyState(String raw) {
    try {
      final parsed = AnalysisState.fromNativeJson(raw);
      final previous = state;
      state = parsed.copyWith(
        notice: previous.notice,
        noticeSeq: previous.noticeSeq,
      );
    } catch (_) {
      // Ignore malformed native frames; the next state event replaces them.
    }
  }

  void _onPermissionEvent(Map<String, dynamic> event) {
    final strings = _strings;
    final message = switch (event['event']) {
      'started' => strings.noticeStarted,
      'overlay_denied' => strings.noticeOverlayDenied,
      'capture_denied' => strings.noticeCaptureDenied,
      'service_error' => strings.noticeServiceError,
      _ => null,
    };
    if (message != null) _showNotice(message);
  }

  void _showNotice(String message) {
    state = state.copyWith(notice: message, noticeSeq: state.noticeSeq + 1);
  }

  Future<void> _guard(Future<void> Function() action, String errorText) async {
    try {
      await action();
    } catch (_) {
      _showNotice(errorText);
    }
  }

  Future<void> startAnalysis() =>
      _guard(_bridge.startAnalysis, _strings.noticeStartFailed);

  Future<void> stopAnalysis() =>
      _guard(_bridge.stopAnalysis, _strings.noticeStopFailed);

  Future<void> updateSettings(Map<String, dynamic> patch) async {
    state = state.copyWith(settings: state.settings.applyPatch(patch));
    if (patch.containsKey('language')) {
      final code = patch['language']?.toString() ?? 'ru';
      ref.read(languageProvider.notifier).setLanguage(code);
    }
    await _guard(
      () => _bridge.updateSettings(jsonEncode(patch)),
      _strings.noticeSaveSettingsFailed,
    );
  }

  Future<void> setTurnOverride(String? turn) => _guard(
    () => _bridge.setTurnOverride(turn),
    _strings.noticeTurnOverrideFailed,
  );

  Future<bool> openAccessibilitySettings() async {
    try {
      return await _bridge.openAccessibilitySettings();
    } catch (_) {
      return false;
    }
  }

  Future<void> openDraughts() async {
    try {
      final ok = await _bridge.openUrl('https://draughts.io/');
      if (!ok) _showNotice(_strings.noticeOpenBrowserFailed);
    } catch (_) {
      _showNotice(_strings.noticeOpenBrowserFailed);
    }
  }
}
