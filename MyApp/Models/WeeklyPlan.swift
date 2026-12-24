import Foundation

/// Which rooms the user plans to reset on each weekday.
/// Keys are calendar weekday numbers (1 = Sunday … 7 = Saturday).
nonisolated struct WeeklyPlan: Codable, Equatable {
    var days: [Int: [RoomType]] = [:]

    var isEmpty: Bool { days.values.allSatisfy(\.isEmpty) }

    func rooms(onWeekday weekday: Int) -> [RoomType] {
        RoomType.allCases.filter { (days[weekday] ?? []).contains($0) }
    }

    func rooms(on date: Date, calendar: Calendar = .current) -> [RoomType] {
        rooms(onWeekday: calendar.component(.weekday, from: date))
    }
}

/// Every version of the plan with the day it started, so reports for
/// past weeks use the plan that was in place then, not today's.
nonisolated struct PlanHistory: Codable, Equatable {
    struct Version: Codable, Equatable {
        var start: Date
        var plan: WeeklyPlan
    }

    var versions: [Version] = []

    /// The plan in use now.
    var current: WeeklyPlan { versions.last?.plan ?? WeeklyPlan() }

    /// The first day any plan existed, or nil if there's never been one.
    var firstDay: Date? { versions.first?.start }

    /// The plan in place on `date` (nil before the first plan).
    func plan(on date: Date, calendar: Calendar = .current) -> WeeklyPlan? {
        let day = calendar.startOfDay(for: date)
        return versions.last { $0.start <= day }?.plan
    }

    /// Planned rooms for that date.
    func rooms(on date: Date, calendar: Calendar = .current) -> [RoomType] {
        plan(on: date, calendar: calendar)?.rooms(on: date, calendar: calendar) ?? []
    }

    /// Saves a new plan from today on. Edits made on the same day replace
    /// that day's version instead of piling up.
    mutating func update(_ plan: WeeklyPlan, now: Date = .now, calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        if let last = versions.last, last.start == today {
            versions[versions.count - 1].plan = plan
        } else {
            versions.append(Version(start: today, plan: plan))
        }
    }
}

/// Stores the plan history in UserDefaults as JSON (small, no server).
nonisolated enum PlanStore {
    static let key = "planHistory"

    static func decode(_ data: Data) -> PlanHistory {
        (try? JSONDecoder().decode(PlanHistory.self, from: data)) ?? PlanHistory()
    }

    static func encode(_ history: PlanHistory) -> Data {
        (try? JSONEncoder().encode(history)) ?? Data()
    }

    static var history: PlanHistory {
        decode(UserDefaults.standard.data(forKey: key) ?? Data())
    }
}
