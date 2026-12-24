import SwiftUI

/// Asks for the after photo, with the before photo as a guide for
/// where to stand. "Skip" is always allowed.
struct AfterPhotoView: View {
    var before: UIImage?
    var jobsDone: Int
    var jobsTotal: Int
    var onTakePhoto: () -> Void
    var onPicked: (UIImage) -> Void
    var onSkip: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                Label {
                    Text("\(jobsDone) of \(jobsTotal) jobs done")
                } icon: {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Theme.accent)
                }
                .font(.subheadline.bold())
                .foregroundStyle(.secondary)

                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text("Now the after photo")
                        .font(.largeTitle.bold())
                    Text("Stand where you took the first one, so the two line up.")
                        .foregroundStyle(.secondary)
                }

                if let before {
                    BeforeAfterPair(before: before, after: nil)
                        .aspectRatio(3 / 4, contentMode: .fit)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.horizontal, Theme.Spacing.m)
            .padding(.vertical, Theme.Spacing.m)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Skip") { onSkip() }
            }
        }
        .safeAreaBar(edge: .bottom) {
            PhotoSourceBar(takeTitle: "Take After Photo", onTakePhoto: { onTakePhoto() }, onPicked: { onPicked($0) })
        }
    }
}

#Preview {
    NavigationStack {
        AfterPhotoView(before: UIImage(named: "SampleRoom"), jobsDone: 5, jobsTotal: 5,
                       onTakePhoto: {}, onPicked: { _ in }, onSkip: {})
    }
}
