import ActivityKit
import Foundation

@available(iOS 16.1, *)
class LiveActivityManager {
    static let shared = LiveActivityManager()
    private var currentActivity: Activity<ReadingTimerAttributes>?

    private init() {}

    func startTimer(
        scheduleId: String,
        planTitle: String,
        dayInfo: String,
        startSurahName: String,
        startVerse: Int,
        endSurahName: String,
        endVerse: Int,
        startTimeMillis: Int64
    ) {
        let authInfo = ActivityAuthorizationInfo()
        guard authInfo.areActivitiesEnabled else {
            print("[LiveActivity] Activities are disabled")
            return
        }

        // End any existing activity first
        endTimer()

        let startDate = Date(timeIntervalSince1970: TimeInterval(startTimeMillis) / 1000.0)
        let attributes = ReadingTimerAttributes(
            scheduleId: scheduleId,
            planTitle: planTitle,
            dayInfo: dayInfo,
            startSurahName: startSurahName,
            startVerse: startVerse,
            endSurahName: endSurahName,
            endVerse: endVerse,
            startTime: startDate
        )

        let state = ReadingTimerAttributes.ContentState(
            isPlaying: true,
            pausedElapsedSeconds: 0,
            activeStartTime: startDate,
            targetTitle: "\(startSurahName) \(startVerse) → \(endSurahName) \(endVerse)"
        )

        do {
            if #available(iOS 16.2, *) {
                let content = ActivityContent(state: state, staleDate: nil)
                currentActivity = try Activity<ReadingTimerAttributes>.request(
                    attributes: attributes,
                    content: content,
                    pushType: nil
                )
            } else {
                currentActivity = try Activity<ReadingTimerAttributes>.request(
                    attributes: attributes,
                    contentState: state,
                    pushType: nil
                )
            }
            print("[LiveActivity] Started successfully! ID: \(currentActivity?.id ?? "none")")
        } catch {
            print("[LiveActivity] FAILED to start: \(error.localizedDescription)")
        }
    }

    func updateTimer(
        isPlaying: Bool,
        pausedElapsedSeconds: Int,
        newStartTimeMillis: Int64?,
        targetTitle: String = ""
    ) {
        guard let activity = resolveActivity() else { return }
        currentActivity = activity

        var activeStartTime: Date? = nil
        if isPlaying {
            if let newMillis = newStartTimeMillis, newMillis > 0 {
                activeStartTime = Date(timeIntervalSince1970: TimeInterval(newMillis) / 1000.0)
            } else {
                activeStartTime = Date().addingTimeInterval(-Double(pausedElapsedSeconds))
            }
        }

        let state = ReadingTimerAttributes.ContentState(
            isPlaying: isPlaying,
            pausedElapsedSeconds: pausedElapsedSeconds,
            activeStartTime: activeStartTime,
            targetTitle: targetTitle
        )

        Task {
            print("[LiveActivity.updateTimer] isPlaying: \(isPlaying), elapsed: \(pausedElapsedSeconds)")
            if #available(iOS 16.2, *) {
                let content = ActivityContent(state: state, staleDate: nil)
                await activity.update(content)
            } else {
                await activity.update(using: state)
            }
        }
    }

    /// Mengakhiri **semua** activity tipe ini, bukan hanya `currentActivity`:
    /// setelah app di-kill atau dipulihkan referensi itu hilang sementara
    /// ActivityKit masih memegang kartunya.
    func endTimer() {
        let activities = Activity<ReadingTimerAttributes>.activities
        currentActivity = nil

        Task {
            for activity in activities {
                if #available(iOS 16.2, *) {
                    await activity.end(nil, dismissalPolicy: .immediate)
                } else {
                    await activity.end(dismissalPolicy: .immediate)
                }
            }
        }
    }

    private func resolveActivity() -> Activity<ReadingTimerAttributes>? {
        currentActivity ?? Activity<ReadingTimerAttributes>.activities.first
    }
}
