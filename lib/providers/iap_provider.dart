import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/storage_service.dart';

class IapNotifier extends Notifier<bool> {
  @override
  bool build() {
    return StorageService.instance.loadIsPurchased();
  }

  Future<void> purchase() async {
    // TODO: real IAP via in_app_purchase package
    // For MVP, mock purchase
    await StorageService.instance.saveIsPurchased(true);
    state = true;
  }

  Future<void> restore() async {
    // TODO: real restore
    final purchased = StorageService.instance.loadIsPurchased();
    state = purchased;
  }

  Future<void> setPurchased(bool v) async {
    await StorageService.instance.saveIsPurchased(v);
    state = v;
  }
}

final iapProvider = NotifierProvider<IapNotifier, bool>(IapNotifier.new);
