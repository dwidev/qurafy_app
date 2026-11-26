import FamilyControls
import Flutter
import UIKit

func setupFocusLockChannel(with binaryMessenger: FlutterBinaryMessenger) {
  let channel = FlutterMethodChannel(
    name: "app.qurafy.quran/focus_lock",
    binaryMessenger: binaryMessenger
  )

  channel.setMethodCallHandler { (call: FlutterMethodCall, result: @escaping FlutterResult) in
    // Channel didaftarkan di semua versi iOS. Di iOS 15 jawabannya bukan
    // Unimplemented, tapi UNSUPPORTED_OS, supaya Dart bisa membedakan
    // "perangkat tidak mendukung" dari "channel belum terpasang".
    guard #available(iOS 16.0, *) else {
      result(
        FlutterError(
          code: "UNSUPPORTED_OS",
          message: "Fokus kunci aplikasi hanya tersedia di iOS 16 ke atas.",
          details: nil
        )
      )
      return
    }

    switch call.method {
    case "requestAuthorization":
      Task {
        let status = await FocusLockManager.shared.requestAuthorization()
        result(status)
      }

    case "pickApps":
      guard FocusLockManager.authStatus == "approved" else {
        result(
          FlutterError(
            code: "AUTH_DENIED",
            message: "Izin Screen Time belum diberikan.",
            details: nil
          )
        )
        return
      }
      guard let presenter = focusLockTopViewController() else {
        result(
          FlutterError(
            code: "PICKER_UNAVAILABLE",
            message: "Tidak ada view controller untuk menampilkan picker.",
            details: nil
          )
        )
        return
      }
      FocusLockManager.shared.presentPicker(from: presenter) { selection in
        // nil = user menutup picker tanpa menyimpan. Bukan error.
        guard let selection else {
          result(nil)
          return
        }
        do {
          let blob = try FocusLockManager.shared.encode(selection: selection)
          result([
            "selectionBlob": blob,
            "blockedCount": FocusLockManager.shared.blockedCount(of: selection),
          ])
        } catch {
          result(
            FlutterError(
              code: "PICKER_UNAVAILABLE",
              message: "Pilihan aplikasi gagal disimpan.",
              details: String(describing: error)
            )
          )
        }
      }

    case "applyShield":
      guard let args = call.arguments as? [String: Any],
            let blob = args["selectionBlob"] as? String,
            !blob.isEmpty else {
        result(
          FlutterError(
            code: "INVALID_SELECTION",
            message: "selectionBlob tidak boleh kosong.",
            details: nil
          )
        )
        return
      }
      do {
        try FocusLockManager.shared.apply(selectionBlob: blob)
        result(true)
      } catch FocusLockError.authDenied {
        result(
          FlutterError(
            code: "AUTH_DENIED",
            message: "Izin Screen Time dicabut. Aktifkan lagi di Pengaturan iOS.",
            details: nil
          )
        )
      } catch {
        result(
          FlutterError(
            code: "INVALID_SELECTION",
            message: "Pilihan aplikasi tidak lagi valid. Pilih ulang, ya.",
            details: String(describing: error)
          )
        )
      }

    case "clearShield":
      FocusLockManager.shared.clear()
      result(true)

    case "getStatus":
      result(FocusLockManager.shared.status())

    default:
      result(FlutterMethodNotImplemented)
    }
  }
}

@available(iOS 16.0, *)
private func focusLockTopViewController() -> UIViewController? {
  let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
  let window = scenes.flatMap { $0.windows }.first { $0.isKeyWindow }
  var top = window?.rootViewController
  while let presented = top?.presentedViewController {
    top = presented
  }
  return top
}
