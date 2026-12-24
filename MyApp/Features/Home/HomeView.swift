import StoreKit
import SwiftData
import SwiftUI

/// Home: what's up next, the streak, the last before/after, and one way in.
struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.requestReview) private var requestReview
    @Query(sort: \ResetRecord.finishedAt, order: .reverse) private var records: [ResetRecord]
    @AppStorage(MyRooms.key) private var myRoomsRaw = ""
    @AppStorage(PlanStore.key) private var planData = Data()

    private var resets: [(room: RoomType, date: Date)] { records.map { ($0.room, $0.finishedAt) } }
    private var history: PlanHistory { PlanStore.decode(planData) }
    private var hasPlan: Bool { !history.current.isEmpty }
    private var today: DayResult { Insights.dayResult(on: .now, history: history, resets: resets) }
    private var streak: Int { Insights.planStreak(history: history, resets: resets) }

    /// The line under the streak.
    private var streakNote: LocalizedStringKey {
        guard hasPlan else {
            return Insights.didResetToday(finishDates: resets.map(\.date)) ? "Done for today." : "One reset today keeps it going."
        }
        if !today.isPlanned { return "Rest day today. Your streak is safe." }
        return today.isComplete ? "Today's plan is done." : "Finish today's plan to keep it going."
    }
    /// A room the user picked with "Choose Another Room", until they start.
    @State private var chosenRoom: RoomType?

    private var myRooms: [RoomType] { MyRooms.decode(myRoomsRaw) }

    private var suggestedRoom: RoomType {
        Insights.suggestedRoom(resets: records.map { ($0.room, $0.finishedAt) }, among: myRooms)
    }

    /// The room shown in Up next: the user's pick, or the suggestion.
    private var nextRoom: RoomType {
        if let chosenRoom, myRooms.contains(chosenRoom) { return chosenRoom }
        return suggestedRoom
    }

    /// Up next starts a reset for that room: photo first, then its jobs.
    private var canStartFromUpNext: Bool {
        PhotoSource.isCameraAvailable || PhotoSource.samplePhoto != nil
    }

    private func startUpNext() {
        start(nextRoom)
    }

    private func start(_ room: RoomType) {
        chosenRoom = nil
        if let sample = PhotoSource.samplePhoto {
            model.start(with: sample, room: room)
        } else {
            model.startWithCamera(room: room)
        }
    }

    var body: some View {
        @Bindable var model = model

        NavigationStack {
            List {
                if hasPlan {
                    todaySection
                } else {
                    upNextSection
                }

                if let last = records.first {
                    Section {
                        NavigationLink {
                            HistoryDetailView(record: last)
                        } label: {
                            LastResetRow(record: last)
                        }
                    } header: {
                        Text("Last reset")
                    }
                } else {
                    Section {
                        HowItWorksRow(symbol: "camera", text: "Take a photo of one messy spot")
                        HowItWorksRow(symbol: "checklist", text: "Do five quick jobs in ten minutes")
                        HowItWorksRow(symbol: "square.split.2x1", text: "See the before and after")
                    } header: {
                        Text("How it works")
                    } footer: {
                        Label("Your photos stay on your iPhone.", systemImage: "lock")
                    }
                }
            }
            .navigationTitle("Room Reset")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        ReportsView()
                    } label: {
                        Label("Reports", systemImage: "chart.bar")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        HistoryView()
                    } label: {
                        Label("History", systemImage: "clock")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Label("Settings", systemImage: "gearshape")
                    }
                }
            }
            .safeAreaBar(edge: .bottom) {
                if model.canStartReset {
                    PhotoSourceBar(onTakePhoto: { model.startWithCamera() },
                                   onPicked: { model.start(with: $0) })
                } else {
                    SeePlansBar { model.isShowingPaywall = true }
                }
            }
        }
        .fullScreenCover(item: $model.session, onDismiss: sessionDidDismiss) { session in
            ResetSessionView(session: session)
                .environment(model)
        }
        .sheet(isPresented: $model.isShowingPaywall) {
            PaywallView(content: Plans.paywall(outOfFreeResets: !model.access.isSubscribed && model.freeResetsLeft == 0),
                        access: model.access)
        }
    }

    /// After a reset closes: the paywall if the last free reset was just
    /// finished, otherwise the one-time rating request if it's due.
    private func sessionDidDismiss() {
        model.sessionDidDismiss()
        if !model.isShowingPaywall && model.shouldRequestReview {
            requestReview()
            model.didRequestReview()
        }
    }

    // MARK: Sections

    /// Without a weekly plan: one suggested room.
    private var upNextSection: some View {
        Section {
            if canStartFromUpNext {
                Button(action: startUpNext) {
                    UpNextRow(room: nextRoom, showsChevron: true)
                }
                // Normal text colors; only the room icon stays green.
                .tint(.primary)
                .accessibilityHint("Takes a photo and starts a reset for this room")
            } else {
                UpNextRow(room: nextRoom)
            }
            if myRooms.count > 1 {
                chooseRoomMenu
            }
            if streak > 0 {
                StreakRow(days: streak, note: streakNote)
            }
            NavigationLink {
                PlannerView()
            } label: {
                Label("Plan Your Week", systemImage: "calendar.badge.plus")
            }
        } header: {
            Text("Up next")
        } footer: {
            freeResetsNote
        }
    }

    /// With a weekly plan: today's rooms, each tappable until it's done.
    private var todaySection: some View {
        let today = today
        return Section {
            if today.isPlanned {
                ForEach(today.planned) { room in
                    let done = today.resetRooms.contains(room)
                    if done || !canStartFromUpNext {
                        PlannedRoomRow(room: room, isDone: done, showsChevron: false)
                    } else {
                        Button { start(room) } label: {
                            PlannedRoomRow(room: room, isDone: false, showsChevron: true)
                        }
                        .tint(.primary)
                        .accessibilityHint("Takes a photo and starts a reset for this room")
                    }
                }
            } else {
                Label {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Rest day")
                            .font(.headline)
                        Text("Nothing planned today. A quick reset still counts as extra.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                } icon: {
                    Image(systemName: "leaf")
                        .foregroundStyle(Theme.accent)
                }
                .frame(minHeight: Theme.minTapSize)
            }
            if streak > 0 {
                StreakRow(days: streak, note: streakNote)
            }
            NavigationLink {
                PlannerView()
            } label: {
                Label("Edit Weekly Plan", systemImage: "calendar")
            }
        } header: {
            Text("Today")
        } footer: {
            freeResetsNote
        }
    }

    /// Switch Up next to any of the user's rooms, then tap Up next to start.
    private var chooseRoomMenu: some View {
        Menu {
            Picker("Room", selection: Binding(get: { nextRoom }, set: { chosenRoom = $0 })) {
                ForEach(myRooms) { room in
                    Label {
                        Text(room.title)
                    } icon: {
                        Image(systemName: room.symbolName)
                    }
                    .tag(room)
                }
            }
        } label: {
            Label("Choose Another Room", systemImage: "arrow.left.arrow.right")
                .frame(minHeight: Theme.minTapSize, alignment: .leading)
        }
    }

    /// "2 free resets left", only for people without a subscription.
    @ViewBuilder
    private var freeResetsNote: some View {
        if model.access.hasChecked && !model.access.isSubscribed {
            if model.freeResetsLeft == 1 {
                Text("1 free reset left.")
            } else if model.freeResetsLeft > 1 {
                // Spelled out: automatic grammar agreement gets "free reset" wrong.
                Text("\(model.freeResetsLeft) free resets left.")
            } else {
                Text("You've used your free resets. Your history is still here.")
            }
        }
    }
}

// MARK: - Bars

/// Replaces the photo buttons once the free resets are used up.
private struct SeePlansBar: View {
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("See Plans")
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .padding(.horizontal, Theme.Spacing.m)
        .padding(.bottom, Theme.Spacing.s)
    }
}

// MARK: - Rows

private struct UpNextRow: View {
    var room: RoomType
    var showsChevron = false

    /// Fixed (scaled) icon slot so room names line up from row to row,
    /// whatever the symbol's width.
    @ScaledMetric(relativeTo: .title2) private var iconWidth: CGFloat = 32

    var body: some View {
        HStack(spacing: Theme.Spacing.m) {
            Image(systemName: room.symbolName)
                .font(.title2)
                .foregroundStyle(Theme.accent)
                .frame(width: min(iconWidth, 44))
                .accessibilityHidden(true)
                // The icon is decoration; at accessibility sizes the
                // room name needs the width more.
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            VStack(alignment: .leading, spacing: 2) {
                Text(room.title)
                    .font(.headline)
                Text("5 quick jobs · 10 minutes")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .foregroundStyle(.primary)
            if showsChevron {
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
        }
        .frame(minHeight: Theme.minTapSize)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

private struct LastResetRow: View {
    var record: ResetRecord

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            StoredPairView(record: record)
                .aspectRatio(record.afterFile == nil ? 4 / 3 : 3 / 2, contentMode: .fit)
            HStack {
                Text(record.room.title)
                    .font(.headline)
                Spacer()
                Text(record.finishedAt.dayLabel)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Text("\(record.jobsDone) of \(record.jobsTotal) jobs done")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, Theme.Spacing.xs)
        .accessibilityElement(children: .combine)
    }
}

/// One of today's planned rooms: tap to start, or ✓ Done.
private struct PlannedRoomRow: View {
    var room: RoomType
    var isDone: Bool
    var showsChevron: Bool

    /// Same icon slot as `UpNextRow`, so the names line up.
    @ScaledMetric(relativeTo: .title2) private var iconWidth: CGFloat = 32

    var body: some View {
        HStack(spacing: Theme.Spacing.m) {
            Image(systemName: room.symbolName)
                .font(.title2)
                .foregroundStyle(Theme.accent)
                .frame(width: min(iconWidth, 44))
                .accessibilityHidden(true)
                // The icon is decoration; at accessibility sizes the
                // room name needs the width more.
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            VStack(alignment: .leading, spacing: 2) {
                Text(room.title)
                    .font(.headline)
                Text(isDone ? "Done today" : "5 quick jobs · 10 minutes")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if isDone {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(Theme.accent)
                    .accessibilityHidden(true)
            } else if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
        }
        .frame(minHeight: Theme.minTapSize)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}

/// "3 days in a row". Calm wording, no pressure.
private struct StreakRow: View {
    var days: Int
    var note: LocalizedStringKey

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text("^[\(days) day](inflect: true) in a row")
                    .font(.headline)
                Text(note)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        } icon: {
            Image(systemName: "calendar")
                .foregroundStyle(Theme.accent)
        }
        .frame(minHeight: 44)
        .accessibilityElement(children: .combine)
    }
}

private struct HowItWorksRow: View {
    var symbol: String
    var text: LocalizedStringKey

    var body: some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: symbol)
                .foregroundStyle(Theme.accent)
        }
        .frame(minHeight: 44)
    }
}

// MARK: - Previews

#if DEBUG
#Preview("Home · First launch") {
    HomeView()
        .environment(AppModel.preview)
}

#Preview("Home · With history") {
    @Previewable @State var model: AppModel?
    Group {
        if let model {
            HomeView()
                .environment(model)
                .modelContainer(model.store.container)
        } else {
            ProgressView()
        }
    }
    .task { model = await AppModel.previewWithHistory() }
}
#endif
