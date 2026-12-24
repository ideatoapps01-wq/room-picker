import Foundation

/// One small, physical task the user can finish in a minute or two.
struct Job: Identifiable, Hashable {
    let id: UUID
    var text: String
    var isDone: Bool

    init(id: UUID = UUID(), text: String, isDone: Bool = false) {
        self.id = id
        self.text = text
        self.isDone = isDone
    }
}
