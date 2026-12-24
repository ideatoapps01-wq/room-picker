import SwiftUI

/// "Finding five quick jobs…" while the on-device model looks at the
/// photo. Calm, with a way out to the quick list at any time.
struct FindingJobsView: View {
    var photo: UIImage?
    var onUseList: () -> Void
    var onCancel: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.l) {
                ResetHeader(photo: photo.map { Image(uiImage: $0) })

                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    HStack(spacing: Theme.Spacing.s) {
                        ProgressView()
                        Text("Finding five quick jobs…")
                            .font(.title2.bold())
                    }
                    Text("This happens on your iPhone. Your photo isn't sent anywhere.")
                        .foregroundStyle(.secondary)
                }
                .accessibilityElement(children: .combine)
                .padding(.horizontal, Theme.Spacing.m)
            }
        }
        .ignoresSafeArea(edges: .top)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", systemImage: "xmark") { onCancel() }
            }
        }
        .safeAreaBar(edge: .bottom) {
            Button {
                onUseList()
            } label: {
                Label("Use a Quick List", systemImage: "list.bullet")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .padding(.horizontal, Theme.Spacing.m)
            .padding(.bottom, Theme.Spacing.s)
        }
    }
}

#Preview {
    NavigationStack {
        FindingJobsView(photo: UIImage(named: "SampleRoom"), onUseList: {}, onCancel: {})
    }
}
