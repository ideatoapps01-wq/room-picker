import SwiftData
import SwiftUI

/// Home: what's up next, the streak, the last before/after, and one way in.
struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Query(sort: \ResetRecord.finishedAt, order: .reverse) private var records: [ResetRecord]
    @AppStorage(MyRooms.key) private var myRoomsRaw = ""

    private var streak: Int { Insights.streak(finishDates: records.map(\.finishedAt)) }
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
        let room = nextRoom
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
                        StreakRow(days: streak, doneToday: Insights.didResetToday(finishDates: records.map(\.finishedAt)))
                    }
                } header: {
                    Text("Up next")
                } footer: {
                    freeResetsNote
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
        .fullScreenCover(item: $model.session) { session in
            ResetSessionView(session: session)
                .environment(model)
        }
        .sheet(isPresented: $model.isShowingPaywall) {
            PaywallView(content: Plans.paywall, access: model.access)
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
                .frame(minHeight: 44, alignment: .leading)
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

    var body: some View {
        HStack(spacing: Theme.Spacing.m) {
            Image(systemName: room.symbolName)
                .font(.title2)
                .foregroundStyle(Theme.accent)
                .frame(minWidth: 32)
                .accessibilityHidden(true)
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

/// "3 days in a row". Calm wording, no pressure.
private struct StreakRow: View {
    var days: Int
    var doneToday: Bool

    var body: some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text("^[\(days) day](inflect: true) in a row")
                    .font(.headline)
                Text(doneToday ? "Done for today." : "One reset today keeps it going.")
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
