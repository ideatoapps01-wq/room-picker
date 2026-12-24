import SwiftUI

/// Before and after side by side, jobs done and time used, plus Share.
struct ResultView: View {
    var result: ResetResult
    var check: PhotoCheck = .none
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
                    stat("Jobs ticked", value: Text("\(result.jobsDone) of \(result.jobsTotal)"))
                    stat("Time", value: Text(result.timeUsed, format: .units(allowed: [.minutes, .seconds], width: .abbreviated)))
                }

                photoCheckView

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

    /// Below the photos: each job marked from the after photo, or a short
    /// neutral line when the check can't run.
    @ViewBuilder
    private var photoCheckView: some View {
        switch check {
        case .none:
            EmptyView()
        case .checking:
            HStack(spacing: Theme.Spacing.s) {
                ProgressView()
                Text("Checking the jobs in your photos…")
                    .foregroundStyle(.secondary)
            }
            .font(.subheadline)
            .transition(.opacity)
        case .checked(let jobs):
            PhotoCheckList(jobs: jobs)
                .transition(.opacity)
        case .differentSpots:
            checkNote("These photos look like different spots, so the jobs couldn't be checked.")
        case .unavailable:
            checkNote("Checking jobs from photos needs Apple Intelligence on this iPhone.")
        case .failed:
            checkNote("Couldn't check the photos this time.")
        }
    }

    private func checkNote(_ text: LocalizedStringKey) -> some View {
        Label(text, systemImage: "info.circle")
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .transition(.opacity)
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
                Text("Done")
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

#Preview("With photo check") {
    if let photo = UIImage(named: "SampleRoom") {
        NavigationStack {
            ResultView(result: ResetResult(id: UUID(), room: .desk, before: photo, after: photo,
                                           jobsDone: 5, jobsTotal: 5, timeUsed: .seconds(512), date: .now),
                       check: .checked([
                           CheckedJob(text: "Put the pens in one cup", status: .done),
                           CheckedJob(text: "Stack the loose books", status: .done),
                           CheckedJob(text: "Clear cups off the desk", status: .notDone),
                           CheckedJob(text: "Wipe the desk surface", status: .cantTell),
                           CheckedJob(text: "Push the chair in", status: .done),
                       ]),
                       onDone: {})
        }
    }
}

/// "Photo check: 3 of 5 look done", then each job with a calm status.
private struct PhotoCheckList: View {
    var jobs: [CheckedJob]

    private var doneCount: Int { jobs.filter { $0.status == .done }.count }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Photo check")
                    .font(.headline)
                Text("\(doneCount) of \(jobs.count) look done in your after photo")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ForEach(jobs, id: \.self) { job in
                HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.s) {
                    Image(systemName: symbol(for: job.status))
                        .foregroundStyle(job.status == .done ? Theme.accent : .secondary)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(job.text)
                        Text(label(for: job.status))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            Text("Checked on this iPhone. It can miss things a photo doesn't show.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
    }

    private func symbol(for status: JobStatus) -> String {
        switch status {
        case .done: "checkmark.circle.fill"
        case .notDone: "circle"
        case .cantTell: "questionmark.circle"
        }
    }

    private func label(for status: JobStatus) -> LocalizedStringKey {
        switch status {
        case .done: "Looks done"
        case .notDone: "Not done yet"
        case .cantTell: "Can't tell from the photo"
        }
    }
}
