import '../providers/debug_accounts_provider.dart';

/// In debug mode, replaces the backend isPro check with a local override
/// from the active test profile.
bool debugProOverride(List<TestProfile> profiles, String? activeId) {
  if (activeId == null) return false;
  final active = profiles.where((p) => p.id == activeId).firstOrNull;
  return active?.isPro ?? false;
}
