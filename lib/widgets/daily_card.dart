import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/storage_service.dart';
import '../i18n/app_localizations.dart';
import '../providers/daily_provider.dart';

class DailyCard extends ConsumerWidget {
  const DailyCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final challenge = ref.watch(dailyProvider);
    final storage = StorageService.instance;

    return GestureDetector(
      onTap: challenge.completed
          ? null
          : () {
              if (storage.hasSeenDailyTutorial()) {
                _startDailyChallenge(context, challenge);
              } else {
                storage.markDailyTutorialSeen();
                context.push('/tutorial/daily');
              }
            },
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: challenge.completed
                ? [const Color(0xFF10B981).withAlpha(18), const Color(0xFF059669).withAlpha(10)]
                : [const Color(0xFF1E293B), const Color(0xFF334155)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: (challenge.completed
                      ? const Color(0xFF10B981)
                      : const Color(0xFF1E293B))
                  .withAlpha(40),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Left: calendar icon
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: challenge.completed
                    ? const Color(0xFF10B981).withAlpha(35)
                    : Colors.white.withAlpha(20),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                challenge.completed
                    ? Icons.emoji_events_rounded
                    : Icons.auto_awesome_rounded,
                color: challenge.completed
                    ? const Color(0xFF10B981)
                    : const Color(0xFFF59E0B),
                size: 26,
              ),
            ),
            const SizedBox(width: 14),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        l.dailyChallenge,
                        style: TextStyle(
                          color: Colors.white.withAlpha(230),
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: challenge.completed
                              ? const Color(0xFF10B981).withAlpha(40)
                              : const Color(0xFFF59E0B).withAlpha(40),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          challenge.completed ? l.completed : l.dailyNew,
                          style: TextStyle(
                            color: challenge.completed
                                ? const Color(0xFF10B981)
                                : const Color(0xFFF59E0B),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (challenge.completed) ...[
                    // Completed state: show score + stars
                    Row(
                      children: [
                        _ScoreChip(
                          icon: Icons.bolt_rounded,
                          value: '${challenge.score}',
                          color: const Color(0xFFF59E0B),
                        ),
                        const SizedBox(width: 10),
                        _ScoreChip(
                          icon: Icons.star_rounded,
                          value: '${challenge.stars ?? 0}/3',
                          color: const Color(0xFFF59E0B),
                        ),
                      ],
                    ),
                  ] else ...[
                    // Pending state: show mode + level
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: challenge.mode.color.withAlpha(60),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                challenge.mode.icon,
                                color: Colors.white,
                                size: 12,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                challenge.mode.displayName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Lv.${challenge.level}',
                          style: TextStyle(
                            color: Colors.white.withAlpha(160),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            // Right arrow / check
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: challenge.completed
                    ? const Color(0xFF10B981).withAlpha(35)
                    : Colors.white.withAlpha(15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                challenge.completed
                    ? Icons.check_rounded
                    : Icons.arrow_forward_rounded,
                color: challenge.completed
                    ? const Color(0xFF10B981)
                    : Colors.white.withAlpha(180),
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _startDailyChallenge(BuildContext context, DailyChallenge challenge) {
    context.goNamed(
      'game',
      pathParameters: {
        'mode': challenge.mode.name,
        'level': '${challenge.level}',
      },
      extra: {'isDaily': true},
    );
  }
}

class _ScoreChip extends StatelessWidget {
  final IconData icon;
  final String value;
  final Color color;

  const _ScoreChip({
    required this.icon,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(20),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(width: 3),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
