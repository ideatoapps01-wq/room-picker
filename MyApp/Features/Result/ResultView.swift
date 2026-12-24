import SwiftUI

/// Before and after side by side, jobs done, time used and the streak,
/// plus Share. After the first reset, offers the daily reminder once.
struct ResultView: View {
    var result: ResetResult
    var check: PhotoCheck = .none
    /// Days in a row, including this reset. 0 hides it.
    var streak: Int = 0
    /// Called after the reminder is turned on here, to schedule it.
    var onReminderSet: () -> Void = {}
    var onDone: () -> Void

    @State private var shareImage: Image?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Side by side normally; stacked at accessibility text sizes, where
    /// side-by-side buttons and stats break words mid-way on small iPhones.
    private var rowLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.Spacing.m))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Theme.Spacing.xl))
    }

    private var buttonRowLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Theme.Spacing.s))
            : AnyLayout(HStackLayout(spacing: Theme.Spacing.s))
    }

    @AppStorage(ReminderScheduler.enabledKey) private var reminderOn = false
    @AppStorage(ReminderScheduler.minutesKey) private var reminderMinutes = ReminderScheduler.defaultMinutes
    /// The reminder offer is shown on one Result screen only.
    @AppStorage("reminderOffered") private var reminderOffered = false
    /// Keeps the offer on screen for this result after it's answered.
    @State private var reminderOfferResult: ReminderOffer?

    private enum ReminderOffer {
        case asking, on, denied
    }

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

                rowLayout {
                    stat("Jobs ticked", value: Text("\(result.jobsDone) of \(result.jobsTotal)"))
                    stat("Time", value: Text(result.timeUsed, format: .units(allowed: [.minutes, .seconds], width: .abbreviated)))
                    if streak > 0 {
                        stat("Day streak", value: Text(streak, format: .number))
                    }
                }

                reminderOffer

                photoCheckView

            }
            .padding(.horizontal, Theme.Spacing.m)
            .padding(.vertical, Theme.Spacing.m)
        }
        .safeAreaBar(edge: .bottom) { actions }
        .sensoryFeedback(.success, trigger: result.id)
        .task(id: result.id) {
            if reminderOfferResult == nil && !reminderOffered && !reminderOn {
                reminderOfferResult = .asking
                reminderOffered = true
            }
            if let after = result.after {
                shareImage = ShareCard.render(before: result.before, after: after,
                                               jobsDone: result.jobsDone, jobsTotal: result.jobsTotal)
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

    /// "Same time tomorrow?" with Remind Me and Not Now. The reminder is
    /// the best way back into the app, and this is when it's wanted most.
    @ViewBuilder
    private var reminderOffer: some View {
        switch reminderOfferResult {
        case nil:
            EmptyView()
        case .asking:
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                Label("Same time tomorrow?", systemImage: "bell")
                    .font(.headline)
                Text("A gentle reminder at \(Date.now, format: .dateTime.hour().minute()) each day. Skipped on days you've already done a reset.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                buttonRowLayout {
                    Button("Remind Me") {
                        Task { await turnOnReminder() }
                    }
                    .buttonStyle(.glassProminent)
                    Button("Not Now") {
                        withAnimation { reminderOfferResult = nil }
                    }
                    .buttonStyle(.glass)
                }
                .controlSize(.large)
            }
            .transition(.opacity)
        case .on:
            checkNote("Reminder on. You can change the time in Settings.")
        case .denied:
            checkNote("Notifications are off for Room Reset. You can turn them on in Settings.")
        }
    }

    private func turnOnReminder() async {
        guard await ReminderScheduler.requestPermission() else {
            withAnimation { reminderOfferResult = .denied }
            return
        }
        let parts = Calendar.current.dateComponents([.hour, .minute], from: .now)
        reminderMinutes = (parts.hour ?? 18) * 60 + (parts.minute ?? 0)
        reminderOn = true
        onReminderSet()
        withAnimation { reminderOfferResult = .on }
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
        buttonRowLayout {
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
                       streak: 4,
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
