import SwiftUI
import WidgetKit

/// Widget Khatam memakai identitas kartu target: permukaan gelap, satu aksen
/// hijau, ikon mushaf, dan teks Arab sebagai penanda bacaan. Tanpa ornamen latar.
struct KhatamUpcoming: Codable {
    let day: Int
    let startSurah: String
    let startSurahArabic: String
    let startVerse: Int
    let endSurah: String
    let endSurahArabic: String
    let endVerse: Int
}

struct KhatamSnapshot: Codable {
    let name: String
    let day: Int
    let totalDays: Int
    let percent: Int
    let daysRemaining: Int
    let streak: Int
    let todayStartSurah: String
    let todayStartSurahArabic: String
    let todayStartVerse: Int
    let todayEndSurah: String
    let todayEndSurahArabic: String
    let todayEndVerse: Int
    let todayCompleted: Bool
    let isPaused: Bool
    let nextSchedules: [KhatamUpcoming]
}

enum KhatamStore {
    static let suite = "group.app.qurafy.quran"
    static let key = "qurafy_widget_khatam"

    static func snapshot() -> KhatamSnapshot? {
        guard let raw = UserDefaults(suiteName: suite)?.string(forKey: key),
              let data = raw.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(KhatamSnapshot.self, from: data)
    }
}

struct KhatamEntry: TimelineEntry {
    let date: Date
    let snapshot: KhatamSnapshot?
}

struct KhatamProvider: TimelineProvider {
    func placeholder(in context: Context) -> KhatamEntry {
        KhatamEntry(date: Date(), snapshot: KhatamSample.snapshot)
    }

    func getSnapshot(in context: Context, completion: @escaping (KhatamEntry) -> Void) {
        completion(KhatamEntry(date: Date(), snapshot: KhatamStore.snapshot()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<KhatamEntry>) -> Void) {
        let now = Date()
        let entry = KhatamEntry(date: now, snapshot: KhatamStore.snapshot())
        completion(Timeline(entries: [entry], policy: .after(now.addingTimeInterval(1800))))
    }
}

private struct KhatamRange {
    let startSurah: String
    let startSurahArabic: String
    let startVerse: Int
    let endSurah: String
    let endSurahArabic: String
    let endVerse: Int
}

private struct KhatamMargins: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            content.padding(-2)
        } else {
            content.padding(14)
        }
    }
}

private struct KhatamSurface: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            content.containerBackground(for: .widget) {
                ZStack {
                    WidgetTheme.surface
                    WidgetTheme.sheen
                }
            }
        } else {
            content.background(
                ZStack {
                    WidgetTheme.surface
                    WidgetTheme.sheen
                }
            )
        }
    }
}

private extension View {
    func khatamMargins() -> some View { modifier(KhatamMargins()) }
    func khatamSurface() -> some View { modifier(KhatamSurface()) }
}

struct KhatamWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: KhatamEntry

    var body: some View {
        Group {
            if let snapshot = entry.snapshot {
                if family == .systemSmall {
                    small(snapshot)
                } else {
                    medium(snapshot)
                }
            } else {
                emptyState
            }
        }
        .khatamMargins()
        .khatamSurface()
    }

    private func medium(_ snapshot: KhatamSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 7) {
                Image(systemName: "book")
                    .font(.system(size: WidgetType.body, weight: .medium))
                    .foregroundColor(WidgetTheme.accent)
                Text(snapshot.name)
                    .font(.system(size: WidgetType.title, weight: .semibold))
                    .foregroundColor(WidgetTheme.paper)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 8)
                status(snapshot)
            }

            Spacer(minLength: 6)

            Text(metaLine(snapshot))
                .font(.system(size: WidgetType.label, weight: .medium))
                .foregroundColor(WidgetTheme.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            HStack(spacing: 8) {
                progress(snapshot.percent)
                Text("\(snapshot.percent)%")
                    .font(.system(size: WidgetType.body, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(WidgetTheme.paper)
            }
            .padding(.top, 4)

            Spacer(minLength: 4)

            Text(scheduleLabel(snapshot))
                .font(.system(size: WidgetType.label, weight: .medium))
                .foregroundColor(WidgetTheme.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            targetBlock(currentRange(snapshot))
                .padding(.top, 3)
        }
    }

    private func small(_ snapshot: KhatamSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 5) {
                Image(systemName: "book")
                    .font(.system(size: WidgetType.label, weight: .medium))
                    .foregroundColor(WidgetTheme.accent)
                Text("Khatam")
                    .font(.system(size: WidgetType.micro, weight: .medium))
                    .foregroundColor(WidgetTheme.muted)
                Spacer(minLength: 0)
                if snapshot.todayCompleted {
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: WidgetType.label, weight: .semibold))
                        .foregroundColor(WidgetTheme.accent)
                }
            }

            Spacer(minLength: 4)

            Text("\(snapshot.percent)%")
                .font(.system(size: WidgetType.hero, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(WidgetTheme.paper)
                .minimumScaleFactor(0.8)
                .lineLimit(1)

            Text(snapshot.name)
                .font(.system(size: WidgetType.body, weight: .semibold))
                .foregroundColor(WidgetTheme.paper.opacity(0.9))
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .padding(.top, 1)

            Spacer(minLength: 4)

            progress(snapshot.percent)

            Text(smallMeta(snapshot))
                .font(.system(size: WidgetType.micro, weight: .medium))
                .foregroundColor(WidgetTheme.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.top, 5)
        }
    }

    private func scheduleLabel(_ snapshot: KhatamSnapshot) -> String {
        if snapshot.todayCompleted, let tomorrow = snapshot.nextSchedules.first {
            return "Jadwal hari esok · Hari \(tomorrow.day)"
        }
        return "Jadwal hari ini"
    }

    private func currentRange(_ snapshot: KhatamSnapshot) -> KhatamRange {
        if snapshot.todayCompleted, let tomorrow = snapshot.nextSchedules.first {
            return KhatamRange(
                startSurah: tomorrow.startSurah,
                startSurahArabic: tomorrow.startSurahArabic,
                startVerse: tomorrow.startVerse,
                endSurah: tomorrow.endSurah,
                endSurahArabic: tomorrow.endSurahArabic,
                endVerse: tomorrow.endVerse
            )
        }
        return KhatamRange(
            startSurah: snapshot.todayStartSurah,
            startSurahArabic: snapshot.todayStartSurahArabic,
            startVerse: snapshot.todayStartVerse,
            endSurah: snapshot.todayEndSurah,
            endSurahArabic: snapshot.todayEndSurahArabic,
            endVerse: snapshot.todayEndVerse
        )
    }

    private func targetBlock(_ range: KhatamRange) -> some View {
        HStack(alignment: .center, spacing: 10) {
            rangeSide(
                arabic: range.startSurahArabic,
                surah: range.startSurah,
                verse: range.startVerse,
                leading: true
            )

            Image(systemName: "arrow.right")
                .font(.system(size: WidgetType.micro, weight: .semibold))
                .foregroundColor(WidgetTheme.muted)

            rangeSide(
                arabic: range.endSurahArabic,
                surah: range.endSurah,
                verse: range.endVerse,
                leading: false
            )
        }
        .frame(maxWidth: .infinity)
    }

    private func rangeSide(
        arabic: String,
        surah: String,
        verse: Int,
        leading: Bool
    ) -> some View {
        VStack(
            alignment: leading ? .leading : .trailing,
            spacing: 1
        ) {
            if !arabic.isEmpty {
                Text(arabic)
                    .font(.system(size: WidgetType.arabic, weight: .regular))
                    .foregroundColor(WidgetTheme.paper.opacity(0.95))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Text(surah.isEmpty ? "—" : surah)
                .font(.system(size: WidgetType.body, weight: .semibold))
                .foregroundColor(WidgetTheme.paper)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Text(verse > 0 ? "Ayat \(verse)" : " ")
                .font(.system(size: WidgetType.micro, weight: .regular))
                .foregroundColor(WidgetTheme.muted)
        }
        .frame(
            maxWidth: .infinity,
            alignment: leading ? .leading : .trailing
        )
    }

    private func metaLine(_ snapshot: KhatamSnapshot) -> String {
        var parts = ["Hari \(snapshot.day)/\(snapshot.totalDays)"]
        parts.append("Sisa \(snapshot.daysRemaining) hari")
        if snapshot.streak > 0 {
            parts.append("\(snapshot.streak) hari beruntun")
        }
        return parts.joined(separator: " · ")
    }

    private func smallMeta(_ snapshot: KhatamSnapshot) -> String {
        var parts = ["Hari \(snapshot.day)/\(snapshot.totalDays)"]
        if snapshot.streak > 0 {
            parts.append("\(snapshot.streak) hari")
        }
        if snapshot.isPaused {
            parts.append("Dijeda")
        }
        return parts.joined(separator: " · ")
    }

    @ViewBuilder
    private func status(_ snapshot: KhatamSnapshot) -> some View {
        if snapshot.todayCompleted {
            HStack(spacing: 3) {
                Image(systemName: "checkmark.circle")
                    .font(.system(size: WidgetType.micro, weight: .semibold))
                Text("Selesai")
                    .font(.system(size: WidgetType.micro, weight: .semibold))
            }
            .foregroundColor(WidgetTheme.accent)
        } else if snapshot.isPaused {
            Text("Dijeda")
                .font(.system(size: WidgetType.micro, weight: .medium))
                .foregroundColor(WidgetTheme.muted)
        } else {
            Text("Belum selesai")
                .font(.system(size: WidgetType.micro, weight: .medium))
                .foregroundColor(WidgetTheme.muted)
        }
    }

    private func progress(_ percent: Int) -> some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(WidgetTheme.hairline)
                Capsule()
                    .fill(WidgetTheme.accent)
                    .frame(
                        width: max(
                            3,
                            geometry.size.width * min(max(Double(percent) / 100, 0), 1)
                        )
                    )
            }
        }
        .frame(height: 4)
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: "book")
                    .font(.system(size: WidgetType.label, weight: .medium))
                    .foregroundColor(WidgetTheme.accent)
                Text("Khatam")
                    .font(.system(size: WidgetType.micro, weight: .medium))
                    .foregroundColor(WidgetTheme.muted)
            }
            Spacer(minLength: 0)
            Text("Belum ada rencana khatam.")
                .font(.system(size: WidgetType.body, weight: .medium))
                .foregroundColor(WidgetTheme.paper)
            Text("Buat rencana di Qurafy untuk melihat progresmu di sini.")
                .font(.system(size: WidgetType.label))
                .foregroundColor(WidgetTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

enum KhatamSample {
    static let snapshot = KhatamSnapshot(
        name: "Khatam ke 3 - 2026",
        day: 3,
        totalDays: 121,
        percent: 9,
        daysRemaining: 109,
        streak: 3,
        todayStartSurah: "An-Nisa",
        todayStartSurahArabic: "النساء",
        todayStartVerse: 80,
        todayEndSurah: "An-Nisa",
        todayEndSurahArabic: "النساء",
        todayEndVerse: 131,
        todayCompleted: true,
        isPaused: false,
        nextSchedules: [
            KhatamUpcoming(
                day: 4,
                startSurah: "An-Nisa",
                startSurahArabic: "النساء",
                startVerse: 131,
                endSurah: "Al-Ma'idah",
                endSurahArabic: "المائدة",
                endVerse: 7
            ),
        ]
    )
}

struct QurafyKhatamWidget: Widget {
    static let kind = "QurafyKhatamWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: QurafyKhatamWidget.kind, provider: KhatamProvider()) { entry in
            KhatamWidgetView(entry: entry)
        }
        .configurationDisplayName("Khatam Plan")
        .description("Progres rencana khatam dan jadwal bacaan hari ini atau besok.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
