import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../i18n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants.dart';
import '../models/achievement.dart';
import '../providers/achievement_provider.dart';

class AchievementScreen extends ConsumerWidget {
  const AchievementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final achievements = ref.watch(achievementProvider);
    final unlocked = achievements.values.where((a) => a.unlocked).length;
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.achievements),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.text,
      ),
      body: Column(children: [
        // Summary
        Container(
          padding: const EdgeInsets.all(20),
          margin: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF6C63FF), Color(0xFF8B5CF6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('🏆', style: TextStyle(fontSize: 32)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$unlocked / ${allAchievements.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    AppLocalizations.of(context)!.unlocked,
                    style: TextStyle(
                      color: Colors.white.withAlpha(180),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        // Achievement list
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: allAchievements.length,
            separatorBuilder: (_, _) =>
                const Divider(height: 1, color: AppColors.border),
            itemBuilder: (_, i) {
              final def = allAchievements[i];
              final ach = achievements[def.id];
              final isUnlocked = ach?.unlocked ?? false;
              return ListTile(
                leading: Icon(
                  isUnlocked ? Icons.check_circle : Icons.lock_outline,
                  color: isUnlocked
                      ? AppColors.success
                      : AppColors.textSecondary,
                ),
                title: Text(
                  def.localizedTitle(l10n),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: isUnlocked ? AppColors.text : AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
                subtitle: Text(
                  def.localizedDescription(l10n),
                  style:
                      const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                trailing: isUnlocked
                    ? Icon(Icons.auto_awesome,
                        size: 16, color: AppColors.warning)
                    : null,
              );
            },
          ),
        ),
      ]),
    );
  }
}
