# Graph Report - .  (2026-06-15)

## Corpus Check
- Large corpus: 319 files · ~190,548 words. Semantic extraction will be expensive (many Claude tokens). Consider running on a subfolder, or use --no-semantic to run AST-only.

## Summary
- 287 nodes · 172 edges · 146 communities detected
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## God Nodes (most connected - your core abstractions)
1. `DB` - 30 edges
2. `Handler` - 24 edges
3. `generate_icon()` - 7 edges
4. `AppDelegate` - 5 edges
5. `draw_brain()` - 4 edges
6. `generateJWT()` - 4 edges
7. `resolvePlayerID()` - 4 edges
8. `New()` - 4 edges
9. `RunnerTests` - 3 edges
10. `GeneratedPluginRegistrant` - 3 edges

## Surprising Connections (you probably didn't know these)
- None detected - all connections are within the same source files.

## Communities

### Community 0 - "DB (31 nodes)"
Cohesion: 0.07
Nodes (2): DB, New()

### Community 1 - "Handler (24 nodes)"
Cohesion: 0.09
Nodes (2): generateJWT(), Handler

### Community 2 - "auth.go (15 nodes)"
Cohesion: 0.2
Nodes (14): AuthMiddleware(), AuthRequired(), getJWTSecret(), GetPlayerID(), OptionalAuthMiddleware(), resolvePlayerID(), verifyJWT(), writeError() (+6 more)

### Community 3 - "generate_icons.py (14 nodes)"
Cohesion: 0.22
Nodes (13): bg(), draw_brain(), draw_dumbbell(), draw_glow(), ellipse_centered(), generate_icon(), main(), Brain Gym icon - realistic brain on top, bold dumbbell below, modern app style. (+5 more)

### Community 4 - "db.go (11 nodes)"
Cohesion: 0.2
Nodes (3): LeaderboardResponse, SubmitScoreRequest, SubmitScoreResponse

### Community 5 - "subscription.go (11 nodes)"
Cohesion: 0.2
Nodes (9): StripeCheckoutSession, Subscription, milestone, stripeCheckoutRequest, stripeCheckoutResponse, subscriptionStatusResponse, verifyReceiptRequest, defaultMilestones() (+1 more)

### Community 6 - "AppDelegate (6 nodes)"
Cohesion: 0.33
Nodes (3): AppDelegate, FlutterAppDelegate, FlutterImplicitEngineDelegate

### Community 7 - "queries.go (5 nodes)"
Cohesion: 0.4
Nodes (4): DailyCompletion, LeaderboardEntry, Player, Score

### Community 8 - "RunnerTests (4 nodes)"
Cohesion: 0.5
Nodes (2): RunnerTests, XCTestCase

### Community 9 - "GeneratedPluginRegistrant.java (4 nodes)"
Cohesion: 0.67
Nodes (2): GeneratedPluginRegistrant, -registerWithRegistry

### Community 10 - "flutter_lldb_helper.py (4 nodes)"
Cohesion: 0.5
Nodes (2): handle_new_rx_page(), Intercept NOTIFY_DEBUGGER_ABOUT_RX_PAGES and touch the pages.

### Community 11 - "auth_test.go (4 nodes)"
Cohesion: 0.67
Nodes (2): contains(), TestEmailValidation()

### Community 12 - "tournament.go (4 nodes)"
Cohesion: 0.5
Nodes (3): TournamentEntry, WeeklyTournament, submitTournamentRequest

### Community 13 - "challenge.go (4 nodes)"
Cohesion: 0.5
Nodes (3): Challenge, acceptChallengeRequest, createChallengeRequest

### Community 14 - "daily.go (4 nodes)"
Cohesion: 0.5
Nodes (3): DailyCompleteRequest, DailyCompleteResponse, DailyResponse

### Community 15 - "SceneDelegate (3 nodes)"
Cohesion: 0.67
Nodes (2): FlutterSceneDelegate, SceneDelegate

### Community 16 - "audioplayers_darwin-dummy.m (2 nodes)"
Cohesion: 1.0
Nodes (1): PodsDummy_audioplayers_darwin

### Community 17 - "Google-Mobile-Ads-SDK-dummy.m (2 nodes)"
Cohesion: 1.0
Nodes (1): PodsDummy_Google_Mobile_Ads_SDK

### Community 18 - "webview_flutter_wkwebview-dummy.m (2 nodes)"
Cohesion: 1.0
Nodes (1): PodsDummy_webview_flutter_wkwebview

### Community 19 - "Pods-Runner-dummy.m (2 nodes)"
Cohesion: 1.0
Nodes (1): PodsDummy_Pods_Runner

### Community 20 - "Pods-RunnerTests-dummy.m (2 nodes)"
Cohesion: 1.0
Nodes (1): PodsDummy_Pods_RunnerTests

### Community 21 - "google_mobile_ads-dummy.m (2 nodes)"
Cohesion: 1.0
Nodes (1): PodsDummy_google_mobile_ads

### Community 22 - "in_app_purchase_storekit-dummy.m (2 nodes)"
Cohesion: 1.0
Nodes (1): PodsDummy_in_app_purchase_storekit

### Community 23 - "GADAdSize.h (2 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 24 - "MainActivity.kt (2 nodes)"
Cohesion: 1.0
Nodes (1): MainActivity

### Community 25 - "Runner-Bridging-Header.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 26 - "UMPConsentInformation.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 27 - "UMPRequestParameters.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 28 - "UMPDebugSettings.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 29 - "UMPConsentForm.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 30 - "UMPError.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 31 - "UserMessagingPlatform.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 32 - "audioplayers_darwin-umbrella.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 33 - "Google-Mobile-Ads-SDK-umbrella.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 34 - "webview_flutter_wkwebview-umbrella.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 35 - "Pods-Runner-umbrella.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 36 - "Pods-RunnerTests-umbrella.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 37 - "google_mobile_ads-umbrella.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 38 - "in_app_purchase_storekit-umbrella.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 39 - "GoogleMobileAdsPlaceholder.swift (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 40 - "GADMediaContent.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 41 - "GADExtras.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 42 - "GAMRequest.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 43 - "GADAppOpenAd.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 44 - "GADCustomEventInterstitialDelegate.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 45 - "GADVideoController.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 46 - "GADRewardedAd.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 47 - "GADVideoOptions.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 48 - "GADCustomEventNativeAdDelegate.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 49 - "GADNativeAdImageAdLoaderOptions.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 50 - "GADNativeAdImage+Mediation.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 51 - "GADAudioVideoManagerDelegate.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 52 - "GADAdLoaderAdTypes.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 53 - "GADCustomEventInterstitial.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 54 - "GADCustomNativeAd.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 55 - "GADAdFormat.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 56 - "GADAdMetadata.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 57 - "GADCustomEventRequest.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 58 - "GADFullScreenContentDelegate.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 59 - "GADNativeAd+CustomClickGesture.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 60 - "GADNativeAdUnconfirmedClickDelegate.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 61 - "GADAudioVideoManager.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 62 - "GADServerSideVerificationOptions.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 63 - "GADRewardedInterstitialAd.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 64 - "GADMediaView.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 65 - "GADMuteThisAdReason.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 66 - "GADAdSizeDelegate.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 67 - "GADVideoControllerDelegate.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 68 - "GADMediaAspectRatio.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 69 - "GADInitializationStatus.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 70 - "GoogleMobileAdsDefines.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 71 - "GADAdChoicesView.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 72 - "GADAdReward.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 73 - "GADDebugOptionsViewController.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 74 - "GADNativeAdViewAdOptions.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 75 - "GADAdLoader.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 76 - "GADCustomNativeAdDelegate.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 77 - "GADNativeAdImage.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 78 - "GADNativeAdDelegate.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 79 - "GADQueryInfo.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 80 - "GADPresentationError.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 81 - "GADNativeAdAssetIdentifiers.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 82 - "GADDisplayAdMeasurement.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 83 - "GADNativeMuteThisAdLoaderOptions.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 84 - "GADCustomEventNativeAd.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 85 - "GADAppEventDelegate.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 86 - "GADNativeAd.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 87 - "GADSearchBannerView.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 88 - "GADAdNetworkExtras.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 89 - "GAMInterstitialAd.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 90 - "GADResponseInfo.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 91 - "GADCustomEventBanner.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 92 - "GADRequestError.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 93 - "GADCustomEventExtras.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 94 - "GADNativeAdCustomClickGestureOptions.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 95 - "GADAdLoader+ServerToServer.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 96 - "GADRequest.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 97 - "GADMultipleAdsAdLoaderOptions.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 98 - "GADAdLoaderDelegate.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 99 - "GADCustomEventBannerDelegate.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 100 - "GAMBannerViewOptions.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 101 - "GADAdValue.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 102 - "GADBannerViewDelegate.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 103 - "GADDynamicHeightSearchRequest.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 104 - "GADAdChoicesPosition.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 105 - "GoogleMobileAds.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 106 - "GADInterstitialAd.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 107 - "GADCustomEventParameters.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 108 - "GADNativeAd+ConfirmationClick.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 109 - "GADMobileAds.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 110 - "GADRequestConfiguration.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 111 - "GAMBannerView.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 112 - "GADNativeAdMediaAdLoaderOptions.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 113 - "GADBannerView.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 114 - "GADRequest+AdString.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 115 - "GADMediationNativeAd.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 116 - "GADMEnums.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 117 - "GADMediationAdConfiguration.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 118 - "GADMediationAdRequest.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 119 - "GADMAdNetworkAdapterProtocol.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 120 - "GADMediationBannerAd.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 121 - "GADMediationAdEventDelegate.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 122 - "GADMAdNetworkConnectorProtocol.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 123 - "GADMediationAdSize.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 124 - "GADMediationRewardedAd.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 125 - "GADMediationServerConfiguration.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 126 - "GADMediatedUnifiedNativeAd.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 127 - "GADMediationAppOpenAd.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 128 - "GADMediationAd.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 129 - "GADMediatedUnifiedNativeAdNotificationSource.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 130 - "GADMediationAdapter.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 131 - "GADMediationInterstitialAd.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 132 - "GADVersionNumber.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 133 - "GADSignal.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 134 - "GADInterstitialSignalRequest.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 135 - "GADRewardedInterstitialSignalRequest.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 136 - "GADAppOpenSignalRequest.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 137 - "GADRewardedSignalRequest.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 138 - "GADSignalRequest.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 139 - "GADBannerSignalRequest.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 140 - "GADNativeSignalRequest.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 141 - "GADRTBRequestParameters.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 142 - "GADRTBAdapter.h (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 143 - "build.gradle.kts (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 144 - "settings.gradle.kts (1 nodes)"
Cohesion: 1.0
Nodes (0): 

### Community 145 - "admin.go (1 nodes)"
Cohesion: 1.0
Nodes (0): 

## Knowledge Gaps
- **44 isolated node(s):** `-registerWithRegistry`, `Intercept NOTIFY_DEBUGGER_ABOUT_RX_PAGES and touch the pages.`, `PodsDummy_audioplayers_darwin`, `PodsDummy_Google_Mobile_Ads_SDK`, `PodsDummy_webview_flutter_wkwebview` (+39 more)
  These have ≤1 connection - possible missing edges or undocumented components.
- **Thin community `audioplayers_darwin-dummy.m (2 nodes)`** (2 nodes): `audioplayers_darwin-dummy.m`, `PodsDummy_audioplayers_darwin`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `Google-Mobile-Ads-SDK-dummy.m (2 nodes)`** (2 nodes): `Google-Mobile-Ads-SDK-dummy.m`, `PodsDummy_Google_Mobile_Ads_SDK`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `webview_flutter_wkwebview-dummy.m (2 nodes)`** (2 nodes): `webview_flutter_wkwebview-dummy.m`, `PodsDummy_webview_flutter_wkwebview`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `Pods-Runner-dummy.m (2 nodes)`** (2 nodes): `Pods-Runner-dummy.m`, `PodsDummy_Pods_Runner`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `Pods-RunnerTests-dummy.m (2 nodes)`** (2 nodes): `Pods-RunnerTests-dummy.m`, `PodsDummy_Pods_RunnerTests`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `google_mobile_ads-dummy.m (2 nodes)`** (2 nodes): `google_mobile_ads-dummy.m`, `PodsDummy_google_mobile_ads`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `in_app_purchase_storekit-dummy.m (2 nodes)`** (2 nodes): `in_app_purchase_storekit-dummy.m`, `PodsDummy_in_app_purchase_storekit`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADAdSize.h (2 nodes)`** (2 nodes): `GADAdSize.h`, `GADAdSize()`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `MainActivity.kt (2 nodes)`** (2 nodes): `MainActivity.kt`, `MainActivity`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `Runner-Bridging-Header.h (1 nodes)`** (1 nodes): `Runner-Bridging-Header.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `UMPConsentInformation.h (1 nodes)`** (1 nodes): `UMPConsentInformation.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `UMPRequestParameters.h (1 nodes)`** (1 nodes): `UMPRequestParameters.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `UMPDebugSettings.h (1 nodes)`** (1 nodes): `UMPDebugSettings.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `UMPConsentForm.h (1 nodes)`** (1 nodes): `UMPConsentForm.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `UMPError.h (1 nodes)`** (1 nodes): `UMPError.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `UserMessagingPlatform.h (1 nodes)`** (1 nodes): `UserMessagingPlatform.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `audioplayers_darwin-umbrella.h (1 nodes)`** (1 nodes): `audioplayers_darwin-umbrella.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `Google-Mobile-Ads-SDK-umbrella.h (1 nodes)`** (1 nodes): `Google-Mobile-Ads-SDK-umbrella.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `webview_flutter_wkwebview-umbrella.h (1 nodes)`** (1 nodes): `webview_flutter_wkwebview-umbrella.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `Pods-Runner-umbrella.h (1 nodes)`** (1 nodes): `Pods-Runner-umbrella.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `Pods-RunnerTests-umbrella.h (1 nodes)`** (1 nodes): `Pods-RunnerTests-umbrella.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `google_mobile_ads-umbrella.h (1 nodes)`** (1 nodes): `google_mobile_ads-umbrella.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `in_app_purchase_storekit-umbrella.h (1 nodes)`** (1 nodes): `in_app_purchase_storekit-umbrella.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GoogleMobileAdsPlaceholder.swift (1 nodes)`** (1 nodes): `GoogleMobileAdsPlaceholder.swift`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMediaContent.h (1 nodes)`** (1 nodes): `GADMediaContent.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADExtras.h (1 nodes)`** (1 nodes): `GADExtras.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GAMRequest.h (1 nodes)`** (1 nodes): `GAMRequest.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADAppOpenAd.h (1 nodes)`** (1 nodes): `GADAppOpenAd.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADCustomEventInterstitialDelegate.h (1 nodes)`** (1 nodes): `GADCustomEventInterstitialDelegate.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADVideoController.h (1 nodes)`** (1 nodes): `GADVideoController.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADRewardedAd.h (1 nodes)`** (1 nodes): `GADRewardedAd.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADVideoOptions.h (1 nodes)`** (1 nodes): `GADVideoOptions.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADCustomEventNativeAdDelegate.h (1 nodes)`** (1 nodes): `GADCustomEventNativeAdDelegate.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADNativeAdImageAdLoaderOptions.h (1 nodes)`** (1 nodes): `GADNativeAdImageAdLoaderOptions.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADNativeAdImage+Mediation.h (1 nodes)`** (1 nodes): `GADNativeAdImage+Mediation.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADAudioVideoManagerDelegate.h (1 nodes)`** (1 nodes): `GADAudioVideoManagerDelegate.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADAdLoaderAdTypes.h (1 nodes)`** (1 nodes): `GADAdLoaderAdTypes.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADCustomEventInterstitial.h (1 nodes)`** (1 nodes): `GADCustomEventInterstitial.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADCustomNativeAd.h (1 nodes)`** (1 nodes): `GADCustomNativeAd.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADAdFormat.h (1 nodes)`** (1 nodes): `GADAdFormat.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADAdMetadata.h (1 nodes)`** (1 nodes): `GADAdMetadata.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADCustomEventRequest.h (1 nodes)`** (1 nodes): `GADCustomEventRequest.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADFullScreenContentDelegate.h (1 nodes)`** (1 nodes): `GADFullScreenContentDelegate.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADNativeAd+CustomClickGesture.h (1 nodes)`** (1 nodes): `GADNativeAd+CustomClickGesture.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADNativeAdUnconfirmedClickDelegate.h (1 nodes)`** (1 nodes): `GADNativeAdUnconfirmedClickDelegate.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADAudioVideoManager.h (1 nodes)`** (1 nodes): `GADAudioVideoManager.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADServerSideVerificationOptions.h (1 nodes)`** (1 nodes): `GADServerSideVerificationOptions.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADRewardedInterstitialAd.h (1 nodes)`** (1 nodes): `GADRewardedInterstitialAd.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMediaView.h (1 nodes)`** (1 nodes): `GADMediaView.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMuteThisAdReason.h (1 nodes)`** (1 nodes): `GADMuteThisAdReason.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADAdSizeDelegate.h (1 nodes)`** (1 nodes): `GADAdSizeDelegate.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADVideoControllerDelegate.h (1 nodes)`** (1 nodes): `GADVideoControllerDelegate.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMediaAspectRatio.h (1 nodes)`** (1 nodes): `GADMediaAspectRatio.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADInitializationStatus.h (1 nodes)`** (1 nodes): `GADInitializationStatus.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GoogleMobileAdsDefines.h (1 nodes)`** (1 nodes): `GoogleMobileAdsDefines.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADAdChoicesView.h (1 nodes)`** (1 nodes): `GADAdChoicesView.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADAdReward.h (1 nodes)`** (1 nodes): `GADAdReward.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADDebugOptionsViewController.h (1 nodes)`** (1 nodes): `GADDebugOptionsViewController.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADNativeAdViewAdOptions.h (1 nodes)`** (1 nodes): `GADNativeAdViewAdOptions.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADAdLoader.h (1 nodes)`** (1 nodes): `GADAdLoader.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADCustomNativeAdDelegate.h (1 nodes)`** (1 nodes): `GADCustomNativeAdDelegate.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADNativeAdImage.h (1 nodes)`** (1 nodes): `GADNativeAdImage.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADNativeAdDelegate.h (1 nodes)`** (1 nodes): `GADNativeAdDelegate.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADQueryInfo.h (1 nodes)`** (1 nodes): `GADQueryInfo.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADPresentationError.h (1 nodes)`** (1 nodes): `GADPresentationError.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADNativeAdAssetIdentifiers.h (1 nodes)`** (1 nodes): `GADNativeAdAssetIdentifiers.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADDisplayAdMeasurement.h (1 nodes)`** (1 nodes): `GADDisplayAdMeasurement.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADNativeMuteThisAdLoaderOptions.h (1 nodes)`** (1 nodes): `GADNativeMuteThisAdLoaderOptions.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADCustomEventNativeAd.h (1 nodes)`** (1 nodes): `GADCustomEventNativeAd.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADAppEventDelegate.h (1 nodes)`** (1 nodes): `GADAppEventDelegate.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADNativeAd.h (1 nodes)`** (1 nodes): `GADNativeAd.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADSearchBannerView.h (1 nodes)`** (1 nodes): `GADSearchBannerView.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADAdNetworkExtras.h (1 nodes)`** (1 nodes): `GADAdNetworkExtras.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GAMInterstitialAd.h (1 nodes)`** (1 nodes): `GAMInterstitialAd.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADResponseInfo.h (1 nodes)`** (1 nodes): `GADResponseInfo.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADCustomEventBanner.h (1 nodes)`** (1 nodes): `GADCustomEventBanner.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADRequestError.h (1 nodes)`** (1 nodes): `GADRequestError.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADCustomEventExtras.h (1 nodes)`** (1 nodes): `GADCustomEventExtras.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADNativeAdCustomClickGestureOptions.h (1 nodes)`** (1 nodes): `GADNativeAdCustomClickGestureOptions.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADAdLoader+ServerToServer.h (1 nodes)`** (1 nodes): `GADAdLoader+ServerToServer.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADRequest.h (1 nodes)`** (1 nodes): `GADRequest.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMultipleAdsAdLoaderOptions.h (1 nodes)`** (1 nodes): `GADMultipleAdsAdLoaderOptions.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADAdLoaderDelegate.h (1 nodes)`** (1 nodes): `GADAdLoaderDelegate.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADCustomEventBannerDelegate.h (1 nodes)`** (1 nodes): `GADCustomEventBannerDelegate.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GAMBannerViewOptions.h (1 nodes)`** (1 nodes): `GAMBannerViewOptions.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADAdValue.h (1 nodes)`** (1 nodes): `GADAdValue.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADBannerViewDelegate.h (1 nodes)`** (1 nodes): `GADBannerViewDelegate.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADDynamicHeightSearchRequest.h (1 nodes)`** (1 nodes): `GADDynamicHeightSearchRequest.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADAdChoicesPosition.h (1 nodes)`** (1 nodes): `GADAdChoicesPosition.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GoogleMobileAds.h (1 nodes)`** (1 nodes): `GoogleMobileAds.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADInterstitialAd.h (1 nodes)`** (1 nodes): `GADInterstitialAd.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADCustomEventParameters.h (1 nodes)`** (1 nodes): `GADCustomEventParameters.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADNativeAd+ConfirmationClick.h (1 nodes)`** (1 nodes): `GADNativeAd+ConfirmationClick.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMobileAds.h (1 nodes)`** (1 nodes): `GADMobileAds.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADRequestConfiguration.h (1 nodes)`** (1 nodes): `GADRequestConfiguration.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GAMBannerView.h (1 nodes)`** (1 nodes): `GAMBannerView.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADNativeAdMediaAdLoaderOptions.h (1 nodes)`** (1 nodes): `GADNativeAdMediaAdLoaderOptions.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADBannerView.h (1 nodes)`** (1 nodes): `GADBannerView.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADRequest+AdString.h (1 nodes)`** (1 nodes): `GADRequest+AdString.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMediationNativeAd.h (1 nodes)`** (1 nodes): `GADMediationNativeAd.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMEnums.h (1 nodes)`** (1 nodes): `GADMEnums.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMediationAdConfiguration.h (1 nodes)`** (1 nodes): `GADMediationAdConfiguration.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMediationAdRequest.h (1 nodes)`** (1 nodes): `GADMediationAdRequest.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMAdNetworkAdapterProtocol.h (1 nodes)`** (1 nodes): `GADMAdNetworkAdapterProtocol.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMediationBannerAd.h (1 nodes)`** (1 nodes): `GADMediationBannerAd.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMediationAdEventDelegate.h (1 nodes)`** (1 nodes): `GADMediationAdEventDelegate.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMAdNetworkConnectorProtocol.h (1 nodes)`** (1 nodes): `GADMAdNetworkConnectorProtocol.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMediationAdSize.h (1 nodes)`** (1 nodes): `GADMediationAdSize.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMediationRewardedAd.h (1 nodes)`** (1 nodes): `GADMediationRewardedAd.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMediationServerConfiguration.h (1 nodes)`** (1 nodes): `GADMediationServerConfiguration.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMediatedUnifiedNativeAd.h (1 nodes)`** (1 nodes): `GADMediatedUnifiedNativeAd.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMediationAppOpenAd.h (1 nodes)`** (1 nodes): `GADMediationAppOpenAd.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMediationAd.h (1 nodes)`** (1 nodes): `GADMediationAd.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMediatedUnifiedNativeAdNotificationSource.h (1 nodes)`** (1 nodes): `GADMediatedUnifiedNativeAdNotificationSource.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMediationAdapter.h (1 nodes)`** (1 nodes): `GADMediationAdapter.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADMediationInterstitialAd.h (1 nodes)`** (1 nodes): `GADMediationInterstitialAd.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADVersionNumber.h (1 nodes)`** (1 nodes): `GADVersionNumber.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADSignal.h (1 nodes)`** (1 nodes): `GADSignal.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADInterstitialSignalRequest.h (1 nodes)`** (1 nodes): `GADInterstitialSignalRequest.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADRewardedInterstitialSignalRequest.h (1 nodes)`** (1 nodes): `GADRewardedInterstitialSignalRequest.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADAppOpenSignalRequest.h (1 nodes)`** (1 nodes): `GADAppOpenSignalRequest.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADRewardedSignalRequest.h (1 nodes)`** (1 nodes): `GADRewardedSignalRequest.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADSignalRequest.h (1 nodes)`** (1 nodes): `GADSignalRequest.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADBannerSignalRequest.h (1 nodes)`** (1 nodes): `GADBannerSignalRequest.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADNativeSignalRequest.h (1 nodes)`** (1 nodes): `GADNativeSignalRequest.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADRTBRequestParameters.h (1 nodes)`** (1 nodes): `GADRTBRequestParameters.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `GADRTBAdapter.h (1 nodes)`** (1 nodes): `GADRTBAdapter.h`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `build.gradle.kts (1 nodes)`** (1 nodes): `build.gradle.kts`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `settings.gradle.kts (1 nodes)`** (1 nodes): `settings.gradle.kts`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.
- **Thin community `admin.go (1 nodes)`** (1 nodes): `admin.go`
  Too small to be a meaningful cluster - may be noise or needs more connections extracted.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Handler` connect `Handler (24 nodes)` to `subscription.go (11 nodes)`?**
  _High betweenness centrality (0.001) - this node is a cross-community bridge._
- **What connects `-registerWithRegistry`, `Intercept NOTIFY_DEBUGGER_ABOUT_RX_PAGES and touch the pages.`, `PodsDummy_audioplayers_darwin` to the rest of the system?**
  _44 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `DB (31 nodes)` be split into smaller, more focused modules?**
  _Cohesion score 0.07 - nodes in this community are weakly interconnected._
- **Should `Handler (24 nodes)` be split into smaller, more focused modules?**
  _Cohesion score 0.09 - nodes in this community are weakly interconnected._