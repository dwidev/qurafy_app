import ActivityKit
import Foundation

public struct ReadingTimerAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var isPlaying: Bool
        public var pausedElapsedSeconds: Int
        public var activeStartTime: Date?
        public var targetTitle: String

        public init(
            isPlaying: Bool,
            pausedElapsedSeconds: Int = 0,
            activeStartTime: Date? = nil,
            targetTitle: String = ""
        ) {
            self.isPlaying = isPlaying
            self.pausedElapsedSeconds = pausedElapsedSeconds
            self.activeStartTime = activeStartTime
            self.targetTitle = targetTitle
        }
    }

    public var scheduleId: String
    public var planTitle: String
    public var dayInfo: String
    public var startSurahName: String
    public var startVerse: Int
    public var endSurahName: String
    public var endVerse: Int
    public var startTime: Date

    public var isSingleSurah: Bool {
        startSurahName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ==
        endSurahName.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    public init(
        scheduleId: String,
        planTitle: String = "Target Khatam",
        dayInfo: String = "Hari (1/30)",
        startSurahName: String = "Al-Baqarah",
        startVerse: Int = 1,
        endSurahName: String = "Al-Baqarah",
        endVerse: Int = 20,
        startTime: Date
    ) {
        self.scheduleId = scheduleId
        self.planTitle = planTitle
        self.dayInfo = dayInfo
        self.startSurahName = startSurahName
        self.startVerse = startVerse
        self.endSurahName = endSurahName
        self.endVerse = endVerse
        self.startTime = startTime
    }
}


extension ReadingTimerAttributes {
    static var preview: ReadingTimerAttributes {
        ReadingTimerAttributes(
            scheduleId: "1",
            planTitle: "Khatam 30 Hari",
            dayInfo: "Hari 5",
            startSurahName: "Al-Baqarah",
            startVerse: 1,
            endSurahName: "Al-Baqarah",
            endVerse: 20,
            startTime: Date(),
        )
    }
}

extension ReadingTimerAttributes.ContentState {
    static var playing: ReadingTimerAttributes.ContentState {
        ReadingTimerAttributes.ContentState(
            isPlaying: true,
            pausedElapsedSeconds: 0,
            activeStartTime: Date()
        )
    }

    static var paused: ReadingTimerAttributes.ContentState {
        ReadingTimerAttributes.ContentState(
            isPlaying: false,
            pausedElapsedSeconds: 125,
            activeStartTime: nil
        )
    }
}
