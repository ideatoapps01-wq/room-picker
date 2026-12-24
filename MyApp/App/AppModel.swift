import UIKit

/// Runs the reset flow. Everything lives in memory in phase 2;
/// history, streak and saving to disk arrive in phase 4.
@Observable
final class AppModel {
    /// The reset in progress, shown full screen over Home.
    var session: ResetSession?
    /// The most recent finished reset, shown on Home.
    private(set) var lastResult: ResetResult?

    /// Jobs used in the last few resets, so new resets avoid repeats.
    private var recentJobs: [String] = []
    private var lastReset: [RoomType: Date] = [:]

    static let resetLength: TimeInterval = 10 * 60

    /// The room not reset for the longest, or one never tried.
    var suggestedRoom: RoomType {
        RoomType.allCases.min { (lastReset[$0] ?? .distantPast) < (lastReset[$1] ?? .distantPast) } ?? .kitchen
    }

    // MARK: Starting

    /// Opens the camera for the before photo.
    func startWithCamera() {
        session = ResetSession(stage: .capture)
    }

    /// Starts a reset from a photo the user already has.
    func start(with photo: UIImage) {
        session = ResetSession(stage: .pickRoom, before: photo)
    }

    /// Camera returned the before photo.
    func setBefore(_ photo: UIImage) {
        guard let session else { return }
        session.before = photo
        session.stage = .pickRoom
    }

    /// Room chosen: pick five jobs and start the 10 minutes.
    func choose(_ room: RoomType) {
        guard let session else { return }
        session.room = room
        session.jobs = Checklist.pick(for: room, avoiding: Set(recentJobs))
        let now = Date.now
        session.timer = now...now.addingTimeInterval(Self.resetLength)
        session.stage = .working
    }

    // MARK: Working

    /// Replaces one job with another from the same room's list.
    func swap(_ id: Job.ID) {
        guard let session, let room = session.room,
              let index = session.jobs.firstIndex(where: { $0.id == id }) else { return }
        let onScreen = Set(session.jobs.map(\.text))
        if let text = Checklist.replacement(for: room, excluding: onScreen, avoiding: Set(recentJobs)) {
            session.jobs[index] = Job(text: text)
        }
    }

    /// "Take After Photo" tapped.
    func stopWorking() {
        guard let session else { return }
        session.stoppedAt = .now
        session.stage = .after
    }

    // MARK: Finishing

    func openAfterCamera() {
        session?.stage = .afterCapture
    }

    func closeAfterCamera() {
        session?.stage = .after
    }

    func setAfter(_ photo: UIImage) {
        session?.after = photo
        finish()
    }

    func skipAfter() {
        finish()
    }

    /// Leaves the reset without saving (End, or Cancel before the timer).
    func close() {
        session = nil
    }

    private func finish() {
        guard let session, let room = session.room, let before = session.before,
              let timer = session.timer else { return }
        let stopped = min(session.stoppedAt ?? .now, timer.upperBound)
        let seconds = max(0, stopped.timeIntervalSince(timer.lowerBound))

        lastResult = ResetResult(
            id: session.id,
            room: room,
            before: before,
            after: session.after,
            jobsDone: session.jobs.filter(\.isDone).count,
            jobsTotal: session.jobs.count,
            timeUsed: .seconds(Int(seconds.rounded())),
            date: .now
        )
        lastReset[room] = .now
        recentJobs = Array((session.jobs.map(\.text) + recentJobs).prefix(15))
        session.stage = .result
    }
}

#if DEBUG
extension AppModel {
    /// A model with one finished reset, for previews.
    static var previewWithResult: AppModel {
        let model = AppModel()
        if let photo = UIImage(named: "SampleRoom") {
            model.lastResult = ResetResult(
                id: UUID(), room: .garage, before: photo, after: photo,
                jobsDone: 5, jobsTotal: 5, timeUsed: .seconds(432), date: .now
            )
        }
        return model
    }
}
#endif
