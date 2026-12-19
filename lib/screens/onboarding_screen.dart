import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app.dart';
import '../i18n/strings.dart';
import '../state/language_providers.dart';
import '../widgets/common.dart';

/// Full-screen language picker shown on the very first launch. The user picks
/// a language once; afterwards it is stored and the app opens on the Analysis
/// tab. In tests (no SharedPreferences) the stored value is absent but the
/// onboarding is skipped to keep the suite deterministic.
class LanguageOnboardingScreen extends ConsumerWidget {
  const LanguageOnboardingScreen({super.key, this.onDone});

  /// Called after the language has been picked; when null, opens the main app.
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(languageProvider);
    final controller = ref.read(languageProvider.notifier);
    return Scaffold(
      backgroundColor: kBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 2),
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: kAccent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(Icons.grid_on_rounded, color: kAccent, size: 40),
              ),
              const SizedBox(height: 20),
              const Text(
                'Peshka',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                ref.read(stringsProvider).chooseLanguageTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(color: kMuted, fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  ref.read(stringsProvider).fairPlayNote,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: kMuted,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ),
              const Spacer(flex: 2),
              for (final lang in AppLanguage.all)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: FilledButton.tonalIcon(
                    onPressed: () async {
                      await controller.setLanguage(lang.code);
                      if (!context.mounted) return;
                      if (onDone != null) {
                        onDone!();
                      } else {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute<void>(
                            builder: (_) => const CheckersAiApp(),
                          ),
                        );
                      }
                    },
                    icon: Icon(
                      Icons.check_circle,
                      size: 18,
                      color: current == lang.code ? kAccent : kMuted,
                    ),
                    label: Text(
                      lang.localName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: kCardAlt,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: current == lang.code
                              ? kAccent
                              : kBorder,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

}
