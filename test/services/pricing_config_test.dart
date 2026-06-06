import 'package:flutter_test/flutter_test.dart';
import 'package:attention_forge/services/pricing_config.dart';
import 'package:attention_forge/core/storage_service.dart';

void main() {
  group('PricingConfig', () {
    test('returns valid price', () {
      final price = PricingConfig.getMonthlyPrice();
      expect([50, 70], contains(price));
    });

    test('returns valid label', () {
      final label = PricingConfig.getMonthlyPriceLabel();
      expect(label, anyOf('¥50/月', '¥70/月'));
    });

    test('consistent price for same user', () {
      final p1 = PricingConfig.getMonthlyPrice();
      final p2 = PricingConfig.getMonthlyPrice();
      expect(p1, p2);
    });
  });
}
