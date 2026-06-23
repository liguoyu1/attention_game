import 'dart:ui' show ImageFilter;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants.dart';
import '../core/storage_service.dart';
import '../providers/settings_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/locale_provider.dart';
import '../providers/debug_accounts_provider.dart';
import '../services/notification_service.dart';
import '../i18n/app_localizations.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final l = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.settings),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppLayout.paddingLg),
        child: Column(
          children: [
            Consumer(builder: (context, ref, _) {
              final auth = ref.watch(authProvider);
              return Column(children: [
                ListTile(
                  leading: Icon(auth.isAuthenticated ? Icons.person : Icons.person_outline,
                    color: const Color(0xFF6C63FF)),
                  title: Text(auth.isAuthenticated ? (auth.displayName ?? auth.email ?? l.userSection) : l.loginAccount),
                  subtitle: Text(
                    auth.isAuthenticated ? (auth.email ?? '') : '${l.bindEmail}，${l.syncData}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  trailing: auth.isAuthenticated
                    ? TextButton(
                        onPressed: () async {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text(l.logoutTitle),
                              content: Text(l.logoutConfirmMsg),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
                                TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l.logoutBtn, style: const TextStyle(color: Colors.red))),
                              ],
                            ),
                          );
                          if (confirmed == true) {
                            await ref.read(authProvider.notifier).logout();
                          }
                        },
                        child: Text(l.logoutBtn, style: const TextStyle(color: Colors.red, fontSize: 13)),
                      )
                    : const Icon(Icons.chevron_right, color: AppColors.disabled),
                  onTap: auth.isAuthenticated ? null : () => context.push('/login'),
                ),
                if (auth.isAuthenticated) ...[
                  const Divider(height: 1, color: AppColors.border),
                  ListTile(
                    leading: const Icon(Icons.delete_forever_outlined, color: AppColors.error),
                    title: Text(l.deleteAccount, style: const TextStyle(color: AppColors.error)),
                    subtitle: Text(l.deleteAccountWarning, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    onTap: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text(l.deleteAccount),
                          content: Text(l.deleteAccountConfirmMsg),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.cancel)),
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: Text(l.deleteAccountBtn, style: const TextStyle(color: Colors.red)),
                            ),
                          ],
                        ),
                      );
                      if (confirmed == true && context.mounted) {
                        await ref.read(authProvider.notifier).deleteAccount();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l.deleteAccountSuccess)),
                          );
                        }
                      }
                    },
                  ),
                ],
                const Divider(height: 1, color: AppColors.border),
              ]);
            }),
            _SettingTile(
              icon: Icons.volume_up_rounded,
              title: l.sound,
              subtitle: l.soundDesc,
              value: settings.soundEnabled,
              onChanged: (_) => ref.read(settingsProvider.notifier).toggleSound(),
            ),
            const Divider(height: 1, color: AppColors.border),
            _SettingTile(
              icon: Icons.vibration_rounded,
              title: l.vibration,
              subtitle: l.vibrationDesc,
              value: settings.hapticEnabled,
              onChanged: (_) =>
                  ref.read(settingsProvider.notifier).toggleHaptic(),
            ),
            const Divider(height: 1, color: AppColors.border),
            ListTile(
              leading: const Icon(Icons.science_outlined, color: AppColors.secondary),
              title: Text(l.scienceTitle),
              subtitle: Text(l.scienceDescription, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              trailing: const Icon(Icons.chevron_right, color: AppColors.disabled),
              onTap: () => context.push('/science'),
            ),
            const Divider(height: 1, color: AppColors.border),
            Consumer(
              builder: (context, ref, _) {
                final currentLocale = ref.watch(localeProvider);
                final currentLang = languageOptions.firstWhere(
                  (o) => o.code == currentLocale.languageCode,
                  orElse: () => languageOptions[0],
                );
                return ListTile(
                  leading: const Icon(Icons.language, color: AppColors.secondary),
                  title: Text(l.selectLanguage),
                  subtitle: Text(currentLang.label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  trailing: const Icon(Icons.chevron_right, color: AppColors.disabled),
                  onTap: () => _showLanguagePicker(context, ref),
                );
              },
            ),
            const Divider(height: 1, color: AppColors.border),
            StatefulBuilder(
              builder: (context, setState) => _SettingTile(
                icon: Icons.notifications_outlined,
                title: l.dailyReminder,
                subtitle: l.reminderDesc,
                value: StorageService.instanceOrNull?.getNotificationsEnabled() ?? false,
                onChanged: (_) async {
                  final current = StorageService.instanceOrNull?.getNotificationsEnabled() ?? false;
                  StorageService.instanceOrNull?.saveNotificationsEnabled(!current);
                  if (!current) {
                    await NotificationService.instance.scheduleDailyReminder();
                  } else {
                    await NotificationService.instance.cancelAll();
                  }
                  setState(() {});
                },
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined, color: AppColors.textSecondary),
              title: Text(l.privacyPolicy, style: const TextStyle(fontSize: 15)),
              trailing: const Icon(Icons.chevron_right, color: AppColors.disabled),
              onTap: () => context.push('/legal?policy=true'),
            ),
            ListTile(
              leading: const Icon(Icons.description_outlined, color: AppColors.textSecondary),
              title: Text(l.termsOfService, style: const TextStyle(fontSize: 15)),
              trailing: const Icon(Icons.chevron_right, color: AppColors.disabled),
              onTap: () => context.push('/legal?showTerms=true'),
            ),
            // ── Debug: Test Account Switcher ──
            if (kDebugMode) ...[
              const Divider(height: 1, color: AppColors.border),
              const SizedBox(height: 8),
              Consumer(builder: (context, ref, _) {
                final acct = ref.watch(debugAccountsProvider);
                final profiles = acct.profiles;
                final activeId = acct.activeProfileId;
                return ExpansionTile(
                  leading: const Icon(Icons.bug_report, color: AppColors.error),
                  title: Text('Test Accounts (${profiles.length})',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  subtitle: Text(activeId != null ? 'Active: ${activeId.substring(0, 20)}…' : 'No active',
                    style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  initiallyExpanded: false,
                  children: [
                    if (profiles.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('No test accounts yet', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                      ),
                    ...profiles.map((p) {
                      final isActive = p.id == activeId;
                      return ListTile(
                        dense: true,
                        leading: Icon(
                          isActive ? Icons.radio_button_checked : Icons.radio_button_off,
                          color: isActive ? const Color(0xFF6C63FF) : AppColors.textSecondary,
                          size: 20,
                        ),
                        title: Text(p.id.length > 24 ? '${p.id.substring(0, 24)}…' : p.id,
                          style: TextStyle(fontSize: 13, fontWeight: isActive ? FontWeight.w600 : FontWeight.normal)),
                        subtitle: Text(p.createdAt.toString().substring(0, 10),
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!isActive)
                                IconButton(
                                icon: const Icon(Icons.swap_horiz, size: 18),
                                onPressed: () async {
                                  await ref.read(debugAccountsProvider.notifier).switchToProfile(p.id);
                                },
                              ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                              onPressed: () => ref.read(debugAccountsProvider.notifier).removeProfile(p.id),
                            ),
                          ],
                        ),
                      );
                    }),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      child: SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Create Test Account'),
                          onPressed: () async {
                            final p = await ref.read(debugAccountsProvider.notifier).createTestAccount();
                            if (p != null && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Created: ${p.id.substring(0, 16)}…'), duration: const Duration(seconds: 1)),
                              );
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ],
            const SizedBox(height: 24), // push version to bottom with some space
            Text(
              '${l.appName} v1.0.0',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppLayout.paddingLg),
          ],
        ),
      ),
    );
  }
}

void _showLanguagePicker(BuildContext context, WidgetRef ref) {
  final currentLocale = ref.read(localeProvider);
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final l = AppLocalizations.of(ctx)!;
      return ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.background.withAlpha(230),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40, height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    l.selectLanguage,
                    style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...languageOptions.map((opt) {
                    final isSelected = currentLocale.languageCode == opt.code;
                    return ListTile(
                      title: Text(opt.label, style: const TextStyle(fontSize: 16)),
                      trailing: isSelected
                          ? const Icon(Icons.check, color: Color(0xFF6C63FF))
                          : null,
                      onTap: () {
                        ref.read(localeProvider.notifier).setLocale(opt.code);
                        Navigator.pop(ctx);
                      },
                    );
                  }),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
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
