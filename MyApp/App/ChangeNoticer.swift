import FoundationModels
import OSLog
import UIKit

/// Compares the before and after photos with Apple's on-device model and
/// writes one or two warm lines about what visibly improved.
///
/// Privacy: on device only (`SystemLanguageModel`); photos never leave
/// the iPhone. Kindness: it only ever praises. It never says a job wasn't
/// done, and if the model is unsure, unavailable, slow, or says anything
/// that isn't clearly kind, the app shows nothing extra.
final class ChangeNoticer {
    static let timeLimit: Duration = .seconds(15)

    private let model = SystemLanguageModel.default
    private let logger = Logger(subsystem: "com.ideatoapps.roomreset", category: "ChangeNoticer")

    var isAvailable: Bool { JobSuggester.canReadPhotos }

    /// One or two kind lines, or nil to show nothing.
    func notice(before: UIImage, after: UIImage, jobs: [String]) async -> [String]? {
        guard isAvailable else { return nil }
        return await withTaskGroup(of: [String]?.self) { group in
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

    private func generate(before: UIImage, after: UIImage, jobs: [String]) async -> [String]? {
        let session = LanguageModelSession(instructions: Self.instructions)
        do {
            // Job texts come from our own checklist or our filtered
            // suggestions, never typed by the user, and stay in the prompt.
            let response = try await session.respond(generating: VisibleChanges.self) {
                "The first photo is before the tidy-up. The second photo is after."
                Attachment(before)
                Attachment(after)
                "The user worked on these jobs: \(jobs.joined(separator: "; "))."
            }
            let content = response.content
            guard content.sameSpot, content.looksTidier else { return nil }
            let lines = content.changes.map(Self.normalized).filter(Self.isKind)
            return lines.isEmpty ? nil : Array(lines.prefix(2))
        } catch is CancellationError {
            return nil
        } catch {
            logger.info("No change note: \(String(describing: error), privacy: .public)")
            return nil
        }
    }

    /// Fixed text only. Nothing from the user goes in here.
    private static let instructions = Instructions {
        """
        You look at two photos of the same spot, taken before and after a \
        ten-minute tidy-up, and tell the user what visibly improved.

        Rules:
        - Only mention improvements you can clearly see in the after photo.
        - Never say something wasn't done, is still messy, or could be better.
        - Never mention people, faces, pets, documents, mail, screens, \
        medicine or other private things.
        - One or two short, warm sentences, each at most twelve words.
        - Plain and specific, like "The desk surface is clear now." \
        No exclamation marks.
        - If the photos show different places, or you can't see a clear \
        improvement, say so in the yes/no fields.

        Respond in English.
        """
    }

    // MARK: Filter

    /// Short negative or grading words, matched exactly (so "now" is fine).
    private static let blockedWords: Set<String> = [
        "no", "not", "never", "nothing", "yet", "but", "still", "however", "although",
        "should", "need", "needs", "could", "would", "left", "missed", "almost", "nearly",
        "t", // the end of "didn't", "isn't", "wasn't"
    ]

    /// Unkind, negative or private word starts, matched as prefixes.
    private static let blockedPrefixes: [String] = [
        // Negative
        "remain", "unfinish", "incomplete",
        // Unkind
        "mess", "dirty", "gross", "disgust", "filth", "lazy", "pigsty", "clutter", "chaos",
        // People and private things
        "person", "people", "face", "child", "baby", "kid", "pet", "dog", "cat", "mail", "letter",
        "document", "paper", "medicine", "medication", "pill", "screen", "photo",
    ]

    static func isKind(_ text: String) -> Bool {
        let words = text.lowercased().split { !$0.isLetter }.map(String.init)
        guard (3...14).contains(words.count), !text.contains("!") else { return false }
        return !words.contains { word in
            blockedWords.contains(word) || blockedPrefixes.contains { word.hasPrefix($0) }
        }
    }

    static func normalized(_ text: String) -> String {
        var result = text.trimmingCharacters(in: .whitespacesAndNewlines.union(.init(charactersIn: "-•*")))
        guard let first = result.first else { return result }
        result = first.uppercased() + result.dropFirst()
        if !result.hasSuffix(".") { result += "." }
        return result
    }
}

/// What the model returns. The yes/no checks come first so the model
/// decides them before writing anything.
@Generable
struct VisibleChanges {
    @Guide(description: "True if both photos show the same place")
    let sameSpot: Bool

    @Guide(description: "True if the after photo looks clearly tidier than the before photo")
    let looksTidier: Bool

    @Guide(description: "Warm sentences about what visibly improved", .count(1...2))
    let changes: [String]
}
