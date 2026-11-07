import SwiftUI
import WidgetKit

/// Widget Khatam memakai identitas kartu target: permukaan gelap, satu aksen
/// hijau, dan ikon mushaf sebagai penanda — bukan ornamen dekoratif.
struct KhatamUpcoming: Codable {
    let day: Int
    let range: String
}

struct KhatamSnapshot: Codable {
    let name: String
    let day: Int
    let totalDays: Int
    let percent: Int
    let daysRemaining: Int
    let todayRange: String
    let todayCompleted: Bool
    let isPaused: Bool
    let nextSchedules: [KhatamUpcoming]
}

enum KhatamStore {
    static let suite = "group.id.qurafy.app"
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
        ZStack(alignment: .topTrailing) {
            Image(systemName: "book.closed")
                .font(.system(size: 190, weight: .ultraLight))
                .foregroundColor(.white.opacity(0.045))
                .offset(x: 52, y: 16)
                .allowsHitTesting(false)

            VStack(alignment: .leading, spacing: 0) {
                header(snapshot)

                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("Target hari ini")
                        .font(.system(size: 9.5, weight: .medium))
                        .foregroundColor(WidgetTheme.muted)
                    Spacer(minLength: 6)
                    status(snapshot)
                }
                .padding(.top, 4)

                Text(snapshot.todayRange.isEmpty ? "—" : snapshot.todayRange)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundColor(WidgetTheme.paper.opacity(0.9))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.top, 1)

                HStack(alignment: .lastTextBaseline, spacing: 8) {
                    Text("\(snapshot.percent)%")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(WidgetTheme.accent)
                    Spacer(minLength: 8)
                    Text("Sisa \(snapshot.daysRemaining) hari")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundColor(WidgetTheme.muted)
                }
                .padding(.top, 3)

                progress(snapshot.percent)
                    .padding(.top, 3)

                if !snapshot.nextSchedules.isEmpty {
                    Text("Berikutnya")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundColor(WidgetTheme.muted)
                        .padding(.top, 3)

                    ForEach(Array(snapshot.nextSchedules.prefix(2).enumerated()), id: \.offset) { _, item in
                        HStack(spacing: 6) {
                            Text("Hari \(item.day)")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(WidgetTheme.muted)
                                .frame(width: 52, alignment: .leading)
                            Text(item.range)
                                .font(.system(size: 10))
                                .foregroundColor(WidgetTheme.paper.opacity(0.85))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Spacer(minLength: 0)
                        }
                        .padding(.top, 1)
                    }
                }

                Spacer(minLength: 0)
            }
        }
    }

    private func small(_ snapshot: KhatamSnapshot) -> some View {
        ZStack(alignment: .bottomTrailing) {
            Image(systemName: "book.closed")
                .font(.system(size: 130, weight: .ultraLight))
                .foregroundColor(.white.opacity(0.045))
                .offset(x: 34, y: 26)
                .allowsHitTesting(false)

            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 5) {
                    Image(systemName: "book.closed")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(WidgetTheme.accent)
                    Text("Khatam")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(WidgetTheme.muted)
                    Spacer(minLength: 0)
                    if snapshot.todayCompleted {
                        Image(systemName: "checkmark.circle")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(WidgetTheme.accent)
                    }
                }

                Spacer(minLength: 4)

                Text("\(snapshot.percent)%")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(WidgetTheme.accent)
                    .minimumScaleFactor(0.8)
                    .lineLimit(1)

                Text(snapshot.name)
                    .font(.system(size: 12, weight: .medium, design: .serif))
                    .foregroundColor(WidgetTheme.paper.opacity(0.9))
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .padding(.top, 1)

                Spacer(minLength: 4)

                progress(snapshot.percent)

                HStack(spacing: 4) {
                    Text("Hari \(snapshot.day)/\(snapshot.totalDays)")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(WidgetTheme.muted)
                    Spacer(minLength: 0)
                    if snapshot.isPaused {
                        Text("Dijeda")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundColor(WidgetTheme.muted)
                    }
                }
                .padding(.top, 5)
            }
        }
    }

    private func header(_ snapshot: KhatamSnapshot) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 7) {
            Image(systemName: "book.closed")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(WidgetTheme.accent)
            Text(snapshot.name)
                .font(.system(size: 14, weight: .semibold, design: .serif))
                .foregroundColor(WidgetTheme.paper)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Spacer(minLength: 8)
            Text("Hari \(snapshot.day)/\(snapshot.totalDays)")
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(WidgetTheme.muted)
                .lineLimit(1)
        }
    }

    @ViewBuilder
    private func status(_ snapshot: KhatamSnapshot) -> some View {
        if snapshot.todayCompleted {
            HStack(spacing: 3) {
                Image(systemName: "checkmark.circle")
                    .font(.system(size: 9.5, weight: .semibold))
                Text("Selesai")
                    .font(.system(size: 9.5, weight: .semibold))
            }
            .foregroundColor(WidgetTheme.accent)
        } else if snapshot.isPaused {
            Text("Dijeda")
                .font(.system(size: 9.5, weight: .medium))
                .foregroundColor(WidgetTheme.muted)
        } else {
            Text("Belum selesai")
                .font(.system(size: 9.5, weight: .medium))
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
                Image(systemName: "book.closed")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(WidgetTheme.accent)
                Text("Khatam")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(WidgetTheme.muted)
            }
            Spacer(minLength: 0)
            Text("Belum ada rencana khatam.")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(WidgetTheme.paper)
            Text("Buat rencana di Qurafy untuk melihat progresmu di sini.")
                .font(.system(size: 11))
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
        day: 12,
        totalDays: 121,
        percent: 9,
        daysRemaining: 109,
        todayRange: "An-Nisa 80 → 131",
        todayCompleted: false,
        isPaused: false,
        nextSchedules: [
            KhatamUpcoming(day: 13, range: "An-Nisa 131 → 160"),
            KhatamUpcoming(day: 14, range: "An-Nisa 160 → 176"),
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
        .description("Progres rencana khatam, target hari ini, dan jadwal berikutnya.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
