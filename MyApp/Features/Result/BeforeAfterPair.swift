import SwiftUI

/// Before and after photos side by side, each with a small caption.
/// With no after photo, the before photo fills the space.
struct BeforeAfterPair: View {
    var before: UIImage
    var after: UIImage?
    var cornerRadius: CGFloat = 24
    /// Off for small thumbnails, where the captions can't fit.
    var showsCaptions = true

    var body: some View {
        HStack(spacing: 3) {
            tile(before, caption: "Before")
            if let after {
                tile(after, caption: "After")
            }
        }
        .clipShape(.rect(cornerRadius: cornerRadius, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(after == nil ? Text("Before photo") : Text("Before and after photos"))
        .accessibilityAddTraits(.isImage)
    }

    private func tile(_ image: UIImage, caption: LocalizedStringKey) -> some View {
        // Color.clear sizes the tile; the photo fills it without
        // pushing the layout wider.
        Color.clear
            .overlay {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            }
            .clipped()
            .overlay(alignment: .bottomLeading) {
                if showsCaptions {
                    Text(caption)
                        .font(.caption.bold())
                        .padding(.horizontal, Theme.Spacing.s)
                        .padding(.vertical, Theme.Spacing.xs)
                        .background(.regularMaterial, in: .capsule)
                        .padding(Theme.Spacing.s)
                }
            }
    }
}

/// The image people share: before and after with a small app name.
/// Fixed light colors so it looks the same wherever it's posted.
struct ShareCard: View {
    var before: UIImage
    var after: UIImage
    var jobsDone: Int
    var jobsTotal: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            BeforeAfterPair(before: before, after: after, cornerRadius: 32)
                .frame(height: 900)
            HStack(alignment: .firstTextBaseline) {
                Text("A 10-minute reset · \(jobsDone) of \(jobsTotal) jobs")
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(.black.opacity(0.8))
                Spacer()
                Text("Room Reset")
                    .font(.system(size: 30, weight: .medium))
                    .foregroundStyle(.black.opacity(0.5))
            }
        }
        .padding(40)
        .frame(width: 1200)
        .background(.white)
        .environment(\.colorScheme, .light)
    }

    /// Renders the card to an image for the share sheet.
    @MainActor
    static func render(before: UIImage, after: UIImage, jobsDone: Int, jobsTotal: Int) -> Image? {
        let renderer = ImageRenderer(content: ShareCard(before: before, after: after,
                                                        jobsDone: jobsDone, jobsTotal: jobsTotal))
        renderer.scale = 1
        guard let uiImage = renderer.uiImage else { return nil }
        return Image(uiImage: uiImage)
    }
}

#Preview {
    if let photo = UIImage(named: "SampleRoom") {
        BeforeAfterPair(before: photo, after: photo)
            .frame(height: 260)
            .padding()
    }
}
