import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants.dart';
import '../core/storage_service.dart';
import '../providers/settings_provider.dart';
import '../providers/auth_provider.dart';
import '../i18n/app_localizations.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.settings),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppLayout.paddingLg),
        child: Column(
          children: [
            Consumer(builder: (context, ref, _) {
              final auth = ref.watch(authProvider);
              return Column(children: [
                ListTile(
                  leading: Icon(auth.isAuthenticated ? Icons.person : Icons.person_outline,
                    color: const Color(0xFF6C63FF)),
                  title: Text(auth.isAuthenticated ? (auth.displayName ?? auth.email ?? AppLocalizations.of(context)!.userSection) : AppLocalizations.of(context)!.loginAccount),
                  subtitle: Text(
                    auth.isAuthenticated ? (auth.email ?? '') : '${AppLocalizations.of(context)!.bindEmail}，${AppLocalizations.of(context)!.syncData}',
                    style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                  ),
                  trailing: auth.isAuthenticated
                    ? TextButton(
                        onPressed: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text('退出登录'),
                              content: const Text('退出后数据不会丢失，可以随时重新登录。确定退出吗？'),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
                                TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('退出', style: TextStyle(color: Colors.red))),
                              ],
                            ),
                          );
                          if (confirmed == true) {
                            await ref.read(authProvider.notifier).logout();
                          }
                        },
                        child: const Text('退出', style: TextStyle(color: Colors.red, fontSize: 13)),
                      )
                    : const Icon(Icons.chevron_right, color: Color(0xFFCBD5E1)),
                  onTap: auth.isAuthenticated ? null : () => context.push('/login'),
                ),
                const Divider(height: 1, color: AppColors.border),
              ]);
            }),
            _SettingTile(
              icon: Icons.volume_up_rounded,
              title: AppLocalizations.of(context)!.sound,
              subtitle: AppLocalizations.of(context)!.soundDesc,
              value: settings.soundEnabled,
              onChanged: (_) => ref.read(settingsProvider.notifier).toggleSound(),
            ),
            const Divider(height: 1, color: AppColors.border),
            _SettingTile(
              icon: Icons.vibration_rounded,
              title: AppLocalizations.of(context)!.vibration,
              subtitle: AppLocalizations.of(context)!.vibrationDesc,
              value: settings.hapticEnabled,
              onChanged: (_) =>
                  ref.read(settingsProvider.notifier).toggleHaptic(),
            ),
            const Divider(height: 1, color: AppColors.border),
            ListTile(
              leading: const Icon(Icons.auto_awesome, color: Color(0xFF8B5CF6)),
              title: Text(AppLocalizations.of(context)!.member),
              subtitle: Text(AppLocalizations.of(context)!.memberDesc, style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
              trailing: const Icon(Icons.chevron_right, color: Color(0xFFCBD5E1)),
              onTap: () => context.push('/pro'),
            ),
            const Divider(height: 1, color: AppColors.border),
            ListTile(
              leading: const Icon(Icons.science_outlined, color: Color(0xFF8B5CF6)),
              title: Text(AppLocalizations.of(context)!.scienceTitle),
              subtitle: Text(AppLocalizations.of(context)!.scienceDescription, style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
              trailing: const Icon(Icons.chevron_right, color: Color(0xFFCBD5E1)),
              onTap: () => context.push('/science'),
            ),
            const Divider(height: 1, color: AppColors.border),
            StatefulBuilder(
              builder: (context, setState) => _SettingTile(
                icon: Icons.notifications_outlined,
                title: AppLocalizations.of(context)!.dailyReminder,
                subtitle: AppLocalizations.of(context)!.reminderDesc,
                value: StorageService.instanceOrNull?.getNotificationsEnabled() ?? false,
                onChanged: (_) {
                  final current = StorageService.instanceOrNull?.getNotificationsEnabled() ?? false;
                  StorageService.instanceOrNull?.saveNotificationsEnabled(!current);
                  setState(() {});
                },
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            const Spacer(),
            Text(
              '${AppLocalizations.of(context)!.appName} v1.0.0',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppLayout.paddingLg),
          ],
        ),
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SettingTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: Icon(icon, color: AppColors.textSecondary),
        title: Text(title),
        subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodyMedium),
        trailing: Switch.adaptive(
          value: value,
          activeTrackColor: AppColors.primary,
          onChanged: onChanged,
        ),
      ),
    );
  }
}
