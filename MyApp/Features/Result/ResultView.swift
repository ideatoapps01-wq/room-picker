import SwiftUI

/// Before and after side by side, jobs done and time used, plus Share.
struct ResultView: View {
    var result: ResetResult
    var onDone: () -> Void

    @State private var shareImage: Image?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text("Nice work")
                        .font(.largeTitle.bold())
                    Text("\(Text(result.room.title)) is reset.")
                        .foregroundStyle(.secondary)
                }

                BeforeAfterPair(before: result.before, after: result.after)
                    .aspectRatio(result.after == nil ? 3 / 4 : 3 / 2, contentMode: .fit)
                    .frame(maxWidth: .infinity)

                HStack(alignment: .top, spacing: Theme.Spacing.xl) {
                    stat("Jobs done", value: Text("\(result.jobsDone) of \(result.jobsTotal)"))
                    stat("Time", value: Text(result.timeUsed, format: .units(allowed: [.minutes, .seconds], width: .abbreviated)))
                }
            }
            .padding(.horizontal, Theme.Spacing.m)
            .padding(.vertical, Theme.Spacing.m)
        }
        .safeAreaBar(edge: .bottom) { actions }
        .sensoryFeedback(.success, trigger: result.id)
        .task(id: result.id) {
            if let after = result.after {
                shareImage = ShareCard.render(before: result.before, after: after)
            }
        }
    }

    private func stat(_ title: LocalizedStringKey, value: Text) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            value
                .font(.title2.bold())
                .monospacedDigit()
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private var actions: some View {
        HStack(spacing: Theme.Spacing.s) {
            if let shareImage {
                ShareLink(item: shareImage, preview: SharePreview("Before and after", image: shareImage)) {
                    Label("Share", systemImage: "square.and.arrow.up")
                        .font(.headline)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .buttonStyle(.glass)
            }
            Button {
                onDone()
            } label: {
                Label("Done", systemImage: "checkmark")
                    .font(.headline)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .buttonStyle(.glassProminent)
        }
        // Same height for both buttons (the glass styles pad differently).
        .fixedSize(horizontal: false, vertical: true)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .padding(.horizontal, Theme.Spacing.m)
        .padding(.bottom, Theme.Spacing.s)
    }
}

#Preview {
    if let photo = UIImage(named: "SampleRoom") {
        NavigationStack {
            ResultView(result: ResetResult(id: UUID(), room: .garage, before: photo, after: photo,
                                           jobsDone: 5, jobsTotal: 5, timeUsed: .seconds(432), date: .now),
                       onDone: {})
        }
    }
}
