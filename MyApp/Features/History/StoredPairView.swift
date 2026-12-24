import SwiftUI

/// A saved before/after pair, loaded from disk off the main thread.
/// Uses small thumbnails in lists and full photos on the detail screen.
struct StoredPairView: View {
    var record: ResetRecord
    var fullSize = false
    var cornerRadius: CGFloat = 16
    var showsCaptions = true

    /// Photos tagged with the record they belong to. If this view is
    /// reused for another record, the old photos are never shown.
    @State private var loaded: (id: UUID, before: UIImage, after: UIImage?)?

    var body: some View {
        Group {
            if let loaded, loaded.id == record.id {
                BeforeAfterPair(before: loaded.before, after: loaded.after,
                                cornerRadius: cornerRadius, showsCaptions: showsCaptions)
            } else {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.quaternary)
            }
        }
        .task(id: record.id) {
            let id = record.id
            guard loaded?.id != id, let before = await load(record.beforeFile) else { return }
            var after: UIImage?
            if let afterFile = record.afterFile {
                after = await load(afterFile)
            }
            loaded = (id, before, after)
        }
    }

    private func load(_ name: String) async -> UIImage? {
        fullSize ? await PhotoStore.load(name) : await PhotoStore.thumbnail(name)
    }
}
