import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/milestone.dart';
import '../providers/milestone_provider.dart';

/// Global overlay that consumes the milestone provider's pending queue.
/// Mounted once at the app shell via `MaterialApp.router.builder` so it
/// survives navigation and doesn't get torn down by route rebuilds.
///
/// Each event shows for ~1.5s, then auto-dismisses. If the player
/// closes the app mid-celebration, the milestone stays in
/// `acknowledged` (so it's not replayed on next launch).
class MilestoneOverlay extends ConsumerStatefulWidget {
  const MilestoneOverlay({super.key});

  @override
  ConsumerState<MilestoneOverlay> createState() => _MilestoneOverlayState();
}

class _MilestoneOverlayState extends ConsumerState<MilestoneOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _fade;
  MilestoneEvent? _current;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3500),
    );
    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.6, end: 1.1), weight: 15),
      TweenSequenceItem(tween: Tween(begin: 1.1, end: 1.0), weight: 10),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.0), weight: 65),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.9), weight: 10),
    ]).animate(_controller);
    _fade = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 10),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.0), weight: 80),
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 10),
    ]).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _play(MilestoneEvent event) async {
    setState(() => _current = event);
    _controller.forward(from: 0);
    await _controller.forward().orCancel;
    await ref.read(milestoneProvider.notifier).acknowledge(event);
    if (mounted) setState(() => _current = null);
  }

  @override
  Widget build(BuildContext context) {
    // Listen to the pending queue and trigger playback whenever a
    // new event arrives. We don't use AnimatedBuilder here because
    // the animation is bound to a controller, not the queue.
    ref.listen<MilestoneState>(milestoneProvider, (prev, next) {
      if (_current != null) return; // still playing
      if (next.pending.isEmpty) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_current != null) return;
        _play(next.pending.first);
      });
    });

    final current = _current;
    if (current == null) return const SizedBox.shrink();

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Opacity(
            opacity: _fade.value,
            child: Center(
              child: Transform.scale(
                scale: _scale.value,
                child: child,
              ),
            ),
          );
        },
        child: _MilestoneCard(event: current),
      ),
    );
  }
}

class _MilestoneCard extends StatelessWidget {
  final MilestoneEvent event;
  const _MilestoneCard({required this.event});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 32),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      constraints: const BoxConstraints(maxWidth: 360),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6366F1).withAlpha(80),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(event.emoji, style: const TextStyle(fontSize: 48)),
          const SizedBox(height: 8),
          Text(
            event.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (event.subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              event.subtitle!,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withAlpha(220),
                fontSize: 13,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
