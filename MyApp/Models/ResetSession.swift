import UIKit

/// One room reset in progress, from the before photo to the result.
@Observable
final class ResetSession: Identifiable {
    enum Stage: Equatable {
        /// Camera is open for the before photo.
        case capture
        /// The on-device model is turning the photo into jobs.
        case findingJobs
        /// The user picks the room type (no AI, or the AI step failed).
        case pickRoom
        /// Jobs and timer.
        case working
        /// Asking for the after photo.
        case after
        /// Camera is open for the after photo.
        case afterCapture
        /// Before and after, side by side.
        case result
    }

    let id = UUID()
    var stage: Stage
    var before: UIImage?
    var after: UIImage?
    var room: RoomType?
    /// Set when the reset was started from "Up next": the room is already chosen.
    var preferredRoom: RoomType?
    /// The room the on-device model guessed from the photo, shown
    /// highlighted on the room picker for the user to confirm.
    var guessedRoom: RoomType?
    /// Jobs the model suggested from the photo, used once the room is confirmed.
    var photoJobs: [Job]?
    var jobs: [Job] = []
    /// Start and planned end of the 10 minutes.
    var timer: ClosedRange<Date>?
    /// When the user stopped working (tapped "Take After Photo").
    var stoppedAt: Date?
    /// Where the jobs came from.
    var source: JobSource = .checklist
    /// Shown on the room picker when the AI step didn't work out.
    var notice: LocalizedStringResource?
    /// The running photo-to-jobs request, so it can be cancelled.
    @ObservationIgnored var findTask: Task<Void, Never>?

    init(stage: Stage, before: UIImage? = nil, preferredRoom: RoomType? = nil) {
        self.stage = stage
        self.before = before
        self.preferredRoom = preferredRoom
    }
}

nonisolated enum JobSource {
    /// Jobs suggested from the photo by the on-device model.
    case photo
    /// Jobs picked from the built-in checklist.
    case checklist
}

/// A finished reset, shown on the Result screen and on Home.
/// Kept in memory for now; saved to disk in phase 4.
struct ResetResult: Identifiable {
    let id: UUID
    let room: RoomType
    let before: UIImage
    let after: UIImage?
    let jobsDone: Int
    let jobsTotal: Int
    let timeUsed: Duration
    let date: Date
}
