import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../i18n/strings.dart';
import '../models.dart';
import '../state/analysis_providers.dart';
import '../state/language_providers.dart';
import '../widgets/board_view.dart';
import '../widgets/common.dart';

class AnalysisScreen extends ConsumerWidget {
  const AnalysisScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(analysisProvider);
    final notifier = ref.read(analysisProvider.notifier);
    final rec = state.recommendation;
    final logical = state.resolvedLogicalCells;
    final hasPosition = state.hasRecognizedPosition;
    final needsTurn =
        state.active && (state.needsManualTurn || state.turn == 'unknown');
    final strings = ref.watch(stringsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StatusCard(state: state, notifier: notifier, strings: strings),
          if (needsTurn) _ManualTurnCard(notifier: notifier, strings: strings),
          _PositionCard(
            state: state,
            logical: logical,
            path: state.hintHidden
                ? const <int>[]
                : (rec?.path ?? const <int>[]),
            hasPosition: hasPosition,
            strings: strings,
          ),
          if (state.hintHidden)
            _HintHiddenCard(strings: strings)
          else
            _RecommendationCard(state: state, rec: rec, strings: strings),
          const SizedBox(height: 4),
          OutlinedButton.icon(
            onPressed: notifier.openDraughts,
            icon: const Icon(Icons.open_in_browser),
            label: Text(strings.openDraughts),
            style: OutlinedButton.styleFrom(
              foregroundColor: kAccent,
              side: BorderSide(color: kAccent.withValues(alpha: 0.55)),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            strings.localNote,
            textAlign: TextAlign.center,
            style: const TextStyle(color: kMuted, fontSize: 12, height: 1.35),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.state,
    required this.notifier,
    required this.strings,
  });

  final AnalysisState state;
  final AnalysisNotifier notifier;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final title = state.active ? strings.analysisActive : strings.analysisStopped;
    final statusLine = strings.statusText(state.statusText.trim());
    final showStatusLine = statusLine.isNotEmpty && statusLine != title;
    final accent = state.active ? kSuccess : kMuted;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                  border: Border.all(color: accent.withValues(alpha: 0.35)),
                ),
                child: Icon(
                  state.active ? Icons.graphic_eq_rounded : Icons.pause_rounded,
                  color: accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      strings.statusText(state.captureStatus),
                      style: const TextStyle(color: kMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (state.active)
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(left: 8),
                  decoration: BoxDecoration(
                    color: kSuccess,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: kSuccess.withValues(alpha: 0.55),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (showStatusLine) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: kCardAlt,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: kBorder),
              ),
              child: Text(
                statusLine,
                style: const TextStyle(fontSize: 13, height: 1.3),
              ),
            ),
          ],
          if (state.error != null && state.error!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: kDanger.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: kDanger.withValues(alpha: 0.45)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.error_outline, color: kDanger, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      state.error!,
                      style: const TextStyle(
                        color: Color(0xFFFFC7C7),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: state.active ? null : notifier.startAnalysis,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(strings.startAnalysis),
                  style: FilledButton.styleFrom(
                    backgroundColor: kAccent,
                    foregroundColor: const Color(0xFF1B1A14),
                    disabledBackgroundColor: kCardAlt,
                    disabledForegroundColor: kMuted,
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: state.active ? notifier.stopAnalysis : null,
                  icon: const Icon(Icons.stop_rounded),
                  label: Text(strings.stop),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: kDanger,
                    side: BorderSide(
                      color: state.active
                          ? kDanger.withValues(alpha: 0.55)
                          : kBorder,
                    ),
                    disabledForegroundColor: kMuted,
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            strings.permissionNote,
            style: const TextStyle(color: kMuted, fontSize: 11, height: 1.3),
          ),
        ],
      ),
    );
  }
}

class _ManualTurnCard extends StatelessWidget {
  const _ManualTurnCard({required this.notifier, required this.strings});

  final AnalysisNotifier notifier;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.help_outline, color: kAccent, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  strings.turnUnknownTitle,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            strings.chooseTurn,
            style: const TextStyle(color: kMuted, fontSize: 12, height: 1.35),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              FilledButton.tonalIcon(
                onPressed: () => notifier.setTurnOverride('white'),
                icon: const Icon(Icons.circle, size: 14, color: Colors.white),
                label: Text(strings.whiteToMove),
              ),
              FilledButton.tonalIcon(
                onPressed: () => notifier.setTurnOverride('black'),
                icon: const Icon(Icons.circle, size: 14, color: Colors.black),
                label: Text(strings.blackToMove),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PositionCard extends StatelessWidget {
  const _PositionCard({
    required this.state,
    required this.logical,
    required this.path,
    required this.hasPosition,
    required this.strings,
  });

  final AnalysisState state;
  final List<String> logical;
  final List<int> path;
  final bool hasPosition;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final sideSuffix = state.userSide == 'auto'
        ? strings.sideAuto.toLowerCase()
        : strings.manualSuffix;
    final confidenceText = state.confidence > 0
        ? '${(state.confidence * 100).round()}%'
        : '—';
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(
            strings.position,
            trailing: Pill(
              label: hasPosition ? strings.recognized : strings.noData,
              color: hasPosition ? kSuccess : kMuted,
              filled: hasPosition,
            ),
          ),
          _InfoLine(
            icon: Icons.person_outline,
            text: '${strings.yourSide} ${strings.side(state.resolvedUserSide, capitalized: true)} · $sideSuffix',
          ),
          const SizedBox(height: 4),
          _InfoLine(
            icon: Icons.swap_horiz,
            text: state.needsManualTurn || state.turn == 'unknown'
                ? '${strings.turnQueue} ${strings.turnUndetermined}'
                : '${strings.turnQueue} ${strings.turn(state.turn, capitalized: true)}',
          ),
          const SizedBox(height: 4),
          _InfoLine(
            icon: Icons.verified_outlined,
            text: '${strings.confidenceLabel} $confidenceText',
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Stack(
              children: [
                BoardView(cells: logical, path: path),
                if (!hasPosition)
                  Positioned.fill(
                    child: ColoredBox(
                      color: const Color(0xAA0F1319),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            state.active
                                ? strings.recognitionFailed
                                : strings.positionNotRecognized,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Color(0xFFE4E8EF),
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: kMuted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 13, color: Color(0xFFD5DBE5)),
          ),
        ),
      ],
    );
  }
}

class _HintHiddenCard extends StatelessWidget {
  const _HintHiddenCard({required this.strings});

  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: kMuted.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.visibility_off_outlined,
              color: kMuted,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.opponentTurn,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  strings.hintHiddenText,
                  style: const TextStyle(color: kMuted, fontSize: 12, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({
    required this.state,
    required this.rec,
    required this.strings,
  });

  final AnalysisState state;
  final MoveRecommendation? rec;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) {
    final engineColor = switch (state.engineStatus) {
      'searching' => kAccent,
      'ready' => kSuccess,
      'error' => kDanger,
      _ => kMuted,
    };
    final trailing = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (state.engineStatus == 'searching') ...[
          const SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 8),
        ],
        Pill(
          label: strings.engine(state.engineStatus),
          color: engineColor,
          filled: state.engineStatus == 'ready',
        ),
      ],
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionTitle(strings.recommendationTitle, trailing: trailing),
          if (rec != null) ...[
            Text(
              rec!.display,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: kAccent,
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
            if (rec!.notation.isNotEmpty && rec!.notation != rec!.display) ...[
              const SizedBox(height: 4),
              Text(
                '${strings.notationLabel} ${rec!.notation}',
                style: const TextStyle(color: kMuted, fontSize: 12),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (rec!.captures.isNotEmpty)
                  Pill(
                    label: '${strings.capturesLabel} ${rec!.captures.length}',
                    icon: Icons.bolt,
                    color: kAccent,
                  ),
                if (rec!.promoted)
                  Pill(
                    label: strings.promotionPill,
                    icon: Icons.auto_awesome,
                    color: kSuccess,
                  ),
                if (rec!.mate)
                  Pill(
                    label: strings.matePill,
                    icon: Icons.emoji_events,
                    color: kDanger,
                  ),
                if (!rec!.completed)
                  Pill(label: strings.timeLimitPill, color: kMuted),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 22,
              runSpacing: 10,
              children: [
                _Metric(label: strings.depthLabel, value: '${rec!.depth}'),
                _Metric(
                  label: strings.scoreLabel,
                  value: rec!.mate ? strings.mateShort : rec!.formattedScore,
                ),
                _Metric(label: strings.nodesLabel, value: formatNodes(rec!.nodes)),
                _Metric(
                  label: strings.searchTimeLabel,
                  value: '${rec!.elapsedMs} ${strings.ms}',
                ),
              ],
            ),
          ] else if (state.engineStatus == 'searching') ...[
            Row(
              children: [
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text(strings.searchingMove)),
              ],
            ),
          ] else if (state.engineError != null) ...[
            Text(
              '${strings.engineError} ${state.engineError}',
              style: const TextStyle(color: kDanger, fontSize: 13),
            ),
          ] else ...[
            Text(
              state.needsManualTurn
                  ? strings.chooseTurnToSearch
                  : state.active
                  ? strings.moveAppearsWhenStable
                  : strings.startAndOpen,
              style: const TextStyle(color: kMuted, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label, style: const TextStyle(color: kMuted, fontSize: 11)),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
