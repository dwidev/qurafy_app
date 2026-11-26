import SwiftUI
import WidgetKit

struct DailyVerseItem: Codable {
    let reference: String
    let arabic: String
    let translation: String
}

struct DailyVerseSnapshot: Codable {
    let verses: [DailyVerseItem]
}

enum DailyVerseStore {
    static let suite = "group.app.qurafy.quran"
    static let key = "qurafy_widget_daily_verse"

    static func snapshot() -> DailyVerseSnapshot? {
        guard let raw = UserDefaults(suiteName: suite)?.string(forKey: key),
              let data = raw.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(DailyVerseSnapshot.self, from: data)
    }
}

private func dailyVerse(_ verses: [DailyVerseItem], at date: Date) -> DailyVerseItem? {
    guard !verses.isEmpty else { return nil }
    let day = Calendar.current.ordinality(of: .day, in: .year, for: date) ?? 1
    return verses[(day - 1) % verses.count]
}

struct DailyVerseEntry: TimelineEntry {
    let date: Date
    let verse: DailyVerseItem?
}

struct DailyVerseProvider: TimelineProvider {
    func placeholder(in context: Context) -> DailyVerseEntry {
        DailyVerseEntry(date: Date(), verse: DailyVerseSample.verse)
    }

    func getSnapshot(in context: Context, completion: @escaping (DailyVerseEntry) -> Void) {
        completion(
            DailyVerseEntry(
                date: Date(),
                verse: DailyVerseStore.snapshot().flatMap { dailyVerse($0.verses, at: Date()) }
            )
        )
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DailyVerseEntry>) -> Void) {
        let now = Date()
        guard let verses = DailyVerseStore.snapshot()?.verses, !verses.isEmpty else {
            completion(
                Timeline(
                    entries: [DailyVerseEntry(date: now, verse: nil)],
                    policy: .after(now.addingTimeInterval(3600))
                )
            )
            return
        }

        let calendar = Calendar.current
        var entries: [DailyVerseEntry] = []
        for offset in 0..<7 {
            guard let day = calendar.date(
                byAdding: .day,
                value: offset,
                to: calendar.startOfDay(for: now)
            ) else { continue }
            let date = offset == 0 ? now : day
            entries.append(DailyVerseEntry(date: date, verse: dailyVerse(verses, at: date)))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

/// Varian "Ringkas": referensi di atas, teks Arab rata kanan, terjemahan
/// multi-baris di bawah. Vibrancy sistem, tanpa warna atau latar sendiri.
struct DailyVerseWidgetView: View {
    let entry: DailyVerseEntry

    var body: some View {
        if let verse = entry.verse {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Image(systemName: "book.closed")
                        .font(.system(size: 9, weight: .medium))
                    Text(verse.reference)
                        .font(.system(size: 9, weight: .semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 4)
                    QurafyBrandBadge(size: 11)
                }
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(verse.arabic)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(.primary)
                    .environment(\.layoutDirection, .rightToLeft)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .lineLimit(2)
                    .minimumScaleFactor(0.7)

                Text(verse.translation)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(3)
                    .minimumScaleFactor(0.8)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            emptyState
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 2) {
            Label("Ayat harian", systemImage: "book.closed")
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(.secondary)
            Text("Buka Qurafy sekali untuk menyiapkan pengingat ini.")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.primary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Varian "Fokus": komposisi tengah tanpa header, referensi kecil di bawah.
/// Terjemahan tetap multi-baris supaya tidak terpotong.
struct DailyVerseFocusView: View {
    let entry: DailyVerseEntry

    var body: some View {
        if let verse = entry.verse {
            ZStack(alignment: .topTrailing) {
                VStack(spacing: 3) {
                    Text(verse.arabic)
                        .font(.system(size: 15, weight: .regular))
                        .foregroundStyle(.primary)
                        .environment(\.layoutDirection, .rightToLeft)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)

                    Text(verse.translation)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .lineLimit(3)
                        .minimumScaleFactor(0.8)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(verse.reference)
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity, alignment: .center)

                QurafyBrandBadge(size: 11)
            }
        } else {
            VStack(spacing: 2) {
                Image(systemName: "book.closed")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.secondary)
                Text("Ayat harian belum siap")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity, alignment: .center)
        }
    }
}

enum DailyVerseSample {
    static let verse = DailyVerseItem(
        reference: "QS. Ar-Ra‘d 13:28",
        arabic: "اَلَا بِذِكْرِ اللّٰهِ تَطْمَئِنُّ الْقُلُوْبُ",
        translation: "Ingatlah, hanya dengan mengingat Allah hati menjadi tenang."
    )
}

struct QurafyDailyVerseWidget: Widget {
    static let kind = "QurafyDailyVerseWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: QurafyDailyVerseWidget.kind, provider: DailyVerseProvider()) { entry in
            DailyVerseWidgetView(entry: entry)
                .qfWidgetContainer()
        }
        .configurationDisplayName("Ayat Harian · Ringkas")
        .description("Satu ayat pendek setiap hari di layar kunci sebagai pengingat.")
        .supportedFamilies([.accessoryRectangular])
    }
}

struct QurafyDailyVerseFocusWidget: Widget {
    static let kind = "QurafyDailyVerseFocusWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: QurafyDailyVerseFocusWidget.kind, provider: DailyVerseProvider()) { entry in
            DailyVerseFocusView(entry: entry)
                .qfWidgetContainer()
        }
        .configurationDisplayName("Ayat Harian · Fokus")
        .description("Ayat harian dengan komposisi tengah dan referensi kecil di bawah.")
        .supportedFamilies([.accessoryRectangular])
    }
}
