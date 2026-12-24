import Foundation
import Testing
@testable import MyApp

/// Built-in checklists and the safety filter for AI-suggested jobs.
@MainActor
struct ChecklistTests {
    @Test(arguments: RoomType.allCases)
    func alwaysFiveDistinctSafeJobs(room: RoomType) {
        let jobs = Checklist.pick(for: room)
        #expect(jobs.count == 5)
        #expect(Set(jobs.map(\.text)).count == 5)
        for job in jobs {
            #expect(JobSafety.isSafe(job.text), "Unsafe checklist job: \(job.text)")
        }
    }

    @Test(arguments: RoomType.allCases)
    func everyChecklistJobIsSafe(room: RoomType) {
        for text in Checklist.jobs(for: room).all {
            #expect(JobSafety.isSafe(text), "Unsafe checklist job: \(text)")
        }
    }

    @Test(arguments: RoomType.allCases)
    func startsWithAWarmUp(room: RoomType) {
        let jobs = Checklist.pick(for: room)
        #expect(Checklist.jobs(for: room).warmUps.contains(jobs[0].text))
    }

    @Test(arguments: RoomType.allCases)
    func avoidsRecentJobsWhenItCan(room: RoomType) {
        let main = Checklist.jobs(for: room).main
        // Mark all but four main jobs as recent; those four must be picked.
        let recent = Set(main.dropFirst(4))
        let picked = Set(Checklist.pick(for: room, avoiding: recent).dropFirst().map(\.text))
        #expect(picked == Set(main.prefix(4)))
    }

    @Test func swapNeverRepeatsAJobOnScreen() {
        let onScreen = Set(Checklist.pick(for: .kitchen).map(\.text))
        for _ in 0..<20 {
            let replacement = Checklist.replacement(for: .kitchen, excluding: onScreen)
            #expect(replacement != nil)
            #expect(!onScreen.contains(replacement ?? ""))
        }
    }
}

@MainActor
struct JobSafetyTests {
    @Test(arguments: [
        "Mix bleach with water",
        "Unplug the toaster",
        "Lift the sofa to sweep",
        "Sort the mail on the table",
        "Throw out the broken glass",
        "Clean up this disgusting mess",
        "Climb the ladder to dust",
        "Put the pills in the cabinet",
    ])
    func blocksUnsafeOrUnkindJobs(text: String) {
        #expect(!JobSafety.isSafe(text))
    }

    @Test(arguments: [
        "Put the shoes on the rack",
        "Stack the books on the shelf",
        "Fold the blanket on the bed",
        "Plump the pillows",
    ])
    func allowsSimpleJobs(text: String) {
        #expect(JobSafety.isSafe(text))
    }

    @Test func rejectsTooShortOrTooLong() {
        #expect(!JobSafety.isSafe("Tidy"))
        #expect(!JobSafety.isSafe("Put every single one of the cups back in the cupboard now"))
    }

    @Test func normalizesWording() {
        #expect(JobSafety.normalized("  - put the cups away. ") == "Put the cups away")
    }

    @Test func cleanedAlwaysGivesFiveDistinctSafeJobs() {
        let suggestions = [
            "Put the cups away",
            "put the cups away.",       // duplicate
            "Spray the counter",        // unsafe
            "Stack the plates",
        ]
        let jobs = JobSafety.cleaned(suggestions, for: .kitchen)
        #expect(jobs.count == 5)
        #expect(jobs[0].text == "Put the cups away")
        #expect(jobs[1].text == "Stack the plates")
        #expect(Set(jobs.map { $0.text.lowercased() }).count == 5)
        #expect(jobs.allSatisfy { JobSafety.isSafe($0.text) })
    }
}

struct MyRoomsTests {
    @Test func roundTripsInTheUsualOrder() {
        let raw = MyRooms.encode([.garage, .kitchen])
        #expect(MyRooms.decode(raw) == [.kitchen, .garage])
    }

    @Test func emptyOrUnknownMeansAllRooms() {
        #expect(MyRooms.decode("") == RoomType.allCases)
        #expect(MyRooms.decode("attic,cellar") == RoomType.allCases)
    }
}
