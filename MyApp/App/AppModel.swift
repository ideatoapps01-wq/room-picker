import SwiftUI
import UIKit


/// Runs the reset flow and saves finished resets to `ResetStore`.
@Observable
final class AppModel {
    /// The reset in progress, shown full screen over Home.
    var session: ResetSession?
    /// The reset just finished, shown on the Result screen.
    private(set) var lastResult: ResetResult?
    /// The per-job photo check for the result screen.
    private(set) var photoCheck: PhotoCheck = .none
    private var checkTask: Task<Void, Never>?

    let store: ResetStore
    let access = SubscriptionAccess(productIDs: Plans.productIDs)

    /// The paywall sheet on Home.
    var isShowingPaywall = false
    /// Free resets left; kept here so SwiftUI updates when it changes.
    private(set) var freeResetsLeft = FreeResets.remaining

    /// Subscribed, or still has free resets. While StoreKit hasn't
    /// answered yet, don't block anyone.
    var canStartReset: Bool {
        access.isSubscribed || freeResetsLeft > 0 || !access.hasChecked
    }

    static let resetLength: TimeInterval = 10 * 60

    init(store: ResetStore) {
        #if DEBUG
        FreeResets.resetIfRequested()
        #endif
        self.store = store
        freeResetsLeft = FreeResets.remaining
    }

    /// Jobs used in the last few resets, so new resets avoid repeats.
    private var recentJobs: [String] {
        Insights.recentJobs(store.records().map(\.jobTexts))
    }

    /// Among the user's rooms, the one not reset for the longest.
    var suggestedRoom: RoomType {
        Insights.suggestedRoom(resets: store.records().map { ($0.room, $0.finishedAt) },
                               among: MyRooms.current)
    }

    private let suggester = JobSuggester()
    private let checker = JobChecker()

    // MARK: Starting

    /// Opens the camera for the before photo, and gets the model ready
    /// while the user frames the shot.
    /// `room` is set when started from "Up next", so no room picker.
    func startWithCamera(room: RoomType? = nil) {
        guard checkCanStart() else { return }
        suggester.prewarm()
        session = ResetSession(stage: .capture, preferredRoom: room)
    }

    /// Starts a reset from a photo the user already has.
    func start(with photo: UIImage, room: RoomType? = nil) {
        guard checkCanStart() else { return }
        session = ResetSession(stage: .findingJobs, before: photo, preferredRoom: room)
        findJobs()
    }

    /// Shows the paywall instead of starting when the free resets are used up.
    func checkCanStart() -> Bool {
        if canStartReset { return true }
        isShowingPaywall = true
        return false
    }

    /// Camera returned the before photo.
    func setBefore(_ photo: UIImage) {
        session?.before = photo
        findJobs()
    }

    /// Asks the on-device model for jobs. Phones without it, and any
    /// failure or slow answer, go to the room picker instead.
    private func findJobs() {
        guard let session, let photo = session.before else { return }
        guard suggester.isAvailable else {
            if let room = session.preferredRoom { choose(room) } else { session.stage = .pickRoom }
            return
        }
        session.stage = .findingJobs
        let recent = Set(recentJobs)
        session.findTask = Task {
            let suggestion = await suggester.suggest(for: photo, avoiding: recent)
            // Ignore late answers if the user moved on.
            guard !Task.isCancelled, self.session === session, session.stage == .findingJobs else { return }
            if let suggestion, let room = session.preferredRoom {
                // A room chosen from "Up next" wins over the model's guess.
                begin(room: room, jobs: suggestion.jobs, source: .photo)
            } else if let suggestion {
                // Ask the user to confirm the room, with the guess highlighted.
                session.guessedRoom = suggestion.room
                session.photoJobs = suggestion.jobs
                session.stage = .pickRoom
            } else if let room = session.preferredRoom {
                choose(room)
            } else {
                session.notice = "Let's use a quick list instead."
                session.stage = .pickRoom
            }
        }
    }

    /// "Use a quick list" tapped while the model is working.
    func useChecklistInstead() {
        session?.findTask?.cancel()
        if let room = session?.preferredRoom { choose(room) } else { session?.stage = .pickRoom }
    }

    /// Room chosen: pick five jobs from the checklist.
    /// Room chosen (or confirmed). Jobs from the photo if the model made
    /// some, since they describe what's in the photo whatever the room is
    /// called; otherwise five from the room's checklist.
    func choose(_ room: RoomType) {
        if let photoJobs = session?.photoJobs {
            begin(room: room, jobs: photoJobs, source: .photo)
        } else {
            begin(room: room, jobs: Checklist.pick(for: room, avoiding: Set(recentJobs)), source: .checklist)
        }
    }

    /// Shows the jobs and starts the 10 minutes.
    private func begin(room: RoomType, jobs: [Job], source: JobSource) {
        guard let session else { return }
        session.room = room
        session.jobs = jobs
        session.source = source
        let now = Date.now
        session.timer = now...now.addingTimeInterval(Self.resetLength)
        session.stage = .working
        // The reset counts once its timer starts (subscribers aren't counted).
        if !access.isSubscribed {
            FreeResets.recordUse()
            freeResetsLeft = FreeResets.remaining
        }
        Task { await ReminderScheduler.scheduleTimeUp(at: now.addingTimeInterval(Self.resetLength)) }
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
        ReminderScheduler.cancelTimeUp()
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
        session?.findTask?.cancel()
        checkTask?.cancel()
        photoCheck = .none
        session = nil
        ReminderScheduler.cancelTimeUp()
    }

    private func finish() {
        guard let session, let room = session.room, let before = session.before,
              let timer = session.timer else { return }
        let stopped = min(session.stoppedAt ?? .now, timer.upperBound)
        let seconds = max(0, stopped.timeIntervalSince(timer.lowerBound))

        let result = ResetResult(
            id: session.id,
            room: room,
            before: before,
            after: session.after,
            jobsDone: session.jobs.filter(\.isDone).count,
            jobsTotal: session.jobs.count,
            timeUsed: .seconds(Int(seconds.rounded())),
            date: .now
        )
        lastResult = result
        session.stage = .result
        checkJobs(in: result, jobs: session.jobs.map(\.text))

        let jobTexts = session.jobs.map(\.text)
        let source = session.source
        Task {
            await store.save(result, startedAt: timer.lowerBound, jobTexts: jobTexts, source: source)
            await refreshReminders()
        }
    }

    /// Asks the on-device model which jobs look done in the after photo.
    private func checkJobs(in result: ResetResult, jobs: [String]) {
        checkTask?.cancel()
        guard let after = result.after else {
            photoCheck = .none
            return
        }
        guard checker.isAvailable else {
            photoCheck = .unavailable
            return
        }
        photoCheck = .checking
        checkTask = Task {
            let check = await checker.check(before: result.before, after: after, jobs: jobs)
            guard !Task.isCancelled, lastResult?.id == result.id else { return }
            withAnimation { photoCheck = check ?? .failed }
        }
    }

    // MARK: History and reminders

    func delete(_ record: ResetRecord) {
        store.delete(record)
        Task { await refreshReminders() }
    }

    func deleteAll() {
        store.deleteAll()
        Task { await refreshReminders() }
    }

    /// Reschedules the next 7 days of reminders from current settings.
    func refreshReminders() async {
        let defaults = UserDefaults.standard
        let records = store.records()
        await ReminderScheduler.reschedule(
            enabled: defaults.bool(forKey: ReminderScheduler.enabledKey),
            minutes: defaults.object(forKey: ReminderScheduler.minutesKey) as? Int ?? ReminderScheduler.defaultMinutes,
            nextRoom: suggestedRoom,
            didResetToday: Insights.didResetToday(finishDates: records.map(\.finishedAt))
        )
    }
}

#if DEBUG
extension AppModel {
    /// An empty in-memory model, for previews.
    static var preview: AppModel { AppModel(store: ResetStore(inMemory: true)) }

    /// An in-memory model with a few saved resets, for previews.
    static func previewWithHistory() async -> AppModel {
        let model = preview
        guard let photo = UIImage(named: "SampleRoom") else { return model }
        let calendar = Calendar.current
        for (offset, room) in [(0, RoomType.garage), (1, .kitchen), (2, .desk)] {
            let date = calendar.date(byAdding: .day, value: -offset, to: .now) ?? .now
            let result = ResetResult(id: UUID(), room: room, before: photo, after: offset == 2 ? nil : photo,
                                     jobsDone: 5 - offset, jobsTotal: 5, timeUsed: .seconds(432), date: date)
            await model.store.save(result, startedAt: date, jobTexts: Checklist.pick(for: room).map(\.text), source: .checklist)
        }
        return model
    }
}
#endif
