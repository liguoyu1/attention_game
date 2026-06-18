import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/subscription_provider.dart';
import '../i18n/app_localizations.dart';

class ProScreen extends ConsumerWidget {
  const ProScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(subscriptionProvider);
    final l10n = AppLocalizations.of(context)!;
    final trialActive =
        !state.backendIsPro && state.trialDaysRemaining > 0 && !state.debugTestAccountActive;
    final trialExpired =
        !state.backendIsPro && state.trialDaysRemaining == 0 &&
        state.trialStartedAt != null && !state.debugTestAccountActive;
    final trialNeverStarted = state.trialStartedAt == null && !state.backendIsPro;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text('${l10n.upgrade} ${l10n.member}'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: const Color(0xFF1E293B),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFF8B5CF6), Color(0xFF6C63FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(children: [
              const Text('🏆', style: TextStyle(fontSize: 48)),
              const SizedBox(height: 12),
              Text('${l10n.appName} ${l10n.member}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('${state.priceLabel} · ${l10n.cancelAnytime}',
                  style:
                      TextStyle(color: Colors.white.withAlpha(200), fontSize: 14)),
            ]),
          ),
          if (trialActive) ...[
            const SizedBox(height: 16),
            _TrialActiveBanner(daysRemaining: state.trialDaysRemaining),
          ] else if (trialExpired) ...[
            const SizedBox(height: 16),
            const _TrialExpiredBanner(),
          ],
          const SizedBox(height: 24),
          _BenefitRow(Icons.downloading, l10n.benefitTrainingPlan, l10n.benefitDescTrainingPlan),
          _BenefitRow(Icons.emoji_events, l10n.benefitUnlimitedTournament, l10n.benefitDescUnlimitedTournament),
          _BenefitRow(Icons.people_outline, l10n.benefitUnlimitedChallenge, l10n.benefitDescUnlimitedChallenge),
          _BenefitRow(Icons.trending_up, l10n.benefitFullHistory, l10n.benefitDescFullHistory),
          _BenefitRow(Icons.block_outlined, l10n.benefitAdFree, l10n.benefitDescAdFree),
          _BenefitRow(Icons.auto_awesome, l10n.benefitBadge, l10n.benefitDescBadge),
          const SizedBox(height: 24),
          if (state.isPro)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withAlpha(15),
                  borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                const Icon(Icons.check_circle, color: Color(0xFF10B981)),
                const SizedBox(width: 8),
                Text(l10n.alreadyPro(l10n.member),
                    style: const TextStyle(
                        color: Color(0xFF10B981),
                        fontWeight: FontWeight.w600))
              ]),
            )
          else ...[
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: state.loading
                    ? null
                    : () {
                        if (trialNeverStarted) {
                          ref.read(subscriptionProvider.notifier).startTrial();
                        } else {
                          context.push('/store');
                        }
                      },
                style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF6C63FF),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14))),
                child: state.loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        trialNeverStarted ? l10n.freeTrial : l10n.upgrade,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
              ),
            ),
            if (trialNeverStarted) ...[
              const SizedBox(height: 8),
              Text(l10n.freeTrialDesc,
                  style: const TextStyle(
                      fontSize: 12, color: Color(0xFF94A3B8)),
                  textAlign: TextAlign.center),
            ] else ...[
              const SizedBox(height: 12),
              Text(l10n.autoRenew(state.priceLabel),
                  style: const TextStyle(
                      fontSize: 12, color: Color(0xFF94A3B8)),
                  textAlign: TextAlign.center),
            ],
          ],
        ],
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  const _BenefitRow(this.icon, this.title, this.subtitle);
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
                color: const Color(0xFF8B5CF6).withAlpha(15),
                borderRadius: BorderRadius.circular(8)),
            child: Icon(icon, size: 18, color: const Color(0xFF8B5CF6))),
        const SizedBox(width: 12),
        Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Color(0xFF1E293B))),
              Text(subtitle,
                  style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF64748B))),
            ])),
      ]),
    );
  }
}

class _TrialActiveBanner extends StatelessWidget {
  final int daysRemaining;
  const _TrialActiveBanner({required this.daysRemaining});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF59E0B).withAlpha(15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF59E0B).withAlpha(60)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withAlpha(30),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.bolt_rounded,
              color: Color(0xFFF59E0B),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.trialActiveBanner(daysRemaining),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: Color(0xFF92400E),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.trialActiveSubtext,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFB45309),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TrialExpiredBanner extends StatelessWidget {
  const _TrialExpiredBanner();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEF4444).withAlpha(15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEF4444).withAlpha(60)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFEF4444).withAlpha(30),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.history_toggle_off_rounded,
              color: Color(0xFFEF4444),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.trialExpiredBanner,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    color: Color(0xFF991B1B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.trialExpiredSubtext,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFB91C1C),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
