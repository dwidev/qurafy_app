import SwiftUI

/// Satu sumber warna untuk seluruh widget dan Live Activity. Nilai mengikuti
/// `docs/design-system.md`: permukaan gelap kartu Khatam dan satu aksen hijau
/// yang dipakai tanpa variasi antar-permukaan.
enum WidgetTheme {
    static let paper = Color(red: 250 / 255, green: 250 / 255, blue: 250 / 255)
    static let muted = Color(red: 163 / 255, green: 163 / 255, blue: 163 / 255)
    static let faint = Color(red: 115 / 255, green: 115 / 255, blue: 115 / 255)
    static let ink = Color(red: 10 / 255, green: 10 / 255, blue: 10 / 255)
    static let accent = Color(red: 74 / 255, green: 222 / 255, blue: 128 / 255)
    static let hairline = Color.white.opacity(0.1)
    static let circle = Color.white.opacity(0.07)
    static let circleActive = accent.opacity(0.18)

    static let surface = LinearGradient(
        colors: [
            Color(red: 38 / 255, green: 41 / 255, blue: 43 / 255),
            Color(red: 13 / 255, green: 15 / 255, blue: 16 / 255),
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    static let sheen = LinearGradient(
        colors: [Color.white.opacity(0.06), Color.white.opacity(0)],
        startPoint: .top,
        endPoint: .bottom
    )
}
