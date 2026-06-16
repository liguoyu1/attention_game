import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants.dart';
import '../providers/iap_provider.dart';
import '../widgets/gradient_button.dart';
import '../i18n/app_localizations.dart';

class StoreScreen extends ConsumerWidget {
  const StoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final iapState = ref.watch(iapProvider);
    final isPurchased = iapState.purchased;
    final isLoading = iapState.loading || iapState.restoring;

    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.store),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(AppLayout.paddingLg),
        child: Column(
          children: [
            const Spacer(flex: 2),
            // Icon
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.secondary.withAlpha(25),
                borderRadius: BorderRadius.circular(AppLayout.radiusXl),
              ),
              child: const Icon(
                Icons.lock_open_rounded,
                color: AppColors.secondary,
                size: 40,
              ),
            ),
            const SizedBox(height: AppLayout.paddingLg),

            Text(
              AppLocalizations.of(context)!.unlockAllModes,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppLayout.paddingSm),
            Text(
              AppLocalizations.of(context)!.fullExperience,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppLayout.paddingXl),

            // Feature list
            _FeatureRow(
              icon: Icons.palette,
              text: AppLocalizations.of(context)!.storeUnlockColorClash,
            ),
            const SizedBox(height: AppLayout.paddingSm),
            _FeatureRow(
              icon: Icons.bar_chart_rounded,
              text: AppLocalizations.of(context)!.detailedStats,
            ),
            const SizedBox(height: AppLayout.paddingSm),
            _FeatureRow(
              icon: Icons.update_rounded,
              text: AppLocalizations.of(context)!.freeFutureUpdates,
            ),

            const SizedBox(height: AppLayout.paddingXl),

            if (iapState.error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(iapState.error!, style: const TextStyle(color: AppColors.error, fontSize: 13)),
              ),
            if (isPurchased)
              Container(
                padding: const EdgeInsets.all(AppLayout.paddingMd),
                decoration: BoxDecoration(
                  color: AppColors.success.withAlpha(25),
                  borderRadius: BorderRadius.circular(AppLayout.radiusLg),
                  border: Border.all(color: AppColors.success.withAlpha(50)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.check_circle,
                        color: AppColors.success, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      AppLocalizations.of(context)!.alreadyUnlocked,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.success,
                          ),
                    ),
                  ],
                ),
              )
            else ...[
              GradientButton(
                label: isLoading ? AppLocalizations.of(context)!.loading : AppLocalizations.of(context)!.fullUnlock,
                icon: isLoading ? Icons.hourglass_empty : Icons.lock_open_rounded,
                gradient: const LinearGradient(
                  colors: [AppColors.secondary, AppColors.primary],
                ),
                onPressed: isLoading ? null : () => ref.read(iapProvider.notifier).purchase(),
              ),
              const SizedBox(height: AppLayout.paddingMd),
              TextButton(
                onPressed: () => ref.read(iapProvider.notifier).restore(),
                child: Text(
                  AppLocalizations.of(context)!.restorePurchases,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: AppColors.primary),
                ),
              ),
            ],

            const Spacer(flex: 3),
          ],
        ),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _FeatureRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.secondary, size: 20),
        const SizedBox(width: AppLayout.paddingSm),
        Text(text, style: Theme.of(context).textTheme.bodyLarge),
      ],
    );
  }
}
