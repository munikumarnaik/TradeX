import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/repositories/settings_repository.dart';
import '../shell/home_shell.dart';
import 'onboarding_screen.dart';
import 'splash_screen.dart';

enum _Stage { splash, onboarding, home }

/// Decides what the user sees on launch: splash → (first run only)
/// onboarding → app. Stages cross-fade.
class AppGate extends StatefulWidget {
  const AppGate({
    super.key,
    required this.settings,
    this.showSplash = true,
    this.splashDuration = const Duration(milliseconds: 2600),
  });

  final SettingsRepository settings;
  final bool showSplash;
  final Duration splashDuration;

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  late _Stage _stage;
  Timer? _splashTimer;

  @override
  void initState() {
    super.initState();
    if (widget.showSplash) {
      _stage = _Stage.splash;
      _splashTimer = Timer(widget.splashDuration, _afterSplash);
    } else {
      _stage = _firstStageAfterSplash;
    }
  }

  _Stage get _firstStageAfterSplash =>
      widget.settings.hasCompletedOnboarding ? _Stage.home : _Stage.onboarding;

  void _afterSplash() => setState(() => _stage = _firstStageAfterSplash);

  void _finishOnboarding() {
    widget.settings.markOnboardingComplete();
    setState(() => _stage = _Stage.home);
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 650),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: switch (_stage) {
        _Stage.splash => SplashScreen(
            key: const ValueKey('splash'),
            duration: widget.splashDuration,
          ),
        _Stage.onboarding => OnboardingScreen(
            key: const ValueKey('onboarding'),
            onFinished: _finishOnboarding,
          ),
        _Stage.home => const HomeShell(key: ValueKey('home')),
      },
    );
  }
}
