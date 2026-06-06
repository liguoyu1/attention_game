import 'package:flutter/material.dart';
import '../core/constants.dart';
import '../models/game_mode.dart';
import '../game/game_shell.dart';

class GameScreen extends StatelessWidget {
  final GameMode mode;
  final int level;
  final bool isDaily;
  final bool isAssessment;
  final GameVariant variant;

  const GameScreen({
    super.key,
    required this.mode,
    required this.level,
    this.isDaily = false,
    this.isAssessment = false,
    this.variant = GameVariants.standard,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: GameShell(
        mode: mode,
        level: level,
        isDaily: isDaily,
        isAssessment: isAssessment,
        variant: variant,
      ),
    );
  }
}
