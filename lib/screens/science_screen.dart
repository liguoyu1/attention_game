import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../i18n/app_localizations.dart';
import '../core/constants.dart';

class ScienceScreen extends StatelessWidget {
  const ScienceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(l.scienceTitle),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.text,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(l.scienceDescription,
            style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.6)),
          const SizedBox(height: 24),
          _ScienceCard(emoji: '🎯', title: l.scienceAttention, author: 'Posner, 1980',
            desc: l.scienceAttentionDesc),
          _ScienceCard(emoji: '🧠', title: l.scienceMemory, author: 'Jaeggi et al., 2008',
            desc: l.scienceMemoryDesc),
          _ScienceCard(emoji: '🎨', title: l.scienceInhibition, author: 'Stroop, 1935',
            desc: l.scienceInhibitionDesc),
          _ScienceCard(emoji: '⚡', title: l.scienceReaction, author: 'Hick, 1952',
            desc: l.scienceReactionDesc),
          _ScienceCard(emoji: '🔍', title: l.scienceFocus, author: 'Sarter et al., 2001',
            desc: l.scienceFocusDesc),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.secondary.withAlpha(10), borderRadius: BorderRadius.circular(12)),
            child: Text(l.scienceFooter,
              style: const TextStyle(fontSize: 13, color: Color(0xFF475569), height: 1.6)),
          ),
        ],
      ),
    );
  }
}

class _ScienceCard extends StatelessWidget {
  final String emoji; final String title; final String author; final String desc;
  const _ScienceCard({required this.emoji, required this.title, required this.author, required this.desc});
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(emoji, style: const TextStyle(fontSize: 24)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.text)),
          const SizedBox(height: 2),
          Text(author, style: const TextStyle(fontSize: 11, color: AppColors.secondary, fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Text(desc, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.5)),
        ])),
      ]),
    );
  }
}
