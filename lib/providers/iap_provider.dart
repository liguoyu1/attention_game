import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/storage_service.dart';

class IapNotifier extends Notifier<bool> {
  @override
  bool build() {
    final store = StorageService.instanceOrNull;
    if (store == null) return false;
    return store.loadIsPurchased();
  }

  Future<void> purchase() async {
    // TODO: real IAP via in_app_purchase package
    // For MVP, mock purchase
    StorageService.instanceOrNull?.saveIsPurchased(true);
    state = true;
  }

  Future<void> restore() async {
    // TODO: real restore
    final purchased = StorageService.instanceOrNull?.loadIsPurchased() ?? false;
    state = purchased;
  }

  Future<void> setPurchased(bool v) async {
    StorageService.instanceOrNull?.saveIsPurchased(v);
    state = v;
  }
}

final iapProvider = NotifierProvider<IapNotifier, bool>(IapNotifier.new);
