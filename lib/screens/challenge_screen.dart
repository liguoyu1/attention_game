import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants.dart';
import '../providers/challenge_provider.dart';
import '../models/challenge.dart';
import '../i18n/app_localizations.dart';

class ChallengeScreen extends ConsumerWidget {
  const ChallengeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(challengeProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.friendChallenge),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.text,
      ),
      body: state.loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Enter code section
                _EnterCodeCard(),
                const SizedBox(height: 20),

                // My challenges
                Text(AppLocalizations.of(context)!.myChallenges, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.text)),
                const SizedBox(height: 8),

                if (state.challenges.isEmpty)
                  Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text(AppLocalizations.of(context)!.noChallenges, style: TextStyle(color: AppColors.textSecondary))),
                  )
                else
                  ...state.challenges.map((c) => _ChallengeCard(challenge: c)),
              ],
            ),
    );
  }
}

class _EnterCodeCard extends StatefulWidget {
  @override
  State<_EnterCodeCard> createState() => _EnterCodeCardState();
}

class _EnterCodeCardState extends State<_EnterCodeCard> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withAlpha(20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppLocalizations.of(context)!.enterShareCode, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  decoration: InputDecoration(
                    hintText: AppLocalizations.of(context)!.codeExample,
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    isDense: true,
                  ),
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () {
                  final code = _controller.text.trim();
                  if (code.isNotEmpty) {
                    context.push('/challenge/$code');
                  }
                },
                child: Text(AppLocalizations.of(context)!.view),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  final Challenge challenge;
  const _ChallengeCard({required this.challenge});

  @override
  Widget build(BuildContext context) {
    final isPending = challenge.status == 'pending';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.withAlpha(20)),
      ),
      child: InkWell(
        onTap: () => context.push('/challenge/${challenge.code}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: isPending ? AppColors.warning.withAlpha(20) : AppColors.success.withAlpha(20),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isPending ? AppLocalizations.of(context)!.pendingAccept : AppLocalizations.of(context)!.ended,
                    style: TextStyle(fontSize: 11, color: isPending ? AppColors.warning : AppColors.success),
                  ),
                ),
                const SizedBox(width: 8),
                Text('${challenge.mode} Lv.${challenge.level}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.person_outline, size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 4),
                Text(challenge.challengeeId == null ? AppLocalizations.of(context)!.waitingOpponent : AppLocalizations.of(context)!.hasOpponent, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                const Spacer(),
                Text('${challenge.challengerScore}${AppLocalizations.of(context)!.scoreUnit}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF6C63FF))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
