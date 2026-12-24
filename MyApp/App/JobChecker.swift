import FoundationModels
import OSLog
import UIKit

/// Compares the before and after photos with Apple's on-device model and
/// says, for each job, whether it looks done in the after photo.
///
/// Privacy: on device only (`SystemLanguageModel`); photos never leave
/// the iPhone. The wording stays neutral ("Not done yet", never "you
/// didn't"), and the model is told to answer "can't tell" rather than
/// guess, because many jobs (wiping, sorting inside a drawer) don't show
/// in a photo.
final class JobChecker {
    static let timeLimit: Duration = .seconds(25)

    private let logger = Logger(subsystem: "com.ideatoapps.roomreset", category: "JobChecker")

    var isAvailable: Bool { JobSuggester.canReadPhotos }

    /// The check result, or nil if the model failed or was too slow.
    func check(before: UIImage, after: UIImage, jobs: [String]) async -> PhotoCheck? {
        guard isAvailable else { return nil }
        return await withTaskGroup(of: PhotoCheck?.self) { group in
            group.addTask { await self.generate(before: before, after: after, jobs: jobs) }
            group.addTask {
                try? await Task.sleep(for: Self.timeLimit)
                return nil
            }
            let first = await group.next() ?? nil
            group.cancelAll()
            return first
        }
    }

    private func generate(before: UIImage, after: UIImage, jobs: [String]) async -> PhotoCheck? {
        let session = LanguageModelSession(instructions: Self.instructions)
        // Job texts come from our checklist or our filtered suggestions,
        // never typed by the user, and stay in the prompt.
        let list = jobs.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n")
        do {
            let response = try await session.respond(generating: JobCheckOutput.self) {
                "The first photo is before the tidy-up. The second photo is after."
                Attachment(before)
                Attachment(after)
                "Check each of these jobs:\n\(list)"
            }
            let output = response.content
            guard output.sameSpot else { return .differentSpots }

            // Map answers back to jobs by number; anything missing is "can't tell".
            var statuses = Array(repeating: JobStatus.cantTell, count: jobs.count)
            for answer in output.jobs where (1...jobs.count).contains(answer.number) {
                statuses[answer.number - 1] = answer.status
            }
            return .checked(zip(jobs, statuses).map { CheckedJob(text: $0, status: $1) })
        } catch is CancellationError {
            return nil
        } catch {
            logger.info("Photo check failed: \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    /// Fixed text only. Nothing from the user goes in here.
    private static let instructions = Instructions {
        """
        You compare two photos of the same spot, taken before and after a \
        ten-minute tidy-up, and check a short list of tidying jobs.

        For each job, answer:
        - done: the after photo clearly shows the job was done.
        - notDone: the after photo clearly shows the job was not done yet.
        - cantTell: you can't see it well enough in the photos, or the job \
        isn't something a photo can show (for example wiping or dusting).

        Only answer done or notDone when you are sure. Otherwise answer cantTell.
        If the two photos show different places, set sameSpot to false.
        Never mention people, faces, pets, documents or other private things.
        """
    }
}

// MARK: - Results

@Generable
enum JobStatus: Equatable {
    case done, notDone, cantTell
}

struct CheckedJob: Equatable, Hashable {
    let text: String
    let status: JobStatus
}

/// What the result screen shows below the photos.
enum PhotoCheck: Equatable {
    /// No after photo: nothing to compare.
    case none
    case checking
    case checked([CheckedJob])
    case differentSpots
    /// This iPhone can't read photos (no Apple Intelligence, or another language).
    case unavailable
    /// The model failed or took too long.
    case failed
}

// MARK: - Generable output

@Generable
struct JobCheckOutput {
    @Guide(description: "True if both photos show the same place")
    let sameSpot: Bool

    @Guide(description: "One answer for each job in the list, in order")
    let jobs: [JobAnswer]
}

@Generable
struct JobAnswer {
    @Guide(description: "The job's number from the list")
    let number: Int

    let status: JobStatus
}
