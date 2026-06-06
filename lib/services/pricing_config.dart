import '../core/storage_service.dart';

class PricingConfig {
  static const _prices = [50, 70];
  static const _priceLabels = ['¥50/月', '¥70/月'];

  static int getMonthlyPrice() {
    final group = _getUserGroup();
    return _prices[group];
  }

  static String getMonthlyPriceLabel() {
    return _priceLabels[_getUserGroup()];
  }

  static int _getUserGroup() {
    final svc = StorageService.instanceOrNull;
    if (svc == null) return 0;
    final userId = svc.getPlayerId();
    if (userId == null) return 0;
    return userId.hashCode.isEven ? 0 : 1;
  }
}
