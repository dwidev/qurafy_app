import SwiftUI

/// Skala ukuran teks bersama untuk semua widget. Ukuran mengikuti peran, bukan
/// widget tertentu, supaya prayer dan khatam terbaca sebagai satu keluarga.
enum WidgetType {
    /// Angka fokal: jam sholat, persen khatam.
    static let hero: CGFloat = 36
    /// Angka besar pendukung: jam pada header jadwal.
    static let numericLarge: CGFloat = 22
    /// Judul plan dan nama sholat aktif.
    static let title: CGFloat = 20
    /// Nama surah dalam aksara Arab.
    static let arabic: CGFloat = 18
    /// Baris utama: rentang bacaan, nama waktu.
    static let body: CGFloat = 13
    /// Meta sekunder: sisa hari, tanggal, streak.
    static let label: CGFloat = 11.5
    /// Label terkecil: ayat, status, kota.
    static let micro: CGFloat = 10
}
