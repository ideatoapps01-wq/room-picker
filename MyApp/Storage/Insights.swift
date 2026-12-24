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

// MARK: - Plan

/// One day measured against the plan.
nonisolated struct DayResult: Identifiable, Equatable {
    var id: Date { date }
    let date: Date
    let planned: [RoomType]
    /// Every room reset that day, planned or not.
    let resetRooms: Set<RoomType>
    /// True for days before the first weekly plan existed.
    var beforePlan = false

    var donePlanned: [RoomType] { planned.filter { resetRooms.contains($0) } }
    var notDonePlanned: [RoomType] { planned.filter { !resetRooms.contains($0) } }
    var extraRooms: [RoomType] { RoomType.allCases.filter { resetRooms.contains($0) && !planned.contains($0) } }
    var isPlanned: Bool { !planned.isEmpty }
    var isComplete: Bool { isPlanned && notDonePlanned.isEmpty }
}

/// Planned vs done for a range of days.
nonisolated struct PlanReport: Equatable {
    struct RoomLine: Identifiable, Equatable {
        var id: RoomType { room }
        let room: RoomType
        let planned: Int
        let done: Int
        /// Resets of this room on days it wasn't planned.
        let extra: Int
    }

    let days: [DayResult]

    var plannedCount: Int { days.reduce(0) { $0 + $1.planned.count } }
    var doneCount: Int { days.reduce(0) { $0 + $1.donePlanned.count } }
    var extraCount: Int { days.reduce(0) { $0 + $1.extraRooms.count } }
    var completeDays: Int { days.filter(\.isComplete).count }
    var plannedDays: Int { days.filter(\.isPlanned).count }
    var fraction: Double { plannedCount == 0 ? 0 : Double(doneCount) / Double(plannedCount) }

    var rooms: [RoomLine] {
        RoomType.allCases.compactMap { room in
            let planned = days.filter { $0.planned.contains(room) }.count
            let done = days.filter { $0.donePlanned.contains(room) }.count
            let extra = days.filter { $0.extraRooms.contains(room) }.count
            return planned + extra == 0 ? nil : RoomLine(room: room, planned: planned, done: done, extra: extra)
        }
    }
}

extension Insights {
    /// Planned and reset rooms for one day.
    static func dayResult(on date: Date, history: PlanHistory,
                          resets: [(room: RoomType, date: Date)], calendar: Calendar = .current) -> DayResult {
        let day = calendar.startOfDay(for: date)
        let rooms = Set(resets.filter { calendar.isDate($0.date, inSameDayAs: day) }.map(\.room))
        return DayResult(date: day, planned: history.rooms(on: day, calendar: calendar), resetRooms: rooms,
                         beforePlan: history.plan(on: day, calendar: calendar) == nil)
    }

    /// Every day from `start` to `end` (inclusive), measured against the plan.
    /// Days after `now` are left out: they haven't happened yet.
    static func report(from start: Date, to end: Date, history: PlanHistory,
                       resets: [(room: RoomType, date: Date)],
                       now: Date = .now, calendar: Calendar = .current) -> PlanReport {
        var days: [DayResult] = []
        var day = calendar.startOfDay(for: start)
        let last = min(calendar.startOfDay(for: end), calendar.startOfDay(for: now))
        while day <= last {
            days.append(dayResult(on: day, history: history, resets: resets, calendar: calendar))
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return PlanReport(days: days)
    }

    /// Planned days in a row where every planned room was reset.
    /// Days with nothing planned are skipped: they never break the streak.
    /// Today only counts once it's complete; until then it doesn't break it.
    /// With no plan at all, falls back to the plain daily streak.
    static func planStreak(history: PlanHistory, resets: [(room: RoomType, date: Date)],
                           now: Date = .now, calendar: Calendar = .current) -> Int {
        guard let firstDay = history.firstDay, !history.current.isEmpty else {
            return streak(finishDates: resets.map(\.date), now: now, calendar: calendar)
        }
        let today = calendar.startOfDay(for: now)
        var day = today
        var count = 0
        // A year back is plenty and keeps this cheap.
        for _ in 0..<370 {
            guard day >= calendar.startOfDay(for: firstDay) else { break }
            let result = dayResult(on: day, history: history, resets: resets, calendar: calendar)
            if result.isPlanned {
                if result.isComplete {
                    count += 1
                } else if day != today {
                    break
                }
            }
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }
}
