import SwiftUI
import WidgetKit

/// Snapshot grup Khatam Bareng: nama, progres kolektif, dan inisial anggota
/// untuk bulatan avatar. Foto asli tidak dipakai karena WidgetKit tidak bisa
/// mengunduh gambar saat merender.
struct KhatamGroupSnapshot: Codable {
    let name: String
    let mode: String
    let memberCount: Int
    let percent: Int
    let daysRemaining: Int
    let isStarted: Bool
    let isComplete: Bool
    let members: [String]

    var avatarTotal: Int { max(memberCount, members.count) }
}

enum KhatamGroupStore {
    static let suite = "group.app.qurafy.quran"
    static let key = "qurafy_widget_khatam_group"

    static func snapshot() -> KhatamGroupSnapshot? {
        guard let raw = UserDefaults(suiteName: suite)?.string(forKey: key),
              let data = raw.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(KhatamGroupSnapshot.self, from: data)
    }
}

struct KhatamGroupEntry: TimelineEntry {
    let date: Date
    let snapshot: KhatamGroupSnapshot?
}

struct KhatamGroupProvider: TimelineProvider {
    func placeholder(in context: Context) -> KhatamGroupEntry {
        KhatamGroupEntry(date: Date(), snapshot: KhatamGroupSample.snapshot)
    }

    func getSnapshot(in context: Context, completion: @escaping (KhatamGroupEntry) -> Void) {
        completion(KhatamGroupEntry(date: Date(), snapshot: KhatamGroupStore.snapshot()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<KhatamGroupEntry>) -> Void) {
        let now = Date()
        let entry = KhatamGroupEntry(date: now, snapshot: KhatamGroupStore.snapshot())
        completion(Timeline(entries: [entry], policy: .after(now.addingTimeInterval(1800))))
    }
}

private struct KhatamGroupMargins: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            content.padding(-2)
        } else {
            content.padding(14)
        }
    }
}

private struct KhatamGroupSurface: ViewModifier {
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
    func khatamGroupMargins() -> some View { modifier(KhatamGroupMargins()) }
    func khatamGroupSurface() -> some View { modifier(KhatamGroupSurface()) }
}

/// Satu bulatan avatar berisi inisial anggota. Ring gelap memisahkannya dari
/// bulatan di belakang saat ditumpuk.
private struct GroupAvatarCircle: View {
    let initials: String
    let size: CGFloat

    var body: some View {
        Text(initials)
            .font(.system(size: size * 0.38, weight: .semibold))
            .foregroundColor(WidgetTheme.paper.opacity(0.9))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(width: size, height: size)
            .background(Circle().fill(WidgetTheme.circleSolid))
            .overlay(Circle().stroke(WidgetTheme.ink, lineWidth: 1.5))
    }
}

/// Bulatan netral `+N` untuk anggota yang tidak ikut tampil.
private struct GroupMoreCircle: View {
    let count: Int
    let size: CGFloat

    var body: some View {
        Text("+\(count)")
            .font(.system(size: size * 0.32, weight: .bold))
            .foregroundColor(WidgetTheme.muted)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .frame(width: size, height: size)
            .background(Circle().fill(WidgetTheme.circleSolid))
            .overlay(Circle().stroke(WidgetTheme.ink, lineWidth: 1.5))
    }
}

/// Tumpukan avatar anggota, maksimal empat bulatan. Bila anggota lebih dari
/// empat, bulatan `+N` menyusul sebagai penutup tumpukan.
private struct GroupAvatarRow: View {
    let members: [String]
    let total: Int
    let size: CGFloat

    var body: some View {
        let visible = Array(members.prefix(4))
        let remaining = max(total - visible.count, 0)

        HStack(spacing: -size * 0.16) {
            ForEach(Array(visible.enumerated()), id: \.offset) { _, initials in
                GroupAvatarCircle(initials: initials, size: size)
            }
            if remaining > 0 {
                GroupMoreCircle(count: remaining, size: size)
            }
        }
        .fixedSize(horizontal: true, vertical: false)
    }
}

struct KhatamGroupWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: KhatamGroupEntry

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
        .khatamGroupMargins()
        .khatamGroupSurface()
    }

    private func medium(_ snapshot: KhatamGroupSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 7) {
                Image(systemName: "person.2")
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

            if snapshot.isStarted {
                HStack(spacing: 8) {
                    progress(snapshot.percent)
                    Text("\(snapshot.percent)%")
                        .font(.system(size: WidgetType.body, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(WidgetTheme.paper)
                }
                .padding(.top, 4)
            } else {
                Text("Menunggu dimulai")
                    .font(.system(size: WidgetType.body, weight: .medium))
                    .foregroundColor(WidgetTheme.paper.opacity(0.9))
                    .padding(.top, 4)
            }

            Spacer(minLength: 6)

            GroupAvatarRow(
                members: snapshot.members,
                total: snapshot.avatarTotal,
                size: 24
            )
        }
    }

    private func small(_ snapshot: KhatamGroupSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 5) {
                Image(systemName: "person.2")
                    .font(.system(size: WidgetType.label, weight: .medium))
                    .foregroundColor(WidgetTheme.accent)
                Text("Grup")
                    .font(.system(size: WidgetType.micro, weight: .medium))
                    .foregroundColor(WidgetTheme.muted)
                Spacer(minLength: 0)
                if snapshot.isComplete {
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: WidgetType.label, weight: .semibold))
                        .foregroundColor(WidgetTheme.accent)
                }
            }

            Spacer(minLength: 4)

            if snapshot.isStarted {
                Text("\(snapshot.percent)%")
                    .font(.system(size: WidgetType.hero, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(WidgetTheme.paper)
                    .minimumScaleFactor(0.8)
                    .lineLimit(1)
            } else {
                Text("Menunggu")
                    .font(.system(size: WidgetType.numericLarge, weight: .semibold))
                    .foregroundColor(WidgetTheme.paper)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }

            Text(snapshot.name)
                .font(.system(size: WidgetType.body, weight: .semibold))
                .foregroundColor(WidgetTheme.paper.opacity(0.9))
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .padding(.top, 1)

            Spacer(minLength: 4)

            if snapshot.isStarted {
                progress(snapshot.percent)
            }

            Spacer(minLength: 5)

            GroupAvatarRow(
                members: snapshot.members,
                total: snapshot.avatarTotal,
                size: 20
            )

            Text("\(snapshot.avatarTotal) anggota")
                .font(.system(size: WidgetType.micro, weight: .medium))
                .foregroundColor(WidgetTheme.muted)
                .lineLimit(1)
                .padding(.top, 4)
        }
    }

    private func metaLine(_ snapshot: KhatamGroupSnapshot) -> String {
        "\(snapshot.avatarTotal) anggota · \(snapshot.mode)"
    }

    @ViewBuilder
    private func status(_ snapshot: KhatamGroupSnapshot) -> some View {
        if snapshot.isComplete {
            HStack(spacing: 3) {
                Image(systemName: "checkmark.circle")
                    .font(.system(size: WidgetType.micro, weight: .semibold))
                Text("Tuntas")
                    .font(.system(size: WidgetType.micro, weight: .semibold))
            }
            .foregroundColor(WidgetTheme.accent)
        } else if !snapshot.isStarted {
            Text("Belum mulai")
                .font(.system(size: WidgetType.micro, weight: .medium))
                .foregroundColor(WidgetTheme.muted)
        } else {
            Text("Sisa \(snapshot.daysRemaining) hari")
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
                Image(systemName: "person.2")
                    .font(.system(size: WidgetType.label, weight: .medium))
                    .foregroundColor(WidgetTheme.accent)
                Text("Khatam Bareng")
                    .font(.system(size: WidgetType.micro, weight: .medium))
                    .foregroundColor(WidgetTheme.muted)
            }
            Spacer(minLength: 0)
            Text("Belum ikut grup.")
                .font(.system(size: WidgetType.body, weight: .medium))
                .foregroundColor(WidgetTheme.paper)
            Text("Buat atau gabung grup Khatam Bareng di Qurafy.")
                .font(.system(size: WidgetType.label))
                .foregroundColor(WidgetTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

enum KhatamGroupSample {
    static let snapshot = KhatamGroupSnapshot(
        name: "Khatam Keluarga",
        mode: "Estafet",
        memberCount: 6,
        percent: 42,
        daysRemaining: 18,
        isStarted: true,
        isComplete: false,
        members: ["AR", "SN", "MF", "DA"]
    )
}

struct QurafyKhatamGroupWidget: Widget {
    static let kind = "QurafyKhatamGroupWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: QurafyKhatamGroupWidget.kind, provider: KhatamGroupProvider()) { entry in
            KhatamGroupWidgetView(entry: entry)
        }
        .configurationDisplayName("Khatam Bareng")
        .description("Progres grup, anggota, dan sisa hari menuju target.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
