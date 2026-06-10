# Attention Forge

Brain training grounded in cognitive science. 5 core games × 20 difficulty levels. 10 minutes a day to sharpen your mind.

---

## App Store Connect — English (UK) Localisation

### Description

Attention Forge is a science-based brain training app designed to improve your core cognitive abilities through short, engaging daily sessions. Built around five classic cognitive science paradigms, each game targets a specific mental faculty:

- **Quick Tap** — Reaction speed & processing. Tap targets as they appear before they disappear.
- **Color Clash** — Inhibition control (Stroop paradigm). Select the ink colour, ignore the word.
- **Dual N-Back** — Working memory. Remember positions and letters from N steps back.
- **Visual Search** — Visual attention. Find the odd one out in a field of similar items.
- **Focus Track** — Sustained attention & vigilance. Detect subtle changes in moving dots.

**Key Features**

- **Cognitive Profile** — After each session, your performance updates a 5-dimension radar chart (attention, memory, reaction, inhibition, focus). Track your improvement over time with trend charts and weekly history.
- **Brain Age** — A single, easy-to-understand metric that estimates your cognitive age based on composite performance. Watch it trend younger as you train.
- **Daily Challenge** — A fresh challenge every day with a random mode and level. Complete it to earn bonus rewards and maintain your training streak.
- **Weekly Tournament** — Compete on a global leaderboard each week. See how your scores stack up against other players.
- **Friend Challenges** — Generate a share code and challenge a friend head-to-head on the same game.
- **AI Training Plan** — The app analyses your weakest dimensions and recommends a personalised 5-day training plan to balance your cognitive profile.
- **Achievements & Streaks** — Unlock milestones as you progress, from your first game to 100 games played. Keep your daily streak alive to build lasting habits.
- **Ability Assessment** — A 5-minute multi-mode test that pinpoints your ability level in each cognitive dimension using an adaptive bisection method.

**Science Behind the Games**

- Posner Spatial Cueing Paradigm (Visual Search) — trains selective and orienting attention.
- Stroop Effect (Color Clash) — trains cognitive inhibition by creating word-colour conflict.
- Dual N-Back (Dual N-Back) — the most studied working memory training paradigm; research links it to fluid intelligence improvements.
- Hick's Law / Choice Reaction Time (Quick Tap) — trains rapid decision-making under time pressure.
- Continuous Performance Task (Focus Track) — trains sustained attention and vigilance.

Regular cognitive training has been shown to produce significant improvements in cognitive function (Ball et al., 2002). We recommend 10–15 minutes of daily training for best results.

**Subscription**

Attention Forge is free to download and play with limited levels. Upgrade to Pro for unlimited access to all 20 levels across every mode, the full 5-day AI training plan, unlimited tournament entries, unlimited friend challenges, full history and trend charts, and an ad-free experience.

---

### Keywords

brain training,cognition,memory,reaction speed,focus,attention,N-Back,Stroop,mental workout

---

## Development

A Flutter application built with:

- **Flutter** 3.x + Dart
- **Flame** game engine for real-time game rendering
- **Riverpod** for state management
- **Go Router** for declarative navigation
- **Hive** for local on-device storage
- **Google Mobile Ads** for ad integration
- **In-App Purchase** for subscriptions

### Getting Started

```bash
flutter pub get
flutter run
```

### ARB-Based i18n

All user-facing strings are managed through ARB files under `lib/i18n/`. Supported locales: English, 中文简体, 日本語, 한국어. To add a new string, add it to all four ARB files and regenerate the localisation delegates.
