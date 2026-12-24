import FoundationModels
import OSLog
import UIKit

/// Turns a room photo into five jobs with Apple's on-device model.
///
/// Privacy: this only ever uses `SystemLanguageModel`, which runs on the
/// iPhone. The photo never leaves the device (no Private Cloud Compute).
/// Any problem returns nil, and the app falls back to the checklist.
final class JobSuggester {
    struct Suggestion {
        let room: RoomType
        let jobs: [Job]
    }

    /// How long to wait before falling back to the checklist (PLAN.md §4.6).
    static let timeLimit: Duration = .seconds(15)

    private let model = SystemLanguageModel.default
    private var warmSession: LanguageModelSession?
    private let logger = Logger(subsystem: "com.ideatoapps.roomreset", category: "JobSuggester")

    /// True when this iPhone can turn photos into jobs right now.
    var isAvailable: Bool { Self.canReadPhotos }

    /// True when the on-device model is ready and can read images in this
    /// language. Shared with `ChangeNoticer`.
    static var canReadPhotos: Bool {
        #if DEBUG
        // Lets the simulator and UI tests force the no-AI path.
        if ProcessInfo.processInfo.arguments.contains("-forceChecklist") { return false }
        #endif
        let model = SystemLanguageModel.default
        guard case .available = model.availability else { return false }
        return model.capabilities.contains(.vision) && model.supportsLocale()
    }

    /// Loads the model while the camera is open, so the answer comes faster.
    func prewarm() {
        guard isAvailable, warmSession == nil else { return }
        let session = makeSession()
        session.prewarm()
        warmSession = session
    }

    /// Five safe jobs for the photo, or nil to use the checklist instead.
    func suggest(for photo: UIImage, avoiding recent: Set<String>) async -> Suggestion? {
        guard isAvailable else { return nil }
        let session = warmSession ?? makeSession()
        warmSession = nil  // One photo per session keeps the context small.

        return await withTaskGroup(of: Suggestion?.self) { group in
            group.addTask { await self.generate(with: session, photo: photo, avoiding: recent) }
            group.addTask {
                try? await Task.sleep(for: Self.timeLimit)
                return nil
            }
            // Whichever finishes first wins; the other is cancelled.
            let first = await group.next() ?? nil
            group.cancelAll()
            if first == nil { self.logger.info("No suggestion; using the checklist.") }
            return first
        }
    }

    private func generate(with session: LanguageModelSession, photo: UIImage,
                          avoiding recent: Set<String>) async -> Suggestion? {
        do {
            let response = try await session.respond(generating: PhotoJobs.self) {
                "Suggest five quick tidying jobs for the spot in this photo."
                Attachment(photo)
            }
            let room = response.content.room.roomType
            let jobs = JobSafety.cleaned(response.content.jobs, for: room, avoiding: recent)
            return Suggestion(room: room, jobs: jobs)
        } catch let error as LanguageModelError {
            switch error {
            case .guardrailViolation, .refusal:
                logger.info("Model declined this photo.")
            case .contextSizeExceeded, .rateLimited, .timeout, .unsupportedLanguageOrLocale:
                logger.info("Model couldn't answer: \(String(describing: error), privacy: .public)")
            default:
                logger.error("Model error: \(String(describing: error), privacy: .public)")
            }
            return nil
        } catch is CancellationError {
            return nil
        } catch {
            // Includes asset and parsing errors.
            logger.error("Suggestion failed: \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    private func makeSession() -> LanguageModelSession {
        LanguageModelSession(instructions: Self.instructions)
    }

    /// Fixed text only. Nothing from the user goes in here.
    private static let instructions = Instructions {
        """
        You help a user tidy one messy spot in ten minutes. You look at a photo \
        of the spot and suggest five small, physical jobs that each take a \
        minute or two.

        Rules for every job:
        - One short sentence of at most eight words, starting with a verb.
        - About objects and surfaces you can see in the photo.
        - Never suggest cleaning products, chemicals or sprays.
        - Never suggest lifting or moving heavy furniture, or climbing.
        - Never mention sockets, cables, wires, or the inside of appliances.
        - Never mention people, faces, pets, documents, mail, screens, \
        medicine or other private things.
        - Never judge the room or the user. Be calm and kind.

        Start with the easiest job. Respond in English.
        """
    }
}

// MARK: - Generable output

/// What the model returns. Property names and order guide the model.
@Generable
struct PhotoJobs {
    let room: PhotoRoom

    @Guide(description: "Small physical tidying jobs, easiest first", .count(5))
    let jobs: [String]
}

/// Mirrors `RoomType` so the model can only pick a room we have a list for.
@Generable
enum PhotoRoom {
    case kitchen, bedroom, bathroom, livingRoom, desk, garage, entryway, laundry

    var roomType: RoomType {
        switch self {
        case .kitchen: .kitchen
        case .bedroom: .bedroom
        case .bathroom: .bathroom
        case .livingRoom: .livingRoom
        case .desk: .desk
        case .garage: .garage
        case .entryway: .entryway
        case .laundry: .laundry
        }
    }
}
