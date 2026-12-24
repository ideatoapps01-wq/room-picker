import UIKit

/// One room reset in progress, from the before photo to the result.
@Observable
final class ResetSession: Identifiable {
    enum Stage: Equatable {
        /// Camera is open for the before photo.
        case capture
        /// Before photo taken; the user picks the room type.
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
    var jobs: [Job] = []
    /// Start and planned end of the 10 minutes.
    var timer: ClosedRange<Date>?
    /// When the user stopped working (tapped "Take After Photo").
    var stoppedAt: Date?

    init(stage: Stage, before: UIImage? = nil) {
        self.stage = stage
        self.before = before
    }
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
