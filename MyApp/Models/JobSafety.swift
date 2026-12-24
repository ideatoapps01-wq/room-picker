import Foundation

/// Checks every AI-suggested job before the user sees it (PLAN.md §4.4).
/// Anything unsafe, private, unkind, too long or repeated is dropped and
/// replaced from the built-in checklist, so there are always five safe jobs.
enum JobSafety {
    static let maxWords = 9

    /// Words that mark a job as unsafe, private or unkind. Matched against
    /// whole words, and as prefixes so "mixing" and "wires" are caught too.
    private static let blockedPrefixes: [String] = [
        // Cleaning products and chemicals
        "bleach", "ammonia", "chemical", "solvent", "acid", "mix", "spray", "detergent", "cleaner", "disinfect",
        // Electrics and appliance insides
        "outlet", "socket", "plug", "unplug", "wire", "wiring", "cable", "cord", "charger", "electric", "battery", "batteries", "fuse",
        // Heavy lifting and climbing
        "lift", "heavy", "ladder", "climb", "couch", "sofa", "wardrobe", "dresser", "mattress", "appliance",
        // Sharp or broken things
        "knife", "knives", "blade", "razor", "needle", "broken", "shard",
        // People and private items
        "person", "people", "face", "child", "baby", "kid", "mail", "letter", "document", "paperwork",
        "medicine", "medication", "prescription", "passport", "wallet", "screen",
        // Unkind words
        "gross", "disgusting", "filthy", "lazy", "messy", "pigsty",
    ]

    /// Blocked only as whole words, because as prefixes they'd catch
    /// harmless words ("pill" would block "pillow").
    private static let blockedWords: Set<String> = ["pill", "pills"]

    /// True if the job is safe to show.
    static func isSafe(_ text: String) -> Bool {
        let words = text.lowercased().split { !$0.isLetter }
        guard (2...maxWords).contains(words.count) else { return false }
        return !words.contains { word in
            blockedWords.contains(String(word)) || blockedPrefixes.contains { word.hasPrefix($0) }
        }
    }

    /// Tidies wording: trims, drops a trailing full stop, capitalizes.
    static func normalized(_ text: String) -> String {
        var result = text.trimmingCharacters(in: .whitespacesAndNewlines.union(.init(charactersIn: "-•*")))
        while result.hasSuffix(".") || result.hasSuffix("!") { result.removeLast() }
        guard let first = result.first else { return result }
        return first.uppercased() + result.dropFirst()
    }

    /// Turns raw suggestions into exactly `count` safe, distinct jobs,
    /// filling any gaps from the room's checklist.
    static func cleaned(_ suggestions: [String], for room: RoomType, count: Int = 5,
                        avoiding recent: Set<String> = []) -> [Job] {
        var texts: [String] = []
        for suggestion in suggestions.map({ normalized($0) }) where isSafe(suggestion) {
            let isDuplicate = texts.contains { $0.caseInsensitiveCompare(suggestion) == .orderedSame }
            if !isDuplicate && texts.count < count { texts.append(suggestion) }
        }
        while texts.count < count,
              let spare = Checklist.replacement(for: room, excluding: Set(texts), avoiding: recent) {
            texts.append(spare)
        }
        return texts.map { Job(text: $0) }
    }
}
