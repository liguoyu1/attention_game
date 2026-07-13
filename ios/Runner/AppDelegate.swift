import Flutter
import UIKit
import StoreKit
import AppTrackingTransparency

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var attObserver: NSObjectProtocol?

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

    // ATT: 延迟 300ms 后请求权限 — 等待 UI 就绪但赶在 Flutter 其他权限弹窗前
    attObserver = NotificationCenter.default.addObserver(
      forName: UIApplication.didBecomeActiveNotification,
      object: nil, queue: .main
    ) { [weak self] _ in
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
        self?.requestATT()
      }
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func requestATT() {
    guard attObserver != nil else { return }
    NotificationCenter.default.removeObserver(attObserver!)
    attObserver = nil
    guard #available(iOS 14, *) else { return }
    print("[ATT] requesting...")
    ATTrackingManager.requestTrackingAuthorization { status in
      print("[ATT] status=\(status.rawValue)")
    }
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
