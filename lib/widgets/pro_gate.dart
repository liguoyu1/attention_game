import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../i18n/app_localizations.dart';
import '../providers/subscription_provider.dart';

class ProGate extends ConsumerWidget {
  final Widget child;
  final String feature;
  final double height;

  const ProGate({
    super.key,
    required this.child,
    this.feature = '',
    this.height = 120,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final state = ref.watch(subscriptionProvider);
    if (state.isPro) return child;

    final featureName = feature.isEmpty ? l.proFeature : feature;

    return Stack(
      children: [
        child,
        Container(
          height: height,
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(235),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_outline,
                    size: 24, color: Color(0xFF94A3B8)),
                const SizedBox(height: 4),
                Text(l.proOnly(featureName),
                    style:
                        const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                const SizedBox(height: 8),
                SizedBox(
                  height: 32,
                  child: FilledButton(
                    onPressed: () => context.push('/pro'),
                    style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 16)),
                    child: Text(l.upgrade, style: const TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class ProBadge extends StatelessWidget {
  const ProBadge({super.key});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFF8B5CF6).withAlpha(20),
        borderRadius: BorderRadius.circular(4),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome, size: 10, color: Color(0xFF8B5CF6)),
          SizedBox(width: 2),
          Text('Pro',
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF8B5CF6))),
        ],
      ),
    );
  }
}
