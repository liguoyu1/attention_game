import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/cognitive_profile.dart';
import '../providers/cognitive_provider.dart';
import '../providers/subscription_provider.dart';
import '../services/cognitive_age.dart';
import '../widgets/radar_chart.dart';
import '../widgets/pro_gate.dart';
import '../i18n/app_localizations.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(cognitiveProfileProvider);
    final l10n = AppLocalizations.of(context)!;
    // Single source of truth for "is this player allowed to see
    // detailed analytics?". True when the user has an active paid
    // subscription OR is inside the 3-day free trial.
    final subState = ref.watch(subscriptionProvider);
    final isPro = subState.isPro;
    final scores = {
      'attention': profile.attention,
      'memory': profile.memory,
      'reaction': profile.reaction,
      'inhibition': profile.inhibition,
      'focus': profile.focus,
    };

    // Build dimension list with trend indicators
    final dims = [
      _DimData(AppLocalizations.of(context)!.attention, profile.attention, 'quickTap, visualSearch', Icons.visibility_outlined),
      _DimData(AppLocalizations.of(context)!.memory, profile.memory, 'dualNBack', Icons.memory_outlined),
      _DimData(AppLocalizations.of(context)!.reaction, profile.reaction, 'quickTap, colorClash', Icons.flash_on_outlined),
      _DimData(AppLocalizations.of(context)!.inhibition, profile.inhibition, 'colorClash', Icons.block_outlined),
      _DimData(AppLocalizations.of(context)!.focus, profile.focus, 'focusTrack, visualSearch', Icons.my_location_outlined),
    ];

    // Recent weekly trend (last 4 snapshots)
    final history = profile.weeklyHistory;
    final trend = history.length >= 2
        ? history.sublist(history.length - 4)
        : <dynamic>[];

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.brainScore),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: const Color(0xFF1E293B),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            const SizedBox(height: 10),

            // Radar chart — gated as a block (no per-dimension
            // gymnastics). The 3-day free trial already exposes this
            // for new users.
            if (isPro)
              Center(child: RadarChart(scores: scores, size: 240))
            else
              ProGate(
                feature: AppLocalizations.of(context)!.radarChart,
                height: 260,
                child: Center(child: RadarChart(scores: scores, size: 240)),
              ),
            const SizedBox(height: 8),
            Text(
              '${profile.overall.round()} / 100',
              style: const TextStyle(
                fontSize: 14,
                color: Color(0xFF94A3B8),
              ),
            ),
            Text(
                '${AppLocalizations.of(context)!.recentUpdate} ${_formatDate(profile.lastUpdated)}',
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFFCBD5E1),
                ),
              ),
            const SizedBox(height: 16),

            // ─── 大脑年龄卡片 ───

            // ─── 大脑年龄卡片 ───
            if (isPro)
              _buildBrainAgeCard(context, profile, l10n)
            else
              ProGate(
                feature: l10n.brainAge,
                height: 100,
                child: _buildBrainAgeCard(context, profile, l10n),
              ),
            const SizedBox(height: 24),

            // Dimension breakdown — all 5 dimensions for everyone
            // (free and Pro). The 3-day free trial is the conversion
            // moment; once it expires we gate the whole screen
            // behind a single ProGate so the player either upgrades
            // or stops seeing detailed data.
            if (subState.isPro)
              ...dims.map((d) => _DimensionCard(dim: d))
            else
              // Trial expired: show a single ProGate covering the
              // full breakdown. The gate also shows a "X days left"
              // banner when the trial is still active — handled in
              // `ProGate` via the new `isPro` flag.
              ProGate(
                feature: l10n.moreDimensions(dims.length),
                height: 80.0 * dims.length + 24,
                child: Column(
                  children: dims
                      .map((d) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _DimensionCard(dim: d),
                          ))
                      .toList(),
                ),
              ),

            const SizedBox(height: 24),

            // Weekly trend
            if (trend.isNotEmpty) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  AppLocalizations.of(context)!.recentTrend,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ProGate(
                feature: l10n.trendChart,
                height: 220,
                child: _TrendChart(history: trend),
              ),
            ],

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  /// Brain-age purple card. Extracted so the ProGate on the profile
  /// screen can wrap the same widget when the trial is over.
  Widget _buildBrainAgeCard(
    BuildContext context,
    CognitiveProfile profile,
    AppLocalizations l10n,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6C63FF), Color(0xFF8B5CF6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(children: [
        const Text('🧠', style: TextStyle(fontSize: 32)),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.brainAge,
                  style: TextStyle(
                      color: Colors.white.withAlpha(200), fontSize: 12)),
              const SizedBox(height: 2),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${CognitiveAgeService.computeAge(profile)}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          height: 1)),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4, left: 4),
                    child: Text(l10n.brainAgeUnit,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w500)),
                  ),
                ],
              ),
              Text(_ageLabel(CognitiveAgeService.computeAge(profile), l10n),
                  style: TextStyle(
                      color: Colors.white.withAlpha(180), fontSize: 12)),
            ],
          ),
        ),
      ]),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.month}/${dt.day}';
  }

  String _ageLabel(int age, dynamic l10n) {
    return CognitiveAgeService.getAgeLabel(age, l10n);
  }
}

class _DimData {
  final String name;
  final int score;
  final String sources;
  final IconData icon;

  _DimData(this.name, this.score, this.sources, this.icon);
}

class _DimensionCard extends StatelessWidget {
  final _DimData dim;
  const _DimensionCard({required this.dim});

  @override
  Widget build(BuildContext context) {
    final pct = dim.score / 100.0;
    final color = pct >= 0.7
        ? const Color(0xFF10B981)
        : pct >= 0.4
            ? const Color(0xFFF59E0B)
            : const Color(0xFFEF4444);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withAlpha(20)),
      ),
      child: Row(
        children: [
          Icon(dim.icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: Text(
              dim.name,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E293B),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: pct,
                backgroundColor: Colors.grey.withAlpha(15),
                valueColor: AlwaysStoppedAnimation(color),
                minHeight: 6,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 32,
            child: Text(
              '${dim.score}',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrendChart extends StatelessWidget {
  final List<dynamic> history;
  const _TrendChart({required this.history});

  @override
  Widget build(BuildContext context) {
    // Simple bar chart showing overall score trend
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
          ...history.asMap().entries.map((entry) {
            final snap = entry.value;
            final weekLabel = '${snap.date.month}/${snap.date.day}';
            final overall = snap.overall.round();
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 40,
                    child: Text(
                      weekLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        value: overall / 100.0,
                        backgroundColor: Colors.grey.withAlpha(15),
                        valueColor: const AlwaysStoppedAnimation(Color(0xFF6C63FF)),
                        minHeight: 8,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$overall',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF6C63FF),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
