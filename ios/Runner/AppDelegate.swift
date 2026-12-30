import Flutter
import Security
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    clearKeychainAfterReinstall(application)
    // Agar notifikasi juga tampil dan bisa diketuk saat aplikasi terbuka.
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  /// Keychain tetap ada setelah aplikasi dihapus, sedangkan UserDefaults ikut
  /// terhapus. Tanpa ini, orang berikutnya yang memasang ulang aplikasi di HP
  /// yang sama langsung masuk ke akun lama.
  private func clearKeychainAfterReinstall(_ application: UIApplication) {
    // Sebelum HP dibuka kuncinya, UserDefaults bisa terbaca kosong.
    guard application.isProtectedDataAvailable else { return }
    let key = "helpdesk.installed"
    guard !UserDefaults.standard.bool(forKey: key) else { return }
    // Nama service bawaan flutter_secure_storage (AppleOptions.defaultAccountName).
    let query: [CFString: Any] = [
      kSecClass: kSecClassGenericPassword,
      kSecAttrService: "flutter_secure_storage_service",
      kSecAttrSynchronizable: kSecAttrSynchronizableAny,
    ]
    let status = SecItemDelete(query as CFDictionary)
    if status == errSecSuccess || status == errSecItemNotFound {
      UserDefaults.standard.set(true, forKey: key)
    }
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
