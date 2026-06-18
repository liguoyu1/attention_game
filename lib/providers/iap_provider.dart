import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart' as iap;
import '../core/storage_service.dart';
import '../services/api_client.dart';

/// Product IDs configured in App Store Connect / Google Play Console.
/// Replace with your real product IDs before release.
class IapProducts {
  static const String proLifetime = 'com.attentionforge.pro_lifetime';
  static const String monthlyPro = 'com.attentionforge.pro_monthly';
  static const String yearlyPro = 'com.attentionforge.pro_yearly';

  static const Set<String> allIds = {proLifetime, monthlyPro, yearlyPro};
}

/// IAP state.
class IapState {
  final bool purchased;
  final bool loading;
  final String? error;
  final bool restoring;
  final List<iap.ProductDetails> products;

  const IapState({
    this.purchased = false,
    this.loading = false,
    this.error,
    this.restoring = false,
    this.products = const [],
  });
}

class IapNotifier extends Notifier<IapState> {
  final iap.InAppPurchase _iap = iap.InAppPurchase.instance;
  StreamSubscription<List<iap.PurchaseDetails>>? _sub;
  final ApiClient _api = ApiClient();

  @override
  IapState build() {
    final purchased = StorageService.instanceOrNull?.loadIsPurchased() ?? false;

    // Listen for purchase updates from the store
    _sub = _iap.purchaseStream.listen(_onPurchaseUpdate);
    ref.onDispose(() => _sub?.cancel());

    // Load product details
    _loadProducts();

    return IapState(purchased: purchased, loading: true);
  }

  Future<void> _loadProducts() async {
    try {
      final available = await _iap.queryProductDetails(IapProducts.allIds);
      final products = available.productDetails
          .where((p) => IapProducts.allIds.contains(p.id))
          .toList();
      state = IapState(purchased: state.purchased, products: products);
    } catch (e) {
      debugPrint('IapNotifier: load products failed: $e');
      state = IapState(purchased: state.purchased, error: '无法加载商品信息');
    }
  }

  Future<void> purchase({String? productId}) async {
    final pid = productId ?? IapProducts.proLifetime;
    final idx = state.products.indexWhere((p) => p.id == pid);
    if (idx == -1) {
      state = IapState(purchased: state.purchased, error: '商品不可用', products: state.products);
      return;
    }

    state = IapState(purchased: state.purchased, loading: true, products: state.products);

    final isSubscription = pid.contains('monthly') || pid.contains('yearly');
    final param = iap.PurchaseParam(productDetails: state.products[idx]);
    final result = isSubscription
        ? await _iap.buyNonConsumable(purchaseParam: param) // fallback: store uses non-consumable
        : await _iap.buyNonConsumable(purchaseParam: param);
    if (!result) {
      state = IapState(purchased: state.purchased, error: '购买失败', products: state.products);
    }
  }

  Future<void> restore() async {
    state = IapState(purchased: state.purchased, restoring: true, products: state.products);

    await _iap.restorePurchases();

    // After restore, re-check local flag
    final purchased = StorageService.instanceOrNull?.loadIsPurchased() ?? false;
    state = IapState(purchased: purchased, products: state.products);
  }

  void _onPurchaseUpdate(List<iap.PurchaseDetails> details) {
    for (final d in details) {
      switch (d.status) {
        case iap.PurchaseStatus.purchased:
        case iap.PurchaseStatus.restored:
          _handlePurchase(d);
          break;
        case iap.PurchaseStatus.error:
          debugPrint('IapNotifier: purchase error: ${d.error}');
          state = IapState(
            purchased: state.purchased,
            error: d.error?.message ?? '购买失败',
            products: state.products,
          );
          break;
        case iap.PurchaseStatus.pending:
          break;
        case iap.PurchaseStatus.canceled:
          break;
      }

      if (d.pendingCompletePurchase) {
        _iap.completePurchase(d);
      }
    }
  }

  Future<void> _handlePurchase(iap.PurchaseDetails details) async {
    // Save locally
    StorageService.instanceOrNull?.saveIsPurchased(true);

    // Verify receipt with backend
    final receipt = details.verificationData.serverVerificationData;
    if (receipt.isNotEmpty) {
      await _api.verifyReceipt(
        receipt: receipt,
        provider: defaultTargetPlatform == TargetPlatform.iOS
            ? 'appstore'
            : 'googleplay',
      );
    }

    _setPurchased(true);
  }

  void _setPurchased(bool v) {
    StorageService.instanceOrNull?.saveIsPurchased(v);
    state = IapState(purchased: v, products: state.products);
  }
}

final iapProvider = NotifierProvider<IapNotifier, IapState>(IapNotifier.new);
