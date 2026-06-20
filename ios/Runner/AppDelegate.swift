import Flutter
import UIKit
import StoreKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // DEBUG: Verify StoreKit products are loadable
    let ids: Set<String> = [
      "com.attentionforge.pro_lifetime",
      "com.attentionforge.pro_monthly",
      "com.attentionforge.pro_yearly"
    ]
    if #available(iOS 15.0, *) {
      Task {
        do {
          let products = try await Product.products(for: ids)
          print("[SKDebug] StoreKit2 products: \(products.count)")
          for p in products {
            print("[SKDebug] → id=\(p.id) name=\(p.displayName) price=\(p.price)")
          }
          if products.count == ids.count {
            print("[SKDebug] All products loaded!")
          } else {
            let loaded = Set(products.map { $0.id })
            let missing = ids.subtracting(loaded)
            print("[SKDebug] Missing: \(missing)")
          }
        } catch {
          print("[SKDebug] Product.products error: \(error)")
        }
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
