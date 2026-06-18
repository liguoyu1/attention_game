import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_purchase/in_app_purchase.dart' as iap;
import '../core/constants.dart';
import '../providers/iap_provider.dart';
import '../i18n/app_localizations.dart';

class StoreScreen extends ConsumerWidget {
  const StoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final iapState = ref.watch(iapProvider);
    final isPurchased = iapState.purchased;
    final isLoading = iapState.loading || iapState.restoring;
    final products = iapState.products;

    // Sort: lifetime, yearly, monthly
    final sorted = List<iap.ProductDetails>.from(products)
      ..sort((a, b) {
        final aIsSub = a.id.contains('monthly') || a.id.contains('yearly');
        final bIsSub = b.id.contains('monthly') || b.id.contains('yearly');
        if (aIsSub && !bIsSub) return 1;
        if (!aIsSub && bIsSub) return -1;
        if (a.id.contains('yearly')) return -1;
        if (b.id.contains('yearly')) return 1;
        return 0;
      });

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
            const SizedBox(height: AppLayout.paddingMd),
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                color: AppColors.secondary.withAlpha(25),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.auto_awesome, color: AppColors.secondary, size: 36),
            ),
            const SizedBox(height: AppLayout.paddingMd),
            Text(AppLocalizations.of(context)!.unlockAllModes,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(AppLocalizations.of(context)!.fullExperience,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: const Color(0xFF94A3B8)),
            ),
            const SizedBox(height: AppLayout.paddingXl),
            if (iapState.error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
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
                    const Icon(Icons.check_circle, color: AppColors.success, size: 20),
                    const SizedBox(width: 8),
                    Text(AppLocalizations.of(context)!.alreadyUnlocked,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.success)),
                  ],
                ),
              )
            else
              Expanded(
                child: ListView(
                  children: [
                    ...sorted.map((p) => _PlanCard(
                      product: p,
                      isRecommended: p.id.contains('yearly'),
                      isLoading: isLoading,
                      onTap: () => ref.read(iapProvider.notifier).purchase(productId: p.id),
                    )),
                    const SizedBox(height: AppLayout.paddingSm),
                    Center(
                      child: TextButton(
                        onPressed: isLoading ? null : () => ref.read(iapProvider.notifier).restore(),
                        child: Text(AppLocalizations.of(context)!.restorePurchases,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.primary)),
                      ),
                    ),
                  ],
                ),
              ),
            if (products.isEmpty && !isPurchased)
              const Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator()),
            const SizedBox(height: AppLayout.paddingMd),
          ],
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final iap.ProductDetails product;
  final bool isRecommended;
  final bool isLoading;
  final VoidCallback onTap;

  const _PlanCard({
    required this.product,
    required this.isRecommended,
    required this.isLoading,
    required this.onTap,
  });

  static const _meta = <String, _PlanMeta>{
    'pro_lifetime': _PlanMeta('🎯'),
    'pro_yearly': _PlanMeta('💎'),
    'pro_monthly': _PlanMeta('⚡'),
  };

  @override
  Widget build(BuildContext context) {
    final meta = _findMeta();
    final isSubscription = product.id.contains('monthly') || product.id.contains('yearly');

    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isRecommended ? AppColors.secondary : const Color(0xFFE2E8F0),
            width: isRecommended ? 2 : 1,
          ),
          boxShadow: [
            if (isRecommended)
              BoxShadow(
                color: AppColors.secondary.withAlpha(20),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: isRecommended
                    ? AppColors.secondary.withAlpha(20)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(meta?.emoji ?? '✨', style: const TextStyle(fontSize: 20)),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.title.isNotEmpty ? product.title : product.id,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  if (product.description.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(product.description,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(product.price,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF1E293B))),
                if (isSubscription && isRecommended)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withAlpha(20),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text('推荐', style: TextStyle(fontSize: 9, color: AppColors.secondary, fontWeight: FontWeight.w600)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  _PlanMeta? _findMeta() {
    for (final e in _meta.entries) {
      if (product.id.contains(e.key)) return e.value;
    }
    return null;
  }
}

class _PlanMeta {
  final String emoji;
  const _PlanMeta(this.emoji);
}