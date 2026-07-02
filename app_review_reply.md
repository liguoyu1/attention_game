# App Store Review Reply — v1.0.0+12

## Reply to all issues:

---

### Guideline 5.1.1(v) — Account Deletion ✅ Fixed

We have added server-side account deletion support in build 1.0.0+12. Here's how it works:

1. Navigate to: **Settings** (gear icon in top-right of home screen) → **Delete Account** (below the account section)
2. A confirmation dialog appears explaining that all data will be permanently deleted
3. On confirmation, the app sends `DELETE /v1/auth/account` to the server, which:
   - Deletes the player account and all associated data (scores, daily completions, challenges, tournament entries, subscriptions)
   - Clears all local auth data
   - Returns the user to anonymous state

We can provide a screen recording demonstrating the complete flow from initiation to confirmation.

---

### Guideline 5.1.1(v) — Forced Registration

The app already supports full anonymous play without registration. Here is how it works:

- **On first launch**: The app opens directly to the home screen (no login required). All 5 training modes (Quick Tap, Color Clash, Dual N-Back, Visual Search, Focus Track) are immediately accessible.
- **Anonymous usage**: The app generates a local anonymous identifier so users can start playing immediately. No email, password, or any personal information is required.
- **Login is optional**: A "Login" option is available in Settings only for users who want to sync progress across devices or compete on leaderboards. The login screen includes a prominent "Skip login, use anonymously" button at the bottom.
- **No data collection**: All game progress is stored locally on the device by default.

We have verified that every basic feature (all training modes, daily challenge (offline fallback), brain age, cognitive profile, streak tracking, achievements) works without any form of account registration.

---

### Guideline 2.3.6 — Age Rating (In-App Controls)

We will update the age rating in App Store Connect to remove the "In-App Controls" setting, as the app does not include parental controls or age assurance mechanisms. This is a metadata update only — no code change required.

---

### Guideline 2.3 — Misleading Metadata (Subscription Description)

The In-App Purchase metadata in App Store Connect included subscription claims that do not match the current app implementation. All features listed in the subscription description are currently available for free.

We will update the IAP metadata in App Store Connect to remove the subscription description until a proper paywall and IAP purchase flow are implemented in a future update. The app description (in the main App Store listing) already accurately describes the free features.

---

### Guideline 2.1(b) — Business Model Questions

**Q1: Who are the users that will use the paid subscriptions in the app?**
A: The subscription (Pro plan) is intended for users who want to unlock additional content and remove ads. In the current build (1.0.0+12), all features are free — the subscription system is still under development and will be introduced in a future update.

**Q2: Where can users purchase the features that can be accessed in the app?**
A: Subscriptions will be available via iOS In-App Purchase (StoreKit). A paywall screen inside the app will offer the purchase. Note: the IAP flow is not yet implemented in the current build.

**Q3: What specific types of previously purchased subscriptions can a user access in the app?**
A: This is the initial release — there are no previously purchased subscriptions. Subscriptions from previous versions on other platforms (if any) would be accessible through server-side receipt verification, but this feature is not yet active.

**Q4: What paid content, subscriptions, or features are unlocked within the app that do not use In-App Purchase?**
A: None. The app does not unlock any content outside of In-App Purchase. There are no promo codes, direct payment links, or other purchase mechanisms.

---

## Summary of Changes in Build 1.0.0+12

1. **Server-side account deletion**: Added `DELETE /v1/auth/account` endpoint with full data cleanup (player record, scores, daily completions, challenges, tournament entries, subscriptions).

## Action Items We Will Take in App Store Connect

1. Remove "In-App Controls" from age rating
2. Remove or revise the subscription IAP metadata description
