import Foundation
import Testing
@testable import MyApp

/// The plain daily streak (no weekly plan).
struct StreakTests {
    let calendar = TestCalendar.calendar
    // Thursday, December 24, 2026.
    let now = TestCalendar.day(2026, 12, 24)

    @Test func noResetsIsZero() {
        #expect(Insights.streak(finishDates: [], now: now, calendar: calendar) == 0)
    }

    @Test func countsDaysInARowEndingToday() {
        let dates = [24, 23, 22].map { TestCalendar.day(2026, 12, $0) }
        #expect(Insights.streak(finishDates: dates, now: now, calendar: calendar) == 3)
    }

    @Test func stillAliveUntilTodayEnds() {
        // Nothing yet today, but yesterday and the day before count.
        let dates = [23, 22].map { TestCalendar.day(2026, 12, $0) }
        #expect(Insights.streak(finishDates: dates, now: now, calendar: calendar) == 2)
    }

    @Test func aGapEndsTheStreak() {
        let dates = [24, 22, 21].map { TestCalendar.day(2026, 12, $0) }
        #expect(Insights.streak(finishDates: dates, now: now, calendar: calendar) == 1)
    }

    @Test func severalResetsOnOneDayCountOnce() {
        let dates = [TestCalendar.day(2026, 12, 24, hour: 8), TestCalendar.day(2026, 12, 24, hour: 20)]
        #expect(Insights.streak(finishDates: dates, now: now, calendar: calendar) == 1)
    }

    @Test func didResetToday() {
        #expect(Insights.didResetToday(finishDates: [TestCalendar.day(2026, 12, 24, hour: 7)], now: now, calendar: calendar))
        #expect(!Insights.didResetToday(finishDates: [TestCalendar.day(2026, 12, 23)], now: now, calendar: calendar))
    }
}

/// "Up next": the room not reset for the longest.
struct SuggestedRoomTests {
    @Test func picksARoomNeverReset() {
        let resets: [(room: RoomType, date: Date)] = [(.kitchen, TestCalendar.day(2026, 12, 24))]
        #expect(Insights.suggestedRoom(resets: resets, among: [.kitchen, .desk]) == .desk)
    }

    @Test func picksTheOldestReset() {
        let resets: [(room: RoomType, date: Date)] = [
            (.kitchen, TestCalendar.day(2026, 12, 20)),
            (.desk, TestCalendar.day(2026, 12, 23)),
            (.kitchen, TestCalendar.day(2026, 12, 24)),
        ]
        #expect(Insights.suggestedRoom(resets: resets, among: [.kitchen, .desk]) == .desk)
    }

    @Test func onlySuggestsMyRooms() {
        let room = Insights.suggestedRoom(resets: [], among: [.garage])
        #expect(room == .garage)
    }
}
