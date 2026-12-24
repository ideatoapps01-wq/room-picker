import Foundation

/// Small calculations over saved resets: streak, next room, recent jobs.
/// Pure functions, so they're easy to test.
nonisolated enum Insights {
    /// Calendar days in a row with at least one finished reset, ending
    /// today, or yesterday if there's no reset yet today (the streak is
    /// still alive until today ends). Uses the user's local calendar.
    static func streak(finishDates: [Date], now: Date = .now, calendar: Calendar = .current) -> Int {
        let days = Set(finishDates.map { calendar.startOfDay(for: $0) })
        let today = calendar.startOfDay(for: now)
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: today) else { return 0 }

        var day = days.contains(today) ? today : yesterday
        var count = 0
        while days.contains(day) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }

    /// True if a reset was finished today.
    static func didResetToday(finishDates: [Date], now: Date = .now, calendar: Calendar = .current) -> Bool {
        finishDates.contains { calendar.isDate($0, inSameDayAs: now) }
    }

    /// Among the user's rooms: one never reset, or the one reset longest ago.
    static func suggestedRoom(resets: [(room: RoomType, date: Date)],
                              among rooms: [RoomType] = RoomType.allCases) -> RoomType {
        var last: [RoomType: Date] = [:]
        for reset in resets where reset.date > (last[reset.room] ?? .distantPast) {
            last[reset.room] = reset.date
        }
        let candidates = rooms.isEmpty ? RoomType.allCases : rooms
        return candidates.min { (last[$0] ?? .distantPast) < (last[$1] ?? .distantPast) } ?? .kitchen
    }

    /// Job texts from the most recent resets, newest first.
    static func recentJobs(_ jobLists: [[String]], limit: Int = 15) -> [String] {
        Array(jobLists.joined().prefix(limit))
    }
}
