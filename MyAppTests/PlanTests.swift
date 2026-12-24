import Foundation
import Testing
@testable import MyApp

/// Weekly plan, plan history, the plan streak and reports.
struct PlanTests {
    let calendar = TestCalendar.calendar
    // Thursday, December 24, 2026. Weekdays: 1 = Sunday … 7 = Saturday.
    let now = TestCalendar.day(2026, 12, 24)

    /// Kitchen on Mon/Wed/Fri, desk on Tue/Thu, weekends free.
    var plan: WeeklyPlan {
        WeeklyPlan(days: [2: [.kitchen], 3: [.desk], 4: [.kitchen], 5: [.desk], 6: [.kitchen]])
    }

    /// A plan that started on Monday, December 14.
    var history: PlanHistory {
        var history = PlanHistory()
        history.update(plan, now: TestCalendar.day(2026, 12, 14), calendar: calendar)
        return history
    }

    // MARK: Plan and history

    @Test func roomsForAWeekday() {
        #expect(plan.rooms(on: TestCalendar.day(2026, 12, 21), calendar: calendar) == [.kitchen]) // Monday
        #expect(plan.rooms(on: TestCalendar.day(2026, 12, 20), calendar: calendar).isEmpty)      // Sunday
    }

    @Test func emptyPlan() {
        #expect(WeeklyPlan().isEmpty)
        #expect(WeeklyPlan(days: [2: []]).isEmpty)
        #expect(!plan.isEmpty)
    }

    @Test func editingThePlanDoesNotRewriteThePast() {
        var history = history
        var newPlan = plan
        newPlan.days[2] = [.garage]
        history.update(newPlan, now: TestCalendar.day(2026, 12, 21), calendar: calendar)

        #expect(history.rooms(on: TestCalendar.day(2026, 12, 14), calendar: calendar) == [.kitchen])
        #expect(history.rooms(on: TestCalendar.day(2026, 12, 21), calendar: calendar) == [.garage])
        #expect(history.plan(on: TestCalendar.day(2026, 12, 13), calendar: calendar) == nil)
    }

    @Test func editsOnTheSameDayReplaceEachOther() {
        var history = history
        history.update(WeeklyPlan(days: [2: [.desk]]), now: TestCalendar.day(2026, 12, 14, hour: 18), calendar: calendar)
        #expect(history.versions.count == 1)
        #expect(history.current.rooms(onWeekday: 2) == [.desk])
    }

    @Test func historySurvivesEncoding() {
        #expect(PlanStore.decode(PlanStore.encode(history)) == history)
        #expect(PlanStore.decode(Data()) == PlanHistory())
    }

    // MARK: Plan streak

    @Test func planStreakCountsCompletePlannedDays() {
        // Mon 21 kitchen, Tue 22 desk, Wed 23 kitchen all done; today (Thu) not yet.
        let resets: [(room: RoomType, date: Date)] = [
            (.kitchen, TestCalendar.day(2026, 12, 21)),
            (.desk, TestCalendar.day(2026, 12, 22)),
            (.kitchen, TestCalendar.day(2026, 12, 23)),
        ]
        #expect(Insights.planStreak(history: history, resets: resets, now: now, calendar: calendar) == 3)
    }

    @Test func restDaysDoNotBreakThePlanStreak() {
        // Fri 18 kitchen, weekend free, Mon 21 kitchen.
        let resets: [(room: RoomType, date: Date)] = [
            (.kitchen, TestCalendar.day(2026, 12, 18)),
            (.kitchen, TestCalendar.day(2026, 12, 21)),
        ]
        let monday = TestCalendar.day(2026, 12, 21, hour: 20)
        #expect(Insights.planStreak(history: history, resets: resets, now: monday, calendar: calendar) == 2)
    }

    @Test func aNotDonePlannedDayEndsThePlanStreak() {
        // Tue 22 desk not done.
        let resets: [(room: RoomType, date: Date)] = [
            (.kitchen, TestCalendar.day(2026, 12, 21)),
            (.kitchen, TestCalendar.day(2026, 12, 23)),
        ]
        #expect(Insights.planStreak(history: history, resets: resets, now: now, calendar: calendar) == 1)
    }

    @Test func withNoPlanTheDailyStreakIsUsed() {
        let resets: [(room: RoomType, date: Date)] = [
            (.garage, TestCalendar.day(2026, 12, 24)),
            (.garage, TestCalendar.day(2026, 12, 23)),
        ]
        #expect(Insights.planStreak(history: PlanHistory(), resets: resets, now: now, calendar: calendar) == 2)
    }

    // MARK: Reports

    @Test func weekReport() {
        // Week of Sun 20 – Sat 26; only up to today (Thu 24) is counted.
        let resets: [(room: RoomType, date: Date)] = [
            (.kitchen, TestCalendar.day(2026, 12, 21)),
            (.garage, TestCalendar.day(2026, 12, 22)), // extra; desk not done
            (.kitchen, TestCalendar.day(2026, 12, 23)),
            (.desk, TestCalendar.day(2026, 12, 24)),
        ]
        let report = Insights.report(from: TestCalendar.day(2026, 12, 20), to: TestCalendar.day(2026, 12, 26),
                                     history: history, resets: resets, now: now, calendar: calendar)
        #expect(report.days.count == 5)
        #expect(report.plannedCount == 4)
        #expect(report.doneCount == 3)
        #expect(report.extraCount == 1)
        #expect(report.plannedDays == 4)
        #expect(report.completeDays == 3)
        #expect(report.fraction == 0.75)

        let kitchen = report.rooms.first { $0.room == .kitchen }
        #expect(kitchen?.planned == 2)
        #expect(kitchen?.done == 2)
        let garage = report.rooms.first { $0.room == .garage }
        #expect(garage?.extra == 1)
    }

    @Test func daysBeforeThePlanAreMarked() {
        let result = Insights.dayResult(on: TestCalendar.day(2026, 12, 10), history: history, resets: [], calendar: calendar)
        #expect(result.beforePlan)
        #expect(!result.isPlanned)
    }

    @Test func emptyReportHasNoDivideByZero() {
        let report = Insights.report(from: TestCalendar.day(2026, 12, 19), to: TestCalendar.day(2026, 12, 20),
                                     history: history, resets: [], now: now, calendar: calendar)
        #expect(report.plannedCount == 0)
        #expect(report.fraction == 0)
    }
}
