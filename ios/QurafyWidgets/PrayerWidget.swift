import SwiftUI
import WidgetKit

struct PrayerDay: Codable {
    let date: String
    let subuh: String
    let terbit: String
    let dzuhur: String
    let ashar: String
    let maghrib: String
    let isya: String
}

struct PrayerSnapshot: Codable {
    let city: String
    let days: [PrayerDay]
}

enum PrayerKey: String, CaseIterable {
    case subuh = "Subuh"
    case dzuhur = "Dzuhur"
    case ashar = "Ashar"
    case maghrib = "Maghrib"
    case isya = "Isya"

    var symbol: String {
        switch self {
        case .subuh: return "sunrise"
        case .dzuhur: return "sun.max"
        case .ashar: return "sun.min"
        case .maghrib: return "sunset"
        case .isya: return "moon.stars"
        }
    }
}

struct PrayerMoment {
    let key: PrayerKey
    let date: Date
}

enum PrayerStore {
    static let suite = "group.app.qurafy.quran"
    static let key = "qurafy_widget_prayer"

    static func snapshot() -> PrayerSnapshot? {
        guard let raw = UserDefaults(suiteName: suite)?.string(forKey: key),
              let data = raw.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(PrayerSnapshot.self, from: data)
    }
}

private let qfDayFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.calendar = Calendar(identifier: .gregorian)
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = .current
    formatter.dateFormat = "yyyy-MM-dd"
    return formatter
}()

private let qfHourFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.calendar = Calendar(identifier: .gregorian)
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = .current
    formatter.dateFormat = "HH:mm"
    return formatter
}()

private func qfDate(for day: PrayerDay, hourMinute: String) -> Date? {
    guard let dayDate = qfDayFormatter.date(from: day.date),
          let time = qfHourFormatter.date(from: hourMinute) else { return nil }
    let calendar = Calendar.current
    return calendar.date(
        bySettingHour: calendar.component(.hour, from: time),
        minute: calendar.component(.minute, from: time),
        second: 0,
        of: dayDate
    )
}

private func qfMoments(from snapshot: PrayerSnapshot) -> [PrayerMoment] {
    var result: [PrayerMoment] = []
    for day in snapshot.days {
        for key in PrayerKey.allCases {
            if let date = qfDate(for: day, hourMinute: day.time(for: key)) {
                result.append(PrayerMoment(key: key, date: date))
            }
        }
    }
    return result.sorted { $0.date < $1.date }
}

extension PrayerDay {
    func time(for key: PrayerKey) -> String {
        switch key {
        case .subuh: return subuh
        case .dzuhur: return dzuhur
        case .ashar: return ashar
        case .maghrib: return maghrib
        case .isya: return isya
        }
    }
}

struct PrayerEntry: TimelineEntry {
    let date: Date
    let day: PrayerDay?
    let active: PrayerKey?
    let nextKey: PrayerKey?
    let nextTime: String?
    let progress: Double
    let city: String
}

private func qfEmptyEntry(at date: Date) -> PrayerEntry {
    PrayerEntry(
        date: date,
        day: nil,
        active: nil,
        nextKey: nil,
        nextTime: nil,
        progress: 0,
        city: ""
    )
}

struct PrayerProvider: TimelineProvider {
    func placeholder(in context: Context) -> PrayerEntry {
        PrayerEntry(
            date: Date(),
            day: PrayerSample.day,
            active: .maghrib,
            nextKey: .isya,
            nextTime: "19:02",
            progress: 0.42,
            city: "Jakarta, ID"
        )
    }

    func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> Void) {
        completion(makeEntry(at: Date(), snapshot: PrayerStore.snapshot()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> Void) {
        let now = Date()
        guard let snapshot = PrayerStore.snapshot() else {
            completion(Timeline(entries: [qfEmptyEntry(at: now)], policy: .after(now.addingTimeInterval(3600))))
            return
        }

        let moments = qfMoments(from: snapshot)
        var entries = [makeEntry(at: now, snapshot: snapshot, moments: moments)]
        for moment in moments where moment.date > now {
            entries.append(makeEntry(at: moment.date, snapshot: snapshot, moments: moments))
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }

    private func makeEntry(
        at date: Date,
        snapshot: PrayerSnapshot?,
        moments: [PrayerMoment]? = nil
    ) -> PrayerEntry {
        guard let snapshot = snapshot else { return qfEmptyEntry(at: date) }

        let all = moments ?? qfMoments(from: snapshot)
        let activeMoment = all.last(where: { $0.date <= date })
        let nextMoment = all.first(where: { $0.date > date })
        let dayKey = qfDayFormatter.string(from: date)
        let day = snapshot.days.first(where: { $0.date == dayKey })

        var progress = 0.0
        if let start = activeMoment?.date, let end = nextMoment?.date, end > start {
            progress = date.timeIntervalSince(start) / end.timeIntervalSince(start)
            progress = min(max(progress, 0), 1)
        }

        return PrayerEntry(
            date: date,
            day: day,
            active: activeMoment?.key ?? all.first?.key,
            nextKey: nextMoment?.key,
            nextTime: nextMoment.map { qfHourFormatter.string(from: $0.date) },
            progress: progress,
            city: snapshot.city
        )
    }
}

/// iOS 17 memberi margin sistem ~16pt pada widget. Margin itu ditarik keluar
/// sedikit supaya isi lebih lega, sementara iOS 16 memakai padding manual yang
/// setara. Hasil akhir di kedua versi ~11pt.
///
/// shortcut: trik padding negatif dipakai karena `contentMarginsDisabled()`
/// baru ada di iOS 17 dan menaikkan target extension akan mematikan Live
/// Activity di iOS 16. Ganti ke `contentMarginsDisabled()` saat min iOS widget
/// sudah 17.
private struct QfWidgetMargins: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            content.padding(-2)
        } else {
            content.padding(14)
        }
    }
}

private extension View {
    func qfWidgetMargins() -> some View { modifier(QfWidgetMargins()) }

    func qfWidgetSurface(gradient: LinearGradient? = nil) -> some View {
        modifier(QfWidgetSurface(gradient: gradient))
    }
}

private struct QfWidgetSurface: ViewModifier {
    var gradient: LinearGradient? = nil

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            content.containerBackground(for: .widget) {
                ZStack {
                    gradient ?? WidgetTheme.surface
                    WidgetTheme.sheen
                }
            }
        } else {
            content.background(
                ZStack {
                    gradient ?? WidgetTheme.surface
                    WidgetTheme.sheen
                }
            )
        }
    }
}

/// Latar widget kecil: warna suasana per waktu sholat yang sama dengan
/// `PrayerAtmosphereColors` di home Flutter. Warna mentah home terlalu terang
/// untuk teks putih, jadi tiap tint dicampur 55% ke arah dasar gelap widget
/// sebelum digradasi seperti `PrayerVisuals.getGradient` (mode gelap).
private enum PrayerBackdrop {
    struct Tint {
        let red: Double
        let green: Double
        let blue: Double

        init(_ hex: UInt32) {
            red = Double((hex >> 16) & 0xFF) / 255
            green = Double((hex >> 8) & 0xFF) / 255
            blue = Double(hex & 0xFF) / 255
        }

        init(red: Double, green: Double, blue: Double) {
            self.red = red
            self.green = green
            self.blue = blue
        }

        var color: Color { Color(red: red, green: green, blue: blue) }
    }

    private static let base = Tint(0x0A0A0A)

    private static func tint(for key: PrayerKey) -> Tint {
        switch key {
        case .subuh: return Tint(0x8E7B9E)
        case .dzuhur: return Tint(0x6FA8D8)
        case .ashar: return Tint(0xE2C39B)
        case .maghrib: return Tint(0xE8B7C8)
        case .isya: return Tint(0x1E2340)
        }
    }

    static func gradient(for key: PrayerKey) -> LinearGradient {
        let start = mix(tint(for: key), toward: base, amount: 0.55)
        let weights: [Double] = [0, 0.34, 0.62, 0.82, 1]
        let locations: [Double] = [0, 0.28, 0.55, 0.78, 1]
        return LinearGradient(
            stops: zip(weights, locations).map {
                Gradient.Stop(
                    color: mix(start, toward: base, amount: $0.0).color,
                    location: $0.1
                )
            },
            startPoint: .top,
            endPoint: .bottom
        )
    }

    private static func mix(_ tint: Tint, toward target: Tint, amount: Double) -> Tint {
        Tint(
            red: tint.red + (target.red - tint.red) * amount,
            green: tint.green + (target.green - tint.green) * amount,
            blue: tint.blue + (target.blue - tint.blue) * amount
        )
    }
}

/// Layout "fokus" — medium. Kiri jadi hero waktu yang sedang berjalan, kanan
/// sisa jadwal hari ini. Komposisi asimetris supaya tidak terbaca seperti tabel.
struct PrayerStripView: View {
    let entry: PrayerEntry

    var body: some View {
        Group {
            if let day = entry.day, let active = entry.active {
                content(day, active)
            } else {
                PrayerEmptyView()
            }
        }
        .qfWidgetMargins()
        .qfWidgetSurface()
    }

    private var others: [PrayerKey] {
        PrayerKey.allCases.filter { $0 != entry.active }
    }

    private func content(_ day: PrayerDay, _ active: PrayerKey) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Text("Waktu sholat")
                    .font(.system(size: WidgetType.label, weight: .medium))
                    .foregroundColor(WidgetTheme.muted)
                Spacer(minLength: 6)
                Text(entry.city)
                    .font(.system(size: WidgetType.micro))
                    .foregroundColor(WidgetTheme.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }

            HStack(alignment: .center, spacing: 14) {
                hero(day, active)
                Rectangle()
                    .fill(WidgetTheme.hairline)
                    .frame(width: 1)
                rest(day)
                    .frame(width: 112)
            }
            .frame(maxHeight: .infinity, alignment: .center)
        }
    }

    private func hero(_ day: PrayerDay, _ active: PrayerKey) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Image(systemName: active.symbol)
                    .font(.system(size: WidgetType.body, weight: .medium))
                    .foregroundColor(WidgetTheme.accent)
                Text(active.rawValue)
                    .font(.system(size: WidgetType.body, weight: .semibold))
                    .foregroundColor(WidgetTheme.paper)
            }
            Text(day.time(for: active))
                .font(.system(size: WidgetType.hero, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(WidgetTheme.paper)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.1))
                    Capsule()
                        .fill(WidgetTheme.accent)
                        .frame(width: max(4, geometry.size.width * entry.progress))
                }
            }
            .frame(height: 4)
            .padding(.top, 2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func rest(_ day: PrayerDay) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(others, id: \.self) { key in
                HStack(spacing: 6) {
                    Text(key.rawValue)
                        .font(.system(size: WidgetType.label, weight: .regular))
                        .foregroundColor(WidgetTheme.muted)
                        .lineLimit(1)
                    Spacer(minLength: 4)
                    Text(day.time(for: key))
                        .font(.system(size: WidgetType.body, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(WidgetTheme.paper)
                }
                .padding(.vertical, 2.5)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Layout "daftar" — medium. Lima baris dengan ikon dan garis pemisah halus.
struct PrayerListView: View {
    let entry: PrayerEntry

    var body: some View {
        Group {
            if let day = entry.day {
                content(day)
            } else {
                PrayerEmptyView()
            }
        }
        .qfWidgetMargins()
        .qfWidgetSurface()
    }

    private func content(_ day: PrayerDay) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Waktu sholat")
                    .font(.system(size: WidgetType.micro, weight: .medium))
                    .foregroundColor(WidgetTheme.muted)
                Spacer(minLength: 8)
                Text(entry.city)
                    .font(.system(size: WidgetType.micro))
                    .foregroundColor(WidgetTheme.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.bottom, 8)

            ForEach(Array(PrayerKey.allCases.enumerated()), id: \.offset) { index, key in
                let isActive = entry.active == key
                HStack(spacing: 9) {
                    ZStack {
                        Circle()
                            .fill(isActive ? WidgetTheme.accent : WidgetTheme.hairline)
                            .frame(width: isActive ? 7 : 5, height: isActive ? 7 : 5)
                        if isActive {
                            Circle()
                                .stroke(WidgetTheme.accent.opacity(0.35), lineWidth: 5)
                                .frame(width: 13, height: 13)
                        }
                    }
                    .frame(width: 14)
                    Image(systemName: key.symbol)
                        .font(.system(size: WidgetType.body, weight: .medium))
                        .foregroundColor(isActive ? WidgetTheme.accent : WidgetTheme.muted)
                        .frame(width: 16)
                    Text(key.rawValue)
                        .font(.system(size: WidgetType.body, weight: isActive ? .semibold : .regular))
                        .foregroundColor(isActive ? WidgetTheme.paper : WidgetTheme.paper.opacity(0.85))
                    Spacer(minLength: 8)
                    Text(day.time(for: key))
                        .font(.system(size: WidgetType.body, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(isActive ? WidgetTheme.accent : WidgetTheme.paper)
                }
                .padding(.vertical, 3)

                if index < PrayerKey.allCases.count - 1 {
                    Rectangle()
                        .fill(WidgetTheme.hairline)
                        .frame(height: 0.5)
                        .padding(.leading, 39)
                }
            }
        }
    }
}

/// Layout "ringkas" — small. Satu waktu jadi fokus, berikutnya jadi konteks.
struct PrayerFocusView: View {
    let entry: PrayerEntry

    var body: some View {
        Group {
            if let day = entry.day, let active = entry.active {
                content(day, active)
            } else {
                PrayerEmptyView()
            }
        }
        .qfWidgetMargins()
        .qfWidgetSurface(gradient: entry.active.map(PrayerBackdrop.gradient))
    }

    private func content(_ day: PrayerDay, _ active: PrayerKey) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: active.symbol)
                    .font(.system(size: WidgetType.body, weight: .medium))
                    .foregroundColor(WidgetTheme.accent)
                Text("Waktu sholat")
                    .font(.system(size: WidgetType.micro, weight: .medium))
                    .foregroundColor(WidgetTheme.muted)
                Spacer(minLength: 0)
            }

            Spacer(minLength: 4)

            Text(active.rawValue)
                .font(.system(size: WidgetType.body, weight: .medium))
                .foregroundColor(WidgetTheme.muted)
            Text(day.time(for: active))
                .font(.system(size: WidgetType.hero, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(WidgetTheme.paper)
                .minimumScaleFactor(0.8)
                .lineLimit(1)

            Spacer(minLength: 4)

            if let nextKey = entry.nextKey, let nextTime = entry.nextTime {
                HStack(spacing: 5) {
                    Circle()
                        .fill(WidgetTheme.accent)
                        .frame(width: 5, height: 5)
                    Text("\(nextKey.rawValue) \(nextTime)")
                        .font(.system(size: WidgetType.label, weight: .medium))
                        .foregroundColor(WidgetTheme.paper.opacity(0.82))
                        .lineLimit(1)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Widget layar kunci. Lock Screen memakai vibrancy sistem, jadi tidak ada
/// gradient gelap di sini — cukup teks primary/secondary agar menyatu dengan
/// wallpaper.
struct PrayerLockView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PrayerEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                inline
            default:
                rectangular
            }
        }
        .qfWidgetContainer()
    }

    @ViewBuilder
    private var inline: some View {
        if let day = entry.day, let active = entry.active {
            Label("\(active.rawValue) \(day.time(for: active))", systemImage: active.symbol)
        } else {
            Label("Waktu sholat", systemImage: "clock")
        }
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 6) {
                QurafyBrandBadge(size: 12)
                Text(entry.active?.rawValue ?? "Waktu sholat")
                    .font(.system(size: WidgetType.body, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                if let day = entry.day, let active = entry.active {
                    Text(day.time(for: active))
                        .font(.system(size: WidgetType.body, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.primary)
                }
            }

            if let day = entry.day {
                HStack(spacing: 0) {
                    ForEach(PrayerKey.allCases, id: \.self) { key in
                        let isActive = entry.active == key
                        VStack(spacing: 1) {
                            Text(day.time(for: key))
                                .font(.system(size: 9, weight: isActive ? .semibold : .regular, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(isActive ? .primary : .secondary)
                            Text(key.rawValue)
                                .font(.system(size: 7, weight: isActive ? .semibold : .regular))
                                .foregroundStyle(isActive ? .primary : .secondary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Varian layar kunci dengan bahasa visual berbeda: yang ditonjolkan adalah
/// waktu sholat **berikutnya** dan jarak progres menuju waktu itu, bukan lima
/// kolom jadwal. Varian lama tetap tersedia sebagai pilihan.
struct PrayerLockMinimalView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PrayerEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                inline
            default:
                rectangular
            }
        }
        .qfWidgetContainer()
    }

    @ViewBuilder
    private var inline: some View {
        if let next = entry.nextKey, let time = entry.nextTime {
            Label("\(next.rawValue) \(time)", systemImage: next.symbol)
        } else if let day = entry.day, let active = entry.active {
            Label("\(active.rawValue) \(day.time(for: active))", systemImage: active.symbol)
        } else {
            Label("Waktu sholat", systemImage: "clock")
        }
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .center, spacing: 5) {
                QurafyBrandBadge(size: 11)
                Text("Berikutnya")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 4)
                if let next = entry.nextKey {
                    Image(systemName: next.symbol)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(entry.nextKey?.rawValue ?? entry.active?.rawValue ?? "Waktu sholat")
                    .font(.system(size: WidgetType.title, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 4)
                if let time = entry.nextTime {
                    Text(time)
                        .font(.system(size: WidgetType.title, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.primary)
                }
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.18))
                    Capsule()
                        .fill(Color.primary)
                        .frame(
                            width: max(2, geometry.size.width * min(max(entry.progress, 0), 1))
                        )
                }
            }
            .frame(height: 3)

            if let day = entry.day, let active = entry.active {
                Text("\(active.rawValue) \(day.time(for: active))")
                    .font(.system(size: 9, weight: .regular))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Varian layar kunci "rentang": dua waktu berdampingan — yang sedang berjalan
/// dan yang berikutnya — dengan garis progres tipis di bawah.
struct PrayerLockRangeView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PrayerEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                inline
            default:
                rectangular
            }
        }
        .qfWidgetContainer()
    }

    @ViewBuilder
    private var inline: some View {
        if let day = entry.day,
           let active = entry.active,
           let next = entry.nextKey,
           let nextTime = entry.nextTime {
            Label(
                "\(active.rawValue) \(day.time(for: active)) · \(next.rawValue) \(nextTime)",
                systemImage: next.symbol
            )
        } else if let day = entry.day, let active = entry.active {
            Label("\(active.rawValue) \(day.time(for: active))", systemImage: active.symbol)
        } else {
            Label("Waktu sholat", systemImage: "clock")
        }
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .center, spacing: 8) {
                side(
                    name: entry.active?.rawValue,
                    time: entry.day.flatMap { day in entry.active.map { day.time(for: $0) } },
                    alignment: .leading
                )

                Image(systemName: "arrow.right")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundStyle(.secondary)

                side(
                    name: entry.nextKey?.rawValue,
                    time: entry.nextTime,
                    alignment: .trailing
                )
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.18))
                    Capsule()
                        .fill(Color.primary)
                        .frame(
                            width: max(2, geometry.size.width * min(max(entry.progress, 0), 1))
                        )
                }
            }
            .frame(height: 3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func side(
        name: String?,
        time: String?,
        alignment: HorizontalAlignment
    ) -> some View {
        VStack(alignment: alignment, spacing: 0) {
            Text(name ?? "—")
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(time ?? "--:--")
                .font(.system(size: WidgetType.body, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: alignment == .leading ? .leading : .trailing)
    }
}

/// Varian lama yang dipertahankan sebagai opsi: header waktu aktif di atas,
/// lalu lima waktu berjajar dengan ikon.
struct PrayerIconStripView: View {
    let entry: PrayerEntry

    var body: some View {
        Group {
            if let day = entry.day, let active = entry.active {
                content(day, active)
            } else {
                PrayerEmptyView()
            }
        }
        .qfWidgetMargins()
        .qfWidgetSurface()
    }

    private func content(_ day: PrayerDay, _ active: PrayerKey) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Circle()
                    .fill(WidgetTheme.accent)
                    .frame(width: 6, height: 6)
                Text(active.rawValue)
                    .font(.system(size: WidgetType.title, weight: .semibold))
                    .foregroundColor(WidgetTheme.paper)
                    .lineLimit(1)
                Spacer(minLength: 12)
                Text(day.time(for: active))
                    .font(.system(size: WidgetType.numericLarge, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(WidgetTheme.paper)
            }
            .padding(.bottom, 12)

            HStack(spacing: 0) {
                ForEach(PrayerKey.allCases, id: \.self) { key in
                    column(key, day: day, active: active)
                }
            }
        }
    }

    private func column(_ key: PrayerKey, day: PrayerDay, active: PrayerKey) -> some View {
        let isActive = active == key
        return VStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(isActive ? WidgetTheme.circleActive : WidgetTheme.circle)
                    .frame(width: 34, height: 34)
                Image(systemName: key.symbol)
                    .font(.system(size: WidgetType.body, weight: .medium))
                    .foregroundColor(isActive ? WidgetTheme.accent : WidgetTheme.muted)
            }
            Text(day.time(for: key))
                .font(.system(size: WidgetType.body, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundColor(isActive ? WidgetTheme.paper : WidgetTheme.paper.opacity(0.9))
            Text(key.rawValue)
                .font(.system(size: WidgetType.micro, weight: isActive ? .semibold : .regular))
                .foregroundColor(isActive ? WidgetTheme.accent : WidgetTheme.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
    }
}

struct PrayerEmptyView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Waktu sholat")
                .font(.system(size: WidgetType.micro, weight: .medium))
                .foregroundColor(WidgetTheme.muted)
            Spacer(minLength: 0)
            Text("Buka Qurafy sekali untuk memuat jadwal sholat.")
                .font(.system(size: WidgetType.body))
                .foregroundColor(WidgetTheme.muted)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

enum PrayerSample {
    static let day = PrayerDay(
        date: "2026-11-06",
        subuh: "04:07",
        terbit: "05:26",
        dzuhur: "11:40",
        ashar: "14:57",
        maghrib: "17:50",
        isya: "19:02"
    )
}

struct QurafyPrayerWidget: Widget {
    static let kind = "QurafyPrayerWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: QurafyPrayerWidget.kind, provider: PrayerProvider()) { entry in
            PrayerStripView(entry: entry)
        }
        .configurationDisplayName("Waktu Sholat")
        .description("Nama dan jam sholat yang sedang berjalan, plus lima waktu dalam satu pandangan.")
        .supportedFamilies([.systemMedium])
    }
}

struct QurafyPrayerIconWidget: Widget {
    static let kind = "QurafyPrayerIconWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: QurafyPrayerIconWidget.kind, provider: PrayerProvider()) { entry in
            PrayerIconStripView(entry: entry)
        }
        .configurationDisplayName("Waktu Sholat · Baris")
        .description("Lima waktu sholat berjajar dengan ikon, penanda waktu aktif di kiri atas.")
        .supportedFamilies([.systemMedium])
    }
}

struct QurafyPrayerListWidget: Widget {
    static let kind = "QurafyPrayerListWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: QurafyPrayerListWidget.kind, provider: PrayerProvider()) { entry in
            PrayerListView(entry: entry)
        }
        .configurationDisplayName("Waktu Sholat · Daftar")
        .description("Lima waktu sholat berurutan, dengan penanda waktu yang sedang berjalan.")
        .supportedFamilies([.systemMedium])
    }
}

struct QurafyPrayerFocusWidget: Widget {
    static let kind = "QurafyPrayerFocusWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: QurafyPrayerFocusWidget.kind, provider: PrayerProvider()) { entry in
            PrayerFocusView(entry: entry)
        }
        .configurationDisplayName("Waktu Sholat · Ringkas")
        .description("Satu waktu sholat sebagai fokus, lengkap dengan waktu berikutnya.")
        .supportedFamilies([.systemSmall])
    }
}

struct QurafyPrayerLockWidget: Widget {
    static let kind = "QurafyPrayerLockWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: QurafyPrayerLockWidget.kind, provider: PrayerProvider()) { entry in
            PrayerLockView(entry: entry)
        }
        .configurationDisplayName("Waktu Sholat · Layar Kunci")
        .description("Jadwal sholat untuk layar kunci: satu baris atau kotak.")
        .supportedFamilies([.accessoryInline, .accessoryRectangular])
    }
}

struct QurafyPrayerLockMinimalWidget: Widget {
    static let kind = "QurafyPrayerLockMinimalWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: QurafyPrayerLockMinimalWidget.kind, provider: PrayerProvider()) { entry in
            PrayerLockMinimalView(entry: entry)
        }
        .configurationDisplayName("Waktu Sholat · Layar Kunci (Minimal)")
        .description("Fokus ke waktu sholat berikutnya dan progres menuju waktu itu.")
        .supportedFamilies([.accessoryInline, .accessoryRectangular])
    }
}

struct QurafyPrayerLockRangeWidget: Widget {
    static let kind = "QurafyPrayerLockRangeWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: QurafyPrayerLockRangeWidget.kind, provider: PrayerProvider()) { entry in
            PrayerLockRangeView(entry: entry)
        }
        .configurationDisplayName("Waktu Sholat · Layar Kunci (Rentang)")
        .description("Dua waktu berdampingan: yang sedang berjalan dan yang berikutnya.")
        .supportedFamilies([.accessoryInline, .accessoryRectangular])
    }
}
