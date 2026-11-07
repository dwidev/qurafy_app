import SwiftUI
import WidgetKit

// Widget Khatam memakai identitas kartu target: permukaan gelap, satu aksen
// hijau, ornamen geometri samar. Mengikuti `docs/design-system.md` §9.5.
private enum Kf {
    static let paper = Color(red: 250 / 255, green: 250 / 255, blue: 250 / 255)
    static let muted = Color(red: 163 / 255, green: 163 / 255, blue: 163 / 255)
    static let accent = Color(red: 74 / 255, green: 222 / 255, blue: 128 / 255)
    static let hairline = Color.white.opacity(0.1)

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

/// Bintang delapan sudut — motif geometri Islam yang dipakai sebagai ornamen
/// samar, bukan hiasan penuh.
struct RubaElHizbShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        let inner = outer * 0.58
        let points = 8

        for index in 0..<(points * 2) {
            let angle = Double(index) * .pi / Double(points) - .pi / 2
            let radius = index.isMultiple(of: 2) ? outer : inner
            let point = CGPoint(
                x: center.x + cos(angle) * radius,
                y: center.y + sin(angle) * radius
            )
            if index == 0 {
                path.move(to: point)
            } else {
                path.addLine(to: point)
            }
        }
        path.closeSubpath()
        return path
    }
}

struct KhatamSnapshot: Codable {
    let name: String
    let day: Int
    let totalDays: Int
    let percent: Int
    let daysRemaining: Int
    let range: String
    let isPaused: Bool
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
                    Kf.surface
                    Kf.sheen
                }
            }
        } else {
            content.background(
                ZStack {
                    Kf.surface
                    Kf.sheen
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
        ZStack(alignment: .trailing) {
            ornament(size: 190, opacity: 0.05)
                .offset(x: 58, y: 10)

            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    badge
                    Text(snapshot.name)
                        .font(.system(size: 15, weight: .semibold, design: .serif))
                        .foregroundColor(Kf.paper)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Spacer(minLength: 8)
                    Text("Hari \(snapshot.day)/\(snapshot.totalDays)")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundColor(Kf.muted)
                }

                if !snapshot.range.isEmpty {
                    Text(snapshot.range)
                        .font(.system(size: 12.5))
                        .foregroundColor(Kf.paper.opacity(0.82))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .padding(.top, 7)
                }

                Spacer(minLength: 8)

                HStack(alignment: .lastTextBaseline, spacing: 8) {
                    Text("\(snapshot.percent)%")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(Kf.accent)
                    if snapshot.isPaused {
                        Text("Dijeda")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(Kf.muted)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Color.white.opacity(0.08))
                            .clipShape(Capsule())
                    }
                    Spacer(minLength: 8)
                    Text("Sisa \(snapshot.daysRemaining) hari")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(Kf.muted)
                }

                progress(snapshot.percent)
                    .padding(.top, 9)
            }
        }
    }

    private func small(_ snapshot: KhatamSnapshot) -> some View {
        ZStack(alignment: .bottomTrailing) {
            ornament(size: 132, opacity: 0.05)
                .offset(x: 34, y: 26)

            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 5) {
                    badge
                    Text("Khatam")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(Kf.muted)
                    Spacer(minLength: 0)
                    if snapshot.isPaused {
                        Text("Dijeda")
                            .font(.system(size: 9, weight: .medium))
                            .foregroundColor(Kf.muted)
                    }
                }

                Spacer(minLength: 4)

                Text("\(snapshot.percent)%")
                    .font(.system(size: 32, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(Kf.accent)
                    .minimumScaleFactor(0.8)
                    .lineLimit(1)

                Text(snapshot.name)
                    .font(.system(size: 12, weight: .medium, design: .serif))
                    .foregroundColor(Kf.paper.opacity(0.9))
                    .lineLimit(2)
                    .minimumScaleFactor(0.85)
                    .padding(.top, 1)

                Spacer(minLength: 4)

                progress(snapshot.percent)
                Text("Hari \(snapshot.day)/\(snapshot.totalDays)")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(Kf.muted)
                    .padding(.top, 6)
            }
        }
    }

    private var badge: some View {
        RubaElHizbShape()
            .stroke(Kf.accent, lineWidth: 1.4)
            .frame(width: 13, height: 13)
    }

    private func progress(_ percent: Int) -> some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(Kf.hairline)
                Capsule()
                    .fill(Kf.accent)
                    .frame(
                        width: max(
                            3,
                            geometry.size.width * min(max(Double(percent) / 100, 0), 1)
                        )
                    )
            }
        }
        .frame(height: 5)
    }

    private func ornament(size: CGFloat, opacity: Double) -> some View {
        RubaElHizbShape()
            .stroke(Color.white.opacity(opacity), lineWidth: 1)
            .frame(width: size, height: size)
            .allowsHitTesting(false)
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                badge
                Text("Khatam")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(Kf.muted)
            }
            Spacer(minLength: 0)
            Text("Belum ada rencana khatam.")
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(Kf.paper)
            Text("Buat rencana di Qurafy untuk melihat progresmu di sini.")
                .font(.system(size: 11))
                .foregroundColor(Kf.muted)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

enum KhatamSample {
    static let snapshot = KhatamSnapshot(
        name: "Khatam Ramadhan",
        day: 5,
        totalDays: 30,
        percent: 64,
        daysRemaining: 18,
        range: "Al-Baqarah 2:120 → 2:141",
        isPaused: false
    )
}

struct QurafyKhatamWidget: Widget {
    static let kind = "QurafyKhatamWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: QurafyKhatamWidget.kind, provider: KhatamProvider()) { entry in
            KhatamWidgetView(entry: entry)
        }
        .configurationDisplayName("Khatam Plan")
        .description("Progres rencana khatam, sisa hari, dan target bacaan hari ini.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
