import Flutter
import UIKit
import FirebaseCore
import UserNotifications
import WidgetKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    FirebaseApp.configure()

    // Required for foreground notifications on iOS 10+
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    setupLiveActivityChannel(with: engineBridge.applicationRegistrar.messenger())
    setupFocusLockChannel(with: engineBridge.applicationRegistrar.messenger())
    setupWidgetDataChannel(with: engineBridge.applicationRegistrar.messenger())
    setupNotificationSettingsChannel(with: engineBridge.applicationRegistrar.messenger())
  }

  /// Membuka langsung layar notifikasi aplikasi di Settings (iOS 15.4+),
  /// dengan fallback ke halaman app details.
  private func setupNotificationSettingsChannel(with binaryMessenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "app.qurafy.quran/notification_settings",
      binaryMessenger: binaryMessenger
    )

    channel.setMethodCallHandler { (call: FlutterMethodCall, result: @escaping FlutterResult) in
      guard call.method == "openNotificationSettings" else {
        result(FlutterMethodNotImplemented)
        return
      }
      DispatchQueue.main.async {
        let target: URL?
        // openNotificationSettingsURLString baru tersedia di iOS 16; deployment
        // target proyek 15.0, jadi guard memakai 16.0 dan fallback ke app details.
        if #available(iOS 16.0, *),
          let direct = URL(string: UIApplication.openNotificationSettingsURLString)
        {
          target = direct
        } else {
          target = URL(string: UIApplication.openSettingsURLString)
        }
        guard let url = target else {
          result(FlutterError(code: "UNAVAILABLE", message: "settings url missing", details: nil))
          return
        }
        UIApplication.shared.open(url, options: [:]) { opened in
          result(opened ? nil : FlutterError(code: "UNAVAILABLE", message: "cannot open settings", details: nil))
        }
      }
    }
  }

  /// Menulis snapshot JSON ke App Group agar widget bisa membacanya, lalu meminta
  /// WidgetKit merender ulang. Snapshot dibuat di Dart (`WidgetDataService`); di
  /// sini hanya penyimpanan dan pemicu refresh.
  private func setupWidgetDataChannel(with binaryMessenger: FlutterBinaryMessenger) {
    let appGroup = "group.app.qurafy.quran"
    let channel = FlutterMethodChannel(name: "app.qurafy.quran/widgets", binaryMessenger: binaryMessenger)

    channel.setMethodCallHandler { (call: FlutterMethodCall, result: @escaping FlutterResult) in
      switch call.method {
      case "updatePrayerSchedule":
        guard let args = call.arguments as? [String: Any],
              let payload = args["payload"] as? String else {
          result(FlutterError(code: "INVALID_ARGS", message: "Missing payload", details: nil))
          return
        }
        UserDefaults(suiteName: appGroup)?.set(payload, forKey: "qurafy_widget_prayer")
        if #available(iOS 14.0, *) {
          WidgetCenter.shared.reloadAllTimelines()
        }
        result(true)

      case "updateKhatamPlan":
        guard let args = call.arguments as? [String: Any],
              let payload = args["payload"] as? String else {
          result(FlutterError(code: "INVALID_ARGS", message: "Missing payload", details: nil))
          return
        }
        UserDefaults(suiteName: appGroup)?.set(payload, forKey: "qurafy_widget_khatam")
        if #available(iOS 14.0, *) {
          WidgetCenter.shared.reloadAllTimelines()
        }
        result(true)

      case "clearKhatamPlan":
        UserDefaults(suiteName: appGroup)?.removeObject(forKey: "qurafy_widget_khatam")
        if #available(iOS 14.0, *) {
          WidgetCenter.shared.reloadAllTimelines()
        }
        result(true)

      case "updateKhatamGroup":
        guard let args = call.arguments as? [String: Any],
              let payload = args["payload"] as? String else {
          result(FlutterError(code: "INVALID_ARGS", message: "Missing payload", details: nil))
          return
        }
        UserDefaults(suiteName: appGroup)?.set(payload, forKey: "qurafy_widget_khatam_group")
        if #available(iOS 14.0, *) {
          WidgetCenter.shared.reloadAllTimelines()
        }
        result(true)

      case "clearKhatamGroup":
        UserDefaults(suiteName: appGroup)?.removeObject(forKey: "qurafy_widget_khatam_group")
        if #available(iOS 14.0, *) {
          WidgetCenter.shared.reloadAllTimelines()
        }
        result(true)

      case "updateDailyVerse":
        guard let args = call.arguments as? [String: Any],
              let payload = args["payload"] as? String else {
          result(FlutterError(code: "INVALID_ARGS", message: "Missing payload", details: nil))
          return
        }
        UserDefaults(suiteName: appGroup)?.set(payload, forKey: "qurafy_widget_daily_verse")
        if #available(iOS 14.0, *) {
          WidgetCenter.shared.reloadAllTimelines()
        }
        result(true)

      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func setupLiveActivityChannel(with binaryMessenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "app.qurafy.quran/live_activity", binaryMessenger: binaryMessenger)

    channel.setMethodCallHandler { (call: FlutterMethodCall, result: @escaping FlutterResult) in
      guard #available(iOS 16.1, *) else {
        result(FlutterMethodNotImplemented)
        return
      }

      switch call.method {
      case "startTimer":
        guard let args = call.arguments as? [String: Any],
              let scheduleId = args["scheduleId"] as? String,
              let startTimeMillis = args["startTimeMillis"] as? Int64 else {
          result(FlutterError(code: "INVALID_ARGS", message: "Missing required arguments", details: nil))
          return
        }

        let planTitle = args["planTitle"] as? String ?? "Target Khatam"
        let dayInfo = args["dayInfo"] as? String ?? "Hari (1/30)"
        let startSurahName = args["startSurahName"] as? String ?? "Al-Baqarah"
        let startVerse = args["startVerse"] as? Int ?? 1
        let endSurahName = args["endSurahName"] as? String ?? startSurahName
        let endVerse = args["endVerse"] as? Int ?? 20

        LiveActivityManager.shared.startTimer(
          scheduleId: scheduleId,
          planTitle: planTitle,
          dayInfo: dayInfo,
          startSurahName: startSurahName,
          startVerse: startVerse,
          endSurahName: endSurahName,
          endVerse: endVerse,
          startTimeMillis: startTimeMillis
        )
        result(true)

      case "pauseTimer":
        guard let args = call.arguments as? [String: Any],
              let elapsedSeconds = args["elapsedSeconds"] as? Int else {
          result(FlutterError(code: "INVALID_ARGS", message: "Missing required arguments", details: nil))
          return
        }
        let targetTitle = args["targetTitle"] as? String ?? ""
        LiveActivityManager.shared.updateTimer(
          isPlaying: false,
          pausedElapsedSeconds: elapsedSeconds,
          newStartTimeMillis: nil,
          targetTitle: targetTitle
        )
        result(true)

      case "resumeTimer":
        guard let args = call.arguments as? [String: Any],
              let elapsedSeconds = args["elapsedSeconds"] as? Int else {
          result(FlutterError(code: "INVALID_ARGS", message: "Missing required arguments", details: nil))
          return
        }
        let targetTitle = args["targetTitle"] as? String ?? ""
        let newStartTimeMillis = args["newStartTimeMillis"] as? Int64
        LiveActivityManager.shared.updateTimer(
          isPlaying: true,
          pausedElapsedSeconds: elapsedSeconds,
          newStartTimeMillis: newStartTimeMillis,
          targetTitle: targetTitle
        )
        result(true)

      case "endTimer":
        LiveActivityManager.shared.endTimer()
        result(true)

      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
