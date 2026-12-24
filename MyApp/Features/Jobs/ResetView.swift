import SwiftUI

/// The main working screen: the user's photo, five jobs, and the timer.
///
/// Design: the photo runs edge to edge under the status bar, controls
/// float over it in Liquid Glass, and the jobs are a plain checklist
/// in the style of Reminders. Tap a row to tick it; swipe left (or
/// long-press) to swap it. Expects to be shown inside a NavigationStack.
struct ResetView: View {
    var photo: Image?
    var room: RoomType
    @Binding var jobs: [Job]
    let timer: ClosedRange<Date>
    var onSwap: (Job.ID) -> Void = { _ in }
    var onFinish: () -> Void = {}
    var onEnd: () -> Void = {}

    @State private var isTimeUp = false
    @State private var isConfirmingEnd = false

    private var doneCount: Int { jobs.filter(\.isDone).count }
    private var allDone: Bool { doneCount == jobs.count }
    private var isFinished: Bool { allDone || isTimeUp }

    var body: some View {
        // A plain List gives native separators and reliable swipe actions.
        ScrollViewReader { proxy in
            List {
                ResetHeader(photo: photo)
                    .listRowInsets(EdgeInsets())
                    .listRowSeparator(.hidden)
                ResetSummary(room: room, doneCount: doneCount, total: jobs.count)
                    .listRowInsets(.top, Theme.Spacing.l)
                    .listRowSeparator(.hidden)
                checklist
            }
            // When the finish button slides in, bring the last job out
            // from under it.
            .onChange(of: isFinished) { _, finished in
                guard finished, let last = jobs.last?.id else { return }
                withAnimation(.snappy) { proxy.scrollTo(last, anchor: .bottom) }
            }
        }
        .listStyle(.plain)
        .ignoresSafeArea(edges: .top)
        .toolbar { toolbarContent }
        // safeAreaBar (not safeAreaInset) so the list blurs under the button.
        .safeAreaBar(edge: .bottom) {
            FinishButton(isReady: isFinished) { onFinish() }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: doneCount) { old, new in new > old }
        .sensoryFeedback(.success, trigger: allDone) { _, new in new }
        .task(id: timer.upperBound) { await waitForTimeUp() }
    }

    // MARK: Checklist

    private var checklist: some View {
        ForEach($jobs) { $job in
            JobRow(job: $job)
                // JobRow already guarantees a 56pt tap height; trim the
                // list's own padding so all five fit above the button.
                .listRowInsets(.vertical, Theme.Spacing.xs)
                .listRowSeparator(job.id == jobs.last?.id ? .hidden : .visible, edges: .bottom)
                .listRowSeparator(.hidden, edges: .top)
                .swipeActions(edge: .trailing) {
                    if !job.isDone {
                        Button("Swap", systemImage: "arrow.triangle.2.circlepath") {
                            onSwap(job.id)
                        }
                        .tint(.orange)
                    }
                }
                // Long-press alternative for people who don't use swipes.
                .contextMenu {
                    if !job.isDone {
                        Button("Swap This Job", systemImage: "arrow.triangle.2.circlepath") {
                            onSwap(job.id)
                        }
                    }
                }
                .accessibilityAction(named: "Swap this job") { onSwap(job.id) }
        }
    }

    // MARK: Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("End", systemImage: "xmark") { isConfirmingEnd = true }
                // Attached to the button so the dialog points at it.
                .confirmationDialog("End this reset?", isPresented: $isConfirmingEnd, titleVisibility: .visible) {
                    Button("End Reset", role: .destructive) { onEnd() }
                } message: {
                    Text("Your ticks so far won't be saved, and it won't use up a free reset.")
                }
        }
        ToolbarItem(placement: .topBarTrailing) {
            TimeLeftLabel(timer: timer, isTimeUp: isTimeUp)
                .font(.headline)
                // Fixed width so the glass behind it doesn't resize every second.
                .frame(minWidth: 64)
        }
        .visibilityPriority(.high)
    }

    private func waitForTimeUp() async {
        let seconds = timer.upperBound.timeIntervalSinceNow
        if seconds > 0 {
            try? await Task.sleep(for: .seconds(seconds))
        }
        if !Task.isCancelled { isTimeUp = true }
    }
}

// MARK: - Previews

#Preview("Reset · Light") {
    @Previewable @State var jobs = Job.garageSamplesPartlyDone
    NavigationStack {
        ResetView(room: .garage, jobs: $jobs, timer: .previewTimer) { id in
            Job.swap(id, in: &jobs)
        }
    }
}

#Preview("Reset · Dark") {
    @Previewable @State var jobs = Job.garageSamplesPartlyDone
    NavigationStack {
        ResetView(room: .garage, jobs: $jobs, timer: .previewTimer)
    }
    .preferredColorScheme(.dark)
}

#Preview("Reset · All done") {
    @Previewable @State var jobs = Job.garageSamples.map { Job(id: $0.id, text: $0.text, isDone: true) }
    NavigationStack {
        ResetView(room: .garage, jobs: $jobs, timer: .previewTimer)
    }
}

#Preview("Reset · Largest text") {
    @Previewable @State var jobs = Job.garageSamplesPartlyDone
    NavigationStack {
        ResetView(room: .garage, jobs: $jobs, timer: .previewTimer)
    }
    .dynamicTypeSize(.accessibility3)
}
