import ActivityKit
import SwiftUI
import WidgetKit



/// Nama surah dari Flutter datang sebagai "Al-Baqarah (البقرة)". Dynamic Island
/// hanya butuh nama Latinnya supaya dua kolom tujuan tetap lega.
private func shortSurahName(_ name: String) -> String {
    name.components(separatedBy: " (").first ?? name
}

struct QurafyBrandMark: View {
    let size: CGFloat

    var body: some View {
        Image("QurafyLogo")
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: size, height: size)
    }
}

/// Logo Qurafy berwarna hijau gelap, jadi hampir tak terbaca di atas pill hitam.
/// Plat putih bulat kecil memberi kontras sekaligus terasa seperti app icon.
struct QurafyBrandBadge: View {
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(WidgetTheme.paper)
            QurafyBrandMark(size: size * 0.72)
        }
        .frame(width: size, height: size)
    }
}

struct QurafyLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ReadingTimerAttributes.self) { context in
            LockScreenLiveActivityView(context: context)
                .activityBackgroundTint(.clear)
                .activitySystemActionForegroundColor(WidgetTheme.paper)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 9) {
                        QurafyBrandBadge(size: 22)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(context.attributes.planTitle)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(WidgetTheme.paper)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                            Text(context.attributes.dayInfo)
                                .font(.system(size: 10.5, weight: .regular))
                                .foregroundColor(WidgetTheme.muted)
                                .lineLimit(1)
                        }
                    }
                    .padding(.leading, 8)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        if context.state.isPlaying {
                            Text(context.state.activeStartTime ?? context.attributes.startTime, style: .timer)
                                .monospacedDigit()
                                .font(.system(size: 22, weight: .semibold, design: .rounded))
                                .foregroundColor(WidgetTheme.accent)
                        } else {
                            Text(formatDuration(context.state.pausedElapsedSeconds))
                                .monospacedDigit()
                                .font(.system(size: 22, weight: .semibold, design: .rounded))
                                .foregroundColor(WidgetTheme.faint)
                        }
                        Text(context.state.isPlaying ? "Fokus tilawah" : "Sesi dijeda")
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundColor(context.state.isPlaying ? WidgetTheme.accent : WidgetTheme.faint)
                    }
                    .multilineTextAlignment(.trailing)
                    .padding(.trailing, 8)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    HStack(alignment: .center, spacing: 8) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(shortSurahName(context.attributes.startSurahName))
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundColor(WidgetTheme.paper)
                                .lineLimit(1)
                            Text("Ayat \(context.attributes.startVerse)")
                                .font(.system(size: 10.5, weight: .regular))
                                .foregroundColor(WidgetTheme.muted)
                        }

                        Spacer(minLength: 6)

                        ZStack {
                            Circle()
                                .fill((context.state.isPlaying ? WidgetTheme.accent : WidgetTheme.faint).opacity(0.16))
                                .frame(width: 22, height: 22)
                            Image(systemName: "arrow.right")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundColor(context.state.isPlaying ? WidgetTheme.accent : WidgetTheme.faint)
                        }

                        Spacer(minLength: 6)

                        VStack(alignment: .trailing, spacing: 1) {
                            Text(shortSurahName(context.attributes.endSurahName))
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundColor(WidgetTheme.paper)
                                .lineLimit(1)
                            Text("Ayat \(context.attributes.endVerse)")
                                .font(.system(size: 10.5, weight: .regular))
                                .foregroundColor(WidgetTheme.muted)
                        }
                    }
                    .minimumScaleFactor(0.85)
                    .padding(.horizontal, 8)
                    .padding(.bottom, 2)
                }
            } compactLeading: {
                HStack(spacing: 4) {
                    QurafyBrandBadge(size: 18)
                    Text(context.state.isPlaying ? "Tilawah" : "Dijeda")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(context.state.isPlaying ? WidgetTheme.accent : WidgetTheme.faint)
                }
            } compactTrailing: {
                Group {
                    if context.state.isPlaying {
                        Text(context.state.activeStartTime ?? context.attributes.startTime, style: .timer)
                    } else {
                        Text(formatDuration(context.state.pausedElapsedSeconds))
                    }
                }
                .monospacedDigit()
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(context.state.isPlaying ? WidgetTheme.accent : WidgetTheme.faint)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 44, alignment: .trailing)
            } minimal: {
                Image(systemName: context.state.isPlaying ? "book.pages" : "pause.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(context.state.isPlaying ? WidgetTheme.accent : WidgetTheme.faint)
            }
            .keylineTint(WidgetTheme.accent)
        }
    }
}

struct LockScreenLiveActivityView: View {
    let context: ActivityViewContext<ReadingTimerAttributes>

    private var isPlaying: Bool { context.state.isPlaying }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 9) {
                QurafyBrandBadge(size: 24)

                Text(context.attributes.planTitle)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(WidgetTheme.paper)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Spacer(minLength: 12)

                Text(context.attributes.dayInfo)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundColor(WidgetTheme.muted)
                    .lineLimit(1)
            }

            HStack(alignment: .firstTextBaseline, spacing: 12) {
                if isPlaying {
                    Text(context.state.activeStartTime ?? context.attributes.startTime, style: .timer)
                        .monospacedDigit()
                        .font(.system(size: 40, weight: .semibold, design: .rounded))
                        .foregroundColor(WidgetTheme.accent)
                } else {
                    Text(formatDuration(context.state.pausedElapsedSeconds))
                        .monospacedDigit()
                        .font(.system(size: 40, weight: .semibold, design: .rounded))
                        .foregroundColor(WidgetTheme.faint)
                }

                HStack(spacing: 5) {
                    if isPlaying {
                        Circle()
                            .fill(WidgetTheme.accent)
                            .frame(width: 5, height: 5)
                    } else {
                        Image(systemName: "pause.fill")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(WidgetTheme.faint)
                    }
                    Text(isPlaying ? "Fokus tilawah" : "Sesi dijeda")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(isPlaying ? WidgetTheme.accent : WidgetTheme.faint)
                }

                Spacer(minLength: 0)
            }

            HStack(alignment: .top, spacing: 12) {
                readingTarget(
                    surah: context.attributes.startSurahName,
                    verse: context.attributes.startVerse
                )

                Image(systemName: "arrow.right")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundColor(WidgetTheme.faint)
                    .padding(.top, 3)

                readingTarget(
                    surah: context.attributes.isSingleSurah
                        ? context.attributes.startSurahName
                        : context.attributes.endSurahName,
                    verse: context.attributes.endVerse
                )

                Spacer(minLength: 0)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 18)
        .background {
            ZStack {
                WidgetTheme.surface
                WidgetTheme.sheen
            }
            .ignoresSafeArea()
        }
    }

    private func readingTarget(surah: String, verse: Int) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(surah)
                .font(.system(size: 13.5, weight: .medium))
                .foregroundColor(WidgetTheme.paper)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text("Ayat \(verse)")
                .font(.system(size: 11.5, weight: .regular))
                .foregroundColor(WidgetTheme.muted)
        }
    }
}

private func formatDuration(_ totalSeconds: Int) -> String {
    let minutes = totalSeconds / 60
    let seconds = totalSeconds % 60
    return String(format: "%02d:%02d", minutes, seconds)
}
