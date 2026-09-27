import FamilyControls
import Foundation
import ManagedSettings
import SwiftUI
import UIKit

enum FocusLockError: Error {
  case unsupportedOS
  case authDenied
  case invalidSelection
  case pickerUnavailable
}

/// Wrapper tipis untuk FamilyControls + ManagedSettings.
///
/// Semua API Screen Time di-guard `#available(iOS 16.0, *)` oleh pemanggilnya
/// (lihat FocusLockChannel). Kelas ini sendiri ditandai @available supaya
/// compiler ikut menjaga batas itu.
@available(iOS 16.0, *)
final class FocusLockManager {
  static let shared = FocusLockManager()

  private let store = ManagedSettingsStore()

  /// Cermin dari blob yang terakhir dipasang. Sumber kebenaran tetap ada di
  /// Dart (SharedPreferences `focusLockConfig`); salinan ini dipakai hanya
  /// untuk memeriksa apakah blob yang tersimpan masih bisa di-decode.
  private let mirrorKey = "qurafy.focusLock.appliedBlob"

  private init() {}

  // MARK: - Authorization

  func requestAuthorization() async -> String {
    do {
      try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
    } catch {
      // Tidak fatal: status sebenarnya dibaca di bawah, dan status itu yang
      // dilaporkan ke Dart. Menolak izin adalah hasil yang valid, bukan error.
    }
    return Self.authStatus
  }

  static var authStatus: String {
    switch AuthorizationCenter.shared.authorizationStatus {
    case .approved: return "approved"
    case .denied: return "denied"
    case .notDetermined: return "notDetermined"
    @unknown default: return "notDetermined"
    }
  }

  // MARK: - Picker

  func presentPicker(
    from presenter: UIViewController,
    completion: @escaping (FamilyActivitySelection?) -> Void
  ) {
    let model = PickerModel()
    let view = PickerView(model: model) { selection in
      presenter.dismiss(animated: true) { completion(selection) }
    }
    let host = UIHostingController(rootView: view)
    host.modalPresentationStyle = .pageSheet
    presenter.present(host, animated: true)
  }

  // MARK: - Encode / decode

  func encode(selection: FamilyActivitySelection) throws -> String {
    let data = try JSONEncoder().encode(selection)
    return data.base64EncodedString()
  }

  func decode(blob: String) throws -> FamilyActivitySelection {
    guard let data = Data(base64Encoded: blob) else {
      throw FocusLockError.invalidSelection
    }
    return try JSONDecoder().decode(FamilyActivitySelection.self, from: data)
  }

  func blockedCount(of selection: FamilyActivitySelection) -> Int {
    selection.applicationTokens.count
      + selection.categoryTokens.count
      + selection.webDomainTokens.count
  }

  // MARK: - Shield

  func apply(selectionBlob: String) throws {
    guard Self.authStatus == "approved" else { throw FocusLockError.authDenied }

    let selection = try decode(blob: selectionBlob)
    let apps = selection.applicationTokens
    let categories = selection.categoryTokens
    let domains = selection.webDomainTokens

    guard !apps.isEmpty || !categories.isEmpty || !domains.isEmpty else {
      throw FocusLockError.invalidSelection
    }

    // Nil berarti "tidak ada yang diblokir untuk kategori ini", bukan error.
    store.shield.applications = apps.isEmpty ? nil : apps
    store.shield.applicationCategories = categories.isEmpty ? nil : .specific(categories)
    store.shield.webDomains = domains.isEmpty ? nil : domains

    UserDefaults.standard.set(selectionBlob, forKey: mirrorKey)
  }

  func clear() {
    store.clearAllSettings()
    UserDefaults.standard.removeObject(forKey: mirrorKey)
  }

  func isShieldActive() -> Bool {
    if let apps = store.shield.applications, !apps.isEmpty { return true }
    if store.shield.applicationCategories != nil { return true }
    if let domains = store.shield.webDomains, !domains.isEmpty { return true }
    return false
  }

  /// Perkiraan validitas selection.
  ///
  /// v1 memakai "blob masih bisa di-decode" sebagai proksi. Batasannya: token
  /// aplikasi yang sudah di-uninstall dari device **tidak** membuat decode
  /// gagal, jadi kasus itu belum terdeteksi di v1 — shield-nya hanya tidak
  /// berdampak. Yang terdeteksi adalah blob yang hilang atau rusak, dan itu
  /// memang perlu meminta user memilih ulang.
  func selectionIsValid() -> Bool {
    guard let blob = UserDefaults.standard.string(forKey: mirrorKey) else {
      // Tidak ada cermin. Kalau shield juga tidak aktif, tidak ada yang salah.
      return !isShieldActive()
    }
    return (try? decode(blob: blob)) != nil
  }

  func status() -> [String: Any] {
    return [
      "isShieldActive": isShieldActive(),
      "isSelectionValid": selectionIsValid(),
      "authStatus": Self.authStatus,
    ]
  }
}

// MARK: - Picker UI

@available(iOS 16.0, *)
private final class PickerModel: ObservableObject {
  @Published var selection = FamilyActivitySelection()
}

@available(iOS 16.0, *)
private struct PickerView: View {
  @ObservedObject var model: PickerModel
  let onFinish: (FamilyActivitySelection?) -> Void

  var body: some View {
    NavigationStack {
      FamilyActivityPicker(selection: $model.selection)
        .navigationTitle("Pilih Aplikasi")
        .toolbar {
          ToolbarItem(placement: .cancellationAction) {
            Button("Batal") { onFinish(nil) }
          }
          ToolbarItem(placement: .confirmationAction) {
            Button("Simpan") { onFinish(model.selection) }
          }
        }
    }
  }
}
