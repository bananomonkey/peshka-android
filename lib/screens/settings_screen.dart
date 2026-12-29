import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../i18n/strings.dart';
import '../models.dart';
import '../state/analysis_providers.dart';
import '../state/language_providers.dart';
import '../widgets/common.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static List<_PerfPreset> _perfPresets(AppStrings strings) => [
    _PerfPreset(strings.presetFiveMinutes, 4, 14, 1500),
    _PerfPreset(strings.presetFastMove, 3, 10, 800),
    _PerfPreset(strings.presetMaxAccuracy, 5, 20, 3000),
  ];

  static const List<int> _presetColors = [
    0xFFFFC857,
    0xFFFF6B6B,
    0xFF4FC3F7,
    0xFF69F0AE,
    0xFFFFFFFF,
    0xFFE040FB,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(analysisProvider);
    final settings = state.settings;
    final notifier = ref.read(analysisProvider.notifier);
    final strings = ref.watch(stringsProvider);
    final hue = HSVColor.fromColor(opaqueColor(settings.arrowColor)).hue;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionTitle(
                strings.languageTitle,
                subtitle: strings.languageSubtitle,
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final lang in AppLanguage.all)
                    ChoiceChip(
                      label: Text(lang.localName),
                      selected: strings.code == lang.code,
                      onSelected: (_) =>
                          notifier.updateSettings({'language': lang.code}),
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
              SectionTitle(
                strings.yourSideTitle,
                subtitle: strings.yourSideSubtitle,
              ),
              SegmentedButton<SideSetting>(
                segments: [
                  for (final side in SideSetting.values)
                    ButtonSegment<SideSetting>(
                      value: side,
                      label: Text(sideLabel(side, strings)),
                    ),
                ],
                selected: {settings.side},
                showSelectedIcon: false,
                onSelectionChanged: (selection) {
                  if (selection.isNotEmpty) {
                    notifier.updateSettings({'side': selection.first.wire});
                  }
                },
              ),
              const SizedBox(height: 10),
              Text(
                strings.sideAutoHint,
                style: const TextStyle(
                  color: kMuted,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionTitle(
                strings.autoPlayTitle,
                subtitle: strings.autoPlaySubtitle,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(strings.autoPlaySwitch),
                subtitle: Text(
                  state.accessibilityReady
                      ? strings.autoPlayActiveHint
                      : strings.autoPlayNeedAccessibility,
                  style: const TextStyle(color: kMuted, fontSize: 12),
                ),
                value: settings.autoPlay,
                onChanged: (value) =>
                    notifier.updateSettings({'autoPlay': value}),
              ),
              const SizedBox(height: 4),
              if (state.accessibilityReady)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        strings.accessibilityConnected,
                        style: const TextStyle(color: kSuccess, fontSize: 12),
                      ),
                    ),
                    const Icon(Icons.check_circle, color: kSuccess, size: 18),
                  ],
                )
              else
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.tonalIcon(
                    onPressed: () async {
                      final ok = await notifier.openAccessibilitySettings();
                      if (!ok && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(strings.openAccessibility)),
                        );
                      }
                    },
                    icon: const Icon(Icons.settings_accessibility),
                    label: Text(strings.openAccessibility),
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                strings.autoPlaySafetyNote,
                style: const TextStyle(
                  color: kMuted,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionTitle(strings.fairPlayTitle),
              Text(
                strings.fairPlayNote,
                style: const TextStyle(
                  color: kMuted,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionTitle(
                strings.floatingWindows,
                subtitle: strings.floatingWindowsSubtitle,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(strings.showPanelSwitch),
                subtitle: Text(
                  strings.showPanelHint,
                  style: const TextStyle(color: kMuted, fontSize: 12),
                ),
                value: settings.showPanel,
                onChanged: (value) =>
                    notifier.updateSettings({'showPanel': value}),
              ),
              const SizedBox(height: 4),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(strings.showArrowSwitch),
                subtitle: Text(
                  strings.showArrowHint,
                  style: const TextStyle(color: kMuted, fontSize: 12),
                ),
                value: settings.showArrow,
                onChanged: (value) =>
                    notifier.updateSettings({'showArrow': value}),
              ),
            ],
          ),
        ),
        AppCard(
          key: const ValueKey('panel_legend'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionTitle(
                strings.panelButtonsTitle,
                subtitle: strings.panelButtonsSubtitle,
              ),
              const SizedBox(height: 4),
              _PanelLegendRow(
                glyph: '⋮⋮',
                color: Color(0xFFB8C0CC),
                label: strings.panelButtonDrag,
              ),
              _PanelLegendRow(
                glyph: '▾/▸',
                color: Colors.white,
                label: strings.panelButtonCollapse,
              ),
              _PanelLegendRow(
                glyph: '⇄',
                color: const Color(0xFFB8C0CC),
                label: strings.panelButtonFlip,
              ),
              _PanelLegendRow(
                glyph: '↗',
                color: const Color(0xFFFFC857),
                label: strings.panelButtonOpen,
              ),
              _PanelLegendRow(
                glyph: '↻',
                color: const Color(0xFF4FC3F7),
                label: strings.panelButtonRestart,
              ),
              _PanelLegendRow(
                glyph: '■',
                color: const Color(0xFFFF6B6B),
                label: strings.panelButtonStop,
              ),
              const SizedBox(height: 6),
              Text(
                strings.panelLegendNote,
                style: const TextStyle(
                  color: kMuted,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionTitle(strings.arrowTitle, subtitle: strings.arrowSubtitle),
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: opaqueColor(settings.arrowColor),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white24),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${strings.colorLabel} ${colorHex(settings.arrowColor)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final color in _presetColors)
                    _ColorSwatch(
                      color: color,
                      selected:
                          (settings.arrowColor & 0xFFFFFF) ==
                          (color & 0xFFFFFF),
                      onTap: () =>
                          notifier.updateSettings({'arrowColor': color}),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              LabeledSlider(
                label: strings.hueLabel,
                valueText: colorHex(settings.arrowColor),
                value: hue,
                min: 0,
                max: 360,
                divisions: 36,
                onChanged: (value) {
                  final color = HSVColor.fromAHSV(
                    1.0,
                    value,
                    1.0,
                    1.0,
                  ).toColor();
                  final rgb = color.toARGB32() & 0xFFFFFF;
                  notifier.updateSettings({'arrowColor': 0xFF000000 | rgb});
                },
              ),
              const SizedBox(height: 4),
              LabeledSlider(
                label: strings.thicknessLabel,
                valueText: '${settings.arrowThickness.toStringAsFixed(0)} dp',
                value: settings.arrowThickness,
                min: 2,
                max: 16,
                divisions: 14,
                onChanged: (value) {
                  final rounded = value.roundToDouble();
                  notifier.updateSettings({'arrowThickness': rounded});
                },
              ),
              const SizedBox(height: 4),
              LabeledSlider(
                label: strings.opacityLabel,
                valueText: '${(settings.transparency * 100).round()}%',
                value: settings.transparency,
                min: 0,
                max: 0.85,
                divisions: 17,
                onChanged: (value) {
                  notifier.updateSettings({'arrowAlpha': 1.0 - value});
                },
              ),
            ],
          ),
        ),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionTitle(strings.perfTitle, subtitle: strings.perfSubtitle),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final preset in _perfPresets(strings))
                    FilterChip(
                      label: Text(preset.label),
                      selected:
                          settings.fps == preset.fps &&
                          settings.depth == preset.depth &&
                          settings.timeMs == preset.timeMs,
                      onSelected: (_) => notifier.updateSettings({
                        'fps': preset.fps,
                        'depth': preset.depth,
                        'timeMs': preset.timeMs,
                      }),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              LabeledSlider(
                label: strings.fpsLabel,
                valueText: '${settings.fps} ${strings.fpsUnit}',
                value: settings.fps.toDouble(),
                min: 2,
                max: 5,
                divisions: 3,
                onChanged: (value) {
                  notifier.updateSettings({'fps': value.round()});
                },
              ),
              const SizedBox(height: 4),
              LabeledSlider(
                label: strings.depthSliderLabel,
                valueText: '${settings.depth}',
                value: settings.depth.toDouble(),
                min: 1,
                max: 30,
                divisions: 29,
                onChanged: (value) {
                  notifier.updateSettings({'depth': value.round()});
                },
              ),
              const SizedBox(height: 4),
              LabeledSlider(
                label: strings.timeSliderLabel,
                valueText: '${(settings.timeMs / 1000).toStringAsFixed(1)} s',
                value: settings.timeMs.toDouble(),
                min: 200,
                max: 10000,
                divisions: 49,
                onChanged: (value) {
                  final ms = (value / 200).round() * 200;
                  notifier.updateSettings({'timeMs': ms});
                },
              ),
            ],
          ),
        ),
        const _UpdateCard(),
      ],
    );
  }

  String sideLabel(SideSetting side, AppStrings strings) => switch (side) {
    SideSetting.auto => strings.sideAuto,
    SideSetting.white => strings.sideWhite,
    SideSetting.black => strings.sideBlack,
  };
}

class _PanelLegendRow extends StatelessWidget {
  const _PanelLegendRow({
    required this.glyph,
    required this.color,
    required this.label,
  });

  final String glyph;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFF1A1D24),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white12),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                glyph,
                style: TextStyle(
                  color: color,
                  fontSize: glyph.length > 2 ? 13 : 18,
                  fontWeight: FontWeight.w600,
                  height: 1,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final int color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = color == 0xFFFFFFFF ? Colors.black : Colors.black87;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: opaqueColor(color),
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? Colors.white : Colors.white24,
            width: selected ? 2.5 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: opaqueColor(color).withValues(alpha: 0.45),
                    blurRadius: 8,
                  ),
                ]
              : null,
        ),
        child: selected ? Icon(Icons.check, size: 20, color: foreground) : null,
      ),
    );
  }
}

class _PerfPreset {
  const _PerfPreset(this.label, this.fps, this.depth, this.timeMs);

  final String label;
  final int fps;
  final int depth;
  final int timeMs;
}

class _UpdateCard extends ConsumerStatefulWidget {
  const _UpdateCard();

  @override
  ConsumerState<_UpdateCard> createState() => _UpdateCardState();
}

class _UpdateCardState extends ConsumerState<_UpdateCard> {
  bool _checking = false;
  bool _failed = false;
  String? _latestVersion;
  bool _updateAvailable = false;
  String _apkUrl = '';
  String _releaseUrl = '';

  Future<void> _check() async {
    if (_checking) return;
    setState(() {
      _checking = true;
      _failed = false;
    });
    String raw;
    try {
      raw = await ref.read(analysisBridgeProvider).checkForUpdate();
    } catch (_) {
      raw = '{"ok":false}';
    }
    Map<String, dynamic>? data;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) data = Map<String, dynamic>.from(decoded);
    } catch (_) {
      data = null;
    }
    if (!mounted) return;
    final result = data;
    setState(() {
      _checking = false;
      if (result == null || result['ok'] != true) {
        _failed = true;
        return;
      }
      _failed = false;
      _latestVersion = (result['latestVersion']?.toString() ?? '').trim();
      _updateAvailable = result['updateAvailable'] == true;
      _apkUrl = result['apkUrl']?.toString() ?? '';
      final release = result['releaseUrl']?.toString() ?? '';
      _releaseUrl = release.isNotEmpty
          ? release
          : 'https://github.com/bananamonkey/peshka-android/releases';
    });
  }

  Future<void> _open(String url) async {
    final strings = ref.read(stringsProvider);
    var ok = false;
    try {
      ok = await ref.read(analysisBridgeProvider).openUrl(url);
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(strings.noticeOpenBrowserFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    return AppCard(
      key: const ValueKey('update_card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(strings.updateTitle, subtitle: strings.updateSubtitle),
          if (_failed) ...[
            Text(
              strings.updateCheckFailed,
              style: const TextStyle(color: kDanger, fontSize: 13),
            ),
            const SizedBox(height: 8),
          ] else if (_latestVersion != null && !_updateAvailable) ...[
            Text(
              strings.upToDate.replaceAll('{1}', _latestVersion!),
              style: const TextStyle(color: kSuccess, fontSize: 13),
            ),
            const SizedBox(height: 8),
          ] else if (_latestVersion != null && _updateAvailable) ...[
            Text(
              strings.updateAvailable.replaceAll('{1}', _latestVersion!),
              style: const TextStyle(
                color: kAccent,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (_apkUrl.isNotEmpty)
                  FilledButton.tonalIcon(
                    key: const ValueKey('download_apk'),
                    onPressed: () => _open(_apkUrl),
                    icon: const Icon(Icons.download),
                    label: Text(strings.downloadApk),
                  ),
                OutlinedButton.icon(
                  key: const ValueKey('open_release'),
                  onPressed: () => _open(_releaseUrl),
                  icon: const Icon(Icons.open_in_new),
                  label: Text(strings.openRelease),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.tonalIcon(
              key: const ValueKey('check_updates'),
              onPressed: _checking ? null : _check,
              icon: _checking
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.system_update_alt),
              label: Text(
                _checking ? strings.checkingUpdates : strings.checkUpdates,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
