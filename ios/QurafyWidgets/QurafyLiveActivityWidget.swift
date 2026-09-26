import ActivityKit
import SwiftUI
import WidgetKit

private let qfAccentGreen = Color(red: 22/255, green: 163/255, blue: 74/255)
private let qfPausedGray = Color(white: 0.55)

struct QurafyLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ReadingTimerAttributes.self) { context in
            LockScreenLiveActivityView(context: context)
                .activityBackgroundTint(Color.black.opacity(0.88))
        } dynamicIsland: { context in
            // (Kode Dynamic Island tetap sama seperti sebelumnya)
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(context.attributes.planTitle.uppercased())
                            .font(.system(size: 12, weight: .bold, design: .serif))
                            .foregroundColor(.primary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                        Text(context.attributes.dayInfo)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.secondary)
                    }
                    .padding(.leading, 8)
                    .padding(.top, 4)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 3) {
                        if context.state.isPlaying {
                            Text(context.state.activeStartTime ?? context.attributes.startTime, style: .timer)
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .foregroundColor(qfAccentGreen)
                        } else {
                            Text(formatDuration(context.state.pausedElapsedSeconds))
                                .font(.system(size: 20, weight: .bold, design: .rounded))
                                .foregroundColor(qfPausedGray)
                        }
                        Text(context.state.isPlaying ? "Fokus Tilawah" : "Sesi Dijeda")
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundColor(context.state.isPlaying ? qfAccentGreen : qfPausedGray)
                    }
                    .padding(.trailing, 8)
                    .padding(.top, 4)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 8) {
                        if context.attributes.isSingleSurah {
                            Image(systemName: "book.pages")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(context.state.isPlaying ? qfAccentGreen : qfPausedGray)
                            Text("\(context.attributes.startSurahName) • Ayat \(context.attributes.startVerse) → \(context.attributes.endVerse)")
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundColor(.primary)
                                .lineLimit(1)
                        } else {
                            Text("\(context.attributes.startSurahName) \(context.attributes.startVerse)")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.primary)
                            Image(systemName: "arrow.right")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundColor(context.state.isPlaying ? qfAccentGreen : qfPausedGray)
                            Text("\(context.attributes.endSurahName) \(context.attributes.endVerse)")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.primary)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 10)
                    .padding(.bottom, 6)
                }
            } compactLeading: {
                Image(systemName: context.state.isPlaying ? "book.pages" : "pause.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(context.state.isPlaying ? qfAccentGreen : qfPausedGray)
                    .padding(.leading, 4)
            } compactTrailing: {
                if context.state.isPlaying {
                    Text(context.state.activeStartTime ?? context.attributes.startTime, style: .timer)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(qfAccentGreen)
                        .frame(minWidth: 38)
                        .padding(.trailing, 4)
                } else {
                    Text(formatDuration(context.state.pausedElapsedSeconds))
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(qfPausedGray)
                        .padding(.trailing, 4)
                }
            } minimal: {
                Image(systemName: context.state.isPlaying ? "book.pages" : "pause.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(context.state.isPlaying ? qfAccentGreen : qfPausedGray)
            }
        }
    }
}

// MARK: - Lock Screen View (Grand & Elegant Layout)
struct LockScreenLiveActivityView: View {
    let context: ActivityViewContext<ReadingTimerAttributes>

    var isPlaying: Bool {
        context.state.isPlaying
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header Row: Plan Masthead + Day Badge Pill
            HStack(alignment: .center) {
                Text(context.attributes.planTitle.uppercased())
                    .font(.system(size: 12.5, weight: .bold, design: .serif))
                    .tracking(1.2)
                    .foregroundColor(Color(white: 0.95))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)

                Spacer()

                HStack(spacing: 5) {
                    Image(systemName: "calendar")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(isPlaying ? qfAccentGreen : qfPausedGray)
                    Text(context.attributes.dayInfo)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(Color(white: 0.85))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4.5)
                .background(Color.white.opacity(0.08))
                .clipShape(Capsule())
            }

            // Divider Line
            Divider()
                .overlay(Color.white.opacity(0.12))

            // Main Content Row
            HStack(alignment: .center, spacing: 0) {
                // Left Column: Big Hero Stopwatch & Status Pill
                VStack(alignment: .leading, spacing: 6) {
                    if isPlaying {
                        Text(context.state.activeStartTime ?? context.attributes.startTime, style: .timer)
                            .monospacedDigit()
                            .font(.system(size: 38, weight: .bold, design: .rounded))
                            .foregroundColor(qfAccentGreen)
                    } else {
                        Text(formatDuration(context.state.pausedElapsedSeconds))
                            .monospacedDigit()
                            .font(.system(size: 38, weight: .bold, design: .rounded))
                            .foregroundColor(qfPausedGray)
                    }

                    // Status Pill
                    HStack(spacing: 6) {
                        if isPlaying {
                            Circle()
                                .fill(qfAccentGreen)
                                .frame(width: 6, height: 6)
                            Text("Fokus Tilawah")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundColor(qfAccentGreen)
                        } else {
                            Image(systemName: "pause.fill")
                                .font(.system(size: 7.5, weight: .bold))
                                .foregroundColor(qfPausedGray)
                            Text("Sesi Dijeda")
                                .font(.system(size: 10.5, weight: .semibold))
                                .foregroundColor(qfPausedGray)
                        }
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3.5)
                    .background(isPlaying ? qfAccentGreen.opacity(0.14) : Color.white.opacity(0.08))
                    .clipShape(Capsule())
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                // Right Column: Vertical Journey Track
                HStack(alignment: .top, spacing: 10) {
                    // Vertical Timeline Graphics
                    VStack(spacing: 0) {
                        Circle()
                            .fill(isPlaying ? qfAccentGreen : qfPausedGray)
                            .frame(width: 8, height: 8)
                        
                        Rectangle()
                            .fill(isPlaying ? qfAccentGreen.opacity(0.4) : Color.white.opacity(0.2))
                            .frame(width: 2)
                            .padding(.vertical, 4)
                        
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(isPlaying ? qfAccentGreen : qfPausedGray)
                    }
                    .padding(.vertical, 6) // Menyesuaikan tinggi agar sejajar dengan baris teks pertama dan terakhir

                    // Text Details
                    VStack(alignment: .leading, spacing: 12) {
                        // Origin (Start)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(context.attributes.startSurahName)")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Text("Ayat \(context.attributes.startVerse)")
                                .font(.system(size: 11.5, weight: .regular))
                                .foregroundColor(Color.white.opacity(0.7))
                        }

                        // Destination (End)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(context.attributes.isSingleSurah ? context.attributes.startSurahName : context.attributes.endSurahName)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Text("Ayat \(context.attributes.endVerse)")
                                .font(.system(size: 11.5, weight: .regular))
                                .foregroundColor(Color.white.opacity(0.7))
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
    }
}

// MARK: - Helper Duration Formatter
private func formatDuration(_ totalSeconds: Int) -> String {
    let minutes = totalSeconds / 60
    let seconds = totalSeconds % 60
    return String(format: "%02d:%02d", minutes, seconds)
}
