import SwiftUI

/// "Which room is this?" Shown after every before photo (except resets
/// started from Up next). With Apple Intelligence, the room guessed from
/// the photo is highlighted so the user just confirms it.
/// Same layout as the Reset screen: photo on top, then big room tiles.
struct RoomPickerView: View {
    var photo: UIImage?
    var suggested: RoomType
    /// True when `suggested` is the model's guess from the photo.
    var guessedFromPhoto = false
    /// Optional note, e.g. when the photo step fell back to this list.
    var notice: LocalizedStringResource? = nil
    var onPick: (RoomType) -> Void
    var onCancel: () -> Void

    @ScaledMetric(relativeTo: .headline) private var tileHeight: CGFloat = 92

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Two or more columns normally. One column at accessibility text
    /// sizes, so names like "Bathroom" aren't hyphenated mid-word.
    private var columns: [GridItem] {
        dynamicTypeSize.isAccessibilitySize
            ? [GridItem(.flexible())]
            : [GridItem(.adaptive(minimum: 150), spacing: Theme.Spacing.s)]
    }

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
                    if guessedFromPhoto {
                        Text("It looks like \(Text(suggested.title).bold()). Tap it to continue, or pick another room.")
                            .foregroundStyle(.secondary)
                    } else {
                        Text("You'll get five quick jobs for it.")
                            .foregroundStyle(.secondary)
                    }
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
        let isGuess = guessedFromPhoto && room == suggested
        return Button {
            onPick(room)
        } label: {
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                HStack {
                    Image(systemName: room.symbolName)
                        .font(.title2)
                        .foregroundStyle(isGuess ? Color.white : Theme.accent)
                        .accessibilityHidden(true)
                    Spacer(minLength: 0)
                    if isGuess {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.white)
                            .accessibilityHidden(true)
                    }
                }
                Spacer(minLength: 0)
                Text(room.title)
                    .font(.headline)
                    .foregroundStyle(isGuess ? Color.white : Color.primary)
                    .multilineTextAlignment(.leading)
            }
            .padding(.vertical, Theme.Spacing.xs)
            .frame(maxWidth: .infinity, minHeight: tileHeight, alignment: .leading)
        }
        .buttonStyle(.bordered)
        .buttonBorderShape(.roundedRectangle(radius: 20))
        .tint(isGuess ? Theme.accent : .secondary)
        .background(isGuess ? Theme.accent : Color.clear, in: .rect(cornerRadius: 20))
        .accessibilityHint(isGuess ? Text("Matches your photo") : Text(verbatim: ""))
    }
}

#Preview {
    NavigationStack {
        RoomPickerView(photo: nil, suggested: .garage, onPick: { _ in }, onCancel: {})
    }
}

#Preview("Guessed from photo") {
    NavigationStack {
        RoomPickerView(photo: UIImage(named: "SampleRoom"), suggested: .bedroom, guessedFromPhoto: true,
                       onPick: { _ in }, onCancel: {})
    }
}
