import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'screens/onboarding_screen.dart';
import 'state/language_providers.dart';

export 'app.dart' show CheckersAiApp;

void main() {
  runApp(const ProviderScope(child: CheckersAiRoot()));
}

/// Decides between the first-run language onboarding and the main shell.
class CheckersAiRoot extends StatelessWidget {
  const CheckersAiRoot({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Peshka',
      debugShowCheckedModeBanner: false,
      home: _FirstRunGate(),
    );
  }
}

class _FirstRunGate extends ConsumerStatefulWidget {
  const _FirstRunGate();

  @override
  ConsumerState<_FirstRunGate> createState() => _FirstRunGateState();
}

class _FirstRunGateState extends ConsumerState<_FirstRunGate> {
  bool _resolved = false;
  bool _showOnboarding = false;

  @override
  void initState() {
    super.initState();
    _checkFirstRun();
  }

  Future<void> _checkFirstRun() async {
    final stored = await LanguageController.hasStoredLanguage();
    if (!mounted) return;
    setState(() {
      _resolved = true;
      _showOnboarding = !stored;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_resolved) {
      // Blank frame while checking storage (one frame in production).
      return const SizedBox.shrink();
    }
    if (_showOnboarding) {
      return LanguageOnboardingScreen(
        onDone: () => setState(() => _showOnboarding = false),
      );
    }
    return const CheckersAiApp();
  }
}
