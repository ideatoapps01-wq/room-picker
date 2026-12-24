import SwiftUI

/// "Which room is this?" Shown after the before photo on the no-AI path.
/// Same layout as the Reset screen: photo on top, then big room tiles.
struct RoomPickerView: View {
    var photo: UIImage?
    var suggested: RoomType
    /// Optional note, e.g. when the photo step fell back to this list.
    var notice: LocalizedStringResource? = nil
    var onPick: (RoomType) -> Void
    var onCancel: () -> Void

    @ScaledMetric(relativeTo: .headline) private var tileHeight: CGFloat = 92

    private let columns = [GridItem(.adaptive(minimum: 150), spacing: Theme.Spacing.s)]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                ResetHeader(photo: photo.map { Image(uiImage: $0) })

                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    if let notice {
                        Text(notice)
                            .font(.subheadline.bold())
                            .foregroundStyle(.secondary)
                    }
                    Text("Which room is this?")
                        .font(.largeTitle.bold())
                    Text("You'll get five quick jobs for it.")
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, Theme.Spacing.m)

                LazyVGrid(columns: columns, spacing: Theme.Spacing.s) {
                    ForEach(RoomType.allCases) { room in
                        tile(for: room)
                    }
                }
                .padding(.horizontal, Theme.Spacing.m)
                .padding(.bottom, Theme.Spacing.l)
            }
        }
        .ignoresSafeArea(edges: .top)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", systemImage: "xmark") { onCancel() }
            }
        }
    }

    private func tile(for room: RoomType) -> some View {
        Button {
            onPick(room)
        } label: {
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                Image(systemName: room.symbolName)
                    .font(.title2)
                    .foregroundStyle(Theme.accent)
                    .accessibilityHidden(true)
                Spacer(minLength: 0)
                Text(room.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.leading)
            }
            .padding(.vertical, Theme.Spacing.xs)
            .frame(maxWidth: .infinity, minHeight: tileHeight, alignment: .leading)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.roundedRectangle(radius: 20))
        .tint(.secondary)
        .accessibilityHint(room == suggested ? Text("Suggested") : Text(verbatim: ""))
    }
}

#Preview {
    NavigationStack {
        RoomPickerView(photo: nil, suggested: .garage, onPick: { _ in }, onCancel: {})
    }
}
