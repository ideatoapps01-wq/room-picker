import Foundation

// Sample data used by previews and the temporary test screen.
// Replaced by the real checklist in the next step of phase 2.

extension Job {
    /// Jobs that match the SampleRoom preview photo (a cluttered garage).
    static let garageSamples: [Job] = [
        Job(text: "Put loose trash in a bag"),
        Job(text: "Stack the loose tiles in one pile"),
        Job(text: "Gather the small bits of pipe"),
        Job(text: "Line the bricks up by the wall"),
        Job(text: "Sweep the path in front"),
    ]

    /// Spare jobs used by "Swap" in previews.
    static let spares: [String] = [
        "Pick up anything plastic",
        "Coil the loose wire hoops together",
        "Put the empty bottles in one place",
        "Clear one patch of floor",
        "Group the wooden boards by size",
    ]

    /// Garage samples with the first two jobs already ticked.
    static var garageSamplesPartlyDone: [Job] {
        var jobs = garageSamples
        jobs[0].isDone = true
        jobs[1].isDone = true
        return jobs
    }

    /// Replaces the job with the given id with a spare one (preview only).
    static func swap(_ id: Job.ID, in jobs: inout [Job]) {
        guard let index = jobs.firstIndex(where: { $0.id == id }) else { return }
        let used = Set(jobs.map(\.text))
        if let spare = spares.first(where: { !used.contains($0) }) {
            jobs[index] = Job(text: spare)
        }
    }
}

extension ClosedRange where Bound == Date {
    /// A 10-minute timer with 7:42 left, for previews.
    static var previewTimer: ClosedRange<Date> {
        let start = Date.now.addingTimeInterval(-138)
        return start...start.addingTimeInterval(600)
    }

    /// A fresh 10-minute timer starting now.
    static var tenMinutesFromNow: ClosedRange<Date> {
        Date.now...Date.now.addingTimeInterval(600)
    }
}
