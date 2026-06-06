import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../i18n/app_localizations.dart';

class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key});
  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  final _pageCtrl = PageController();
  int _currentPage = 0;

  List<_TutorialPage> _pages(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return [
      _TutorialPage(emoji: '🧠', title: l.appName, desc: l.tutorialDesc1),
      _TutorialPage(emoji: '🎯', title: l.trainingModes, desc: l.tutorialDesc2),
      _TutorialPage(emoji: '📈', title: l.abilityTracking, desc: l.tutorialDesc3),
      _TutorialPage(emoji: '🏆', title: l.startTraining, desc: l.tutorialDesc4),
    ];
  }

  @override
  void dispose() { _pageCtrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final pages = _pages(context);
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(child: Column(children: [
        Expanded(
          child: PageView.builder(
            controller: _pageCtrl,
            onPageChanged: (i) => setState(() => _currentPage = i),
            itemCount: pages.length,
            itemBuilder: (_, i) => pages[i],
          ),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(pages.length, (i) => Container(
          width: 8, height: 8, margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(shape: BoxShape.circle, color: i == _currentPage ? const Color(0xFF8B5CF6) : const Color(0xFF334155)),
        ))),
        const SizedBox(height: 24),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: SizedBox(width: double.infinity, height: 48,
          child: FilledButton(
            onPressed: () {
              if (_currentPage < pages.length - 1) {
                _pageCtrl.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
              } else {
                context.pop();
              }
            },
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF8B5CF6), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: Text(_currentPage < pages.length - 1 ? l.nextStep : l.startTraining, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          ),
        )),
        const SizedBox(height: 32),
      ])),
    );
  }
}

class _TutorialPage extends StatelessWidget {
  final String emoji; final String title; final String desc;
  const _TutorialPage({required this.emoji, required this.title, required this.desc});
  @override
  Widget build(BuildContext context) {
    return Padding(padding: const EdgeInsets.all(32), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Spacer(),
      Text(emoji, style: const TextStyle(fontSize: 60)),
      const SizedBox(height: 24),
      Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white)),
      const SizedBox(height: 12),
      Text(desc, style: const TextStyle(fontSize: 15, color: Color(0xFF94A3B8), height: 1.6), textAlign: TextAlign.center),
      const Spacer(),
    ]));
  }
}
