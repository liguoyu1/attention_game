# App Store Review Reply — v1.0.0+12

## Guideline 5.1.1(v) — Account Deletion ✅

Fixed in build 1.0.0+12. Navigate to: Settings → Delete Account → confirm dialog. The app sends DELETE /v1/auth/account to the server, which permanently deletes the player record and all associated data (scores, daily completions, challenges, tournament entries, subscriptions). Local auth data is also cleared. We can provide a screen recording upon request.

## Guideline 5.1.1(v) — Forced Registration

The app supports full anonymous play without registration:
- On first launch, the app opens directly to the home screen — all 5 training modes are immediately accessible. No login required.
- A local anonymous identifier is generated automatically. No email, password, or personal information is needed.
- Login is optional and only appears in Settings for users who want to sync progress across devices or access leaderboards. The login screen includes a "Skip login, use anonymously" button.
- All game progress is stored locally by default. Every feature (training modes, daily challenge, brain age, cognitive profile, streaks, achievements) works without an account.

## Guideline 2.3.6 — Age Rating (In-App Controls)

We will update the age rating in App Store Connect to remove the "In-App Controls" setting. The app does not include parental controls or age assurance mechanisms. This is a metadata update only.

## Guideline 2.3 — Misleading Metadata (Subscription Description)

We will update the IAP description in App Store Connect to remove the subscription/Pro claims, as these features are currently all available for free. The app description on the main listing has already been revised to accurately describe the free features (free to play, no account needed, ad-supported level unlocks).

## Guideline 2.1(b) — Business Model

Q1: The subscription is intended for users who want to unlock additional levels and remove ads. In the current build all features are free — the IAP flow is still under development.

Q2: Subscriptions will be available via iOS In-App Purchase (StoreKit) within the app. The IAP flow is not yet implemented in the current build.

Q3: This is the initial release — there are no previously purchased subscriptions.

Q4: None. The app does not unlock any content outside of IAP.

## Summary

Build 1.0.0+12 adds server-side account deletion (DELETE /v1/auth/account). We will update the age rating and IAP metadata in App Store Connect. All remaining features work correctly for anonymous users.
