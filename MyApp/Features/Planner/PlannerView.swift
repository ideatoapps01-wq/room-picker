import SwiftUI

/// "Weekly Plan": pick which rooms to reset on each day of the week.
/// Reminders come on planned days, and the streak counts planned days.
struct PlannerView: View {
    @Environment(AppModel.self) private var model
    @AppStorage(PlanStore.key) private var planData = Data()

    private var plan: WeeklyPlan { PlanStore.decode(planData).current }

    /// Weekdays in the user's order (Monday first in many regions).
    private var weekdays: [Int] {
        let first = Calendar.current.firstWeekday
        return (0..<7).map { (first - 1 + $0) % 7 + 1 }
    }

    var body: some View {
        List {
            Section {
                ForEach(weekdays, id: \.self) { weekday in
                    NavigationLink {
                        DayPlanView(weekday: weekday)
                    } label: {
                        DayRow(weekday: weekday, rooms: plan.rooms(onWeekday: weekday))
                    }
                }
            } footer: {
                Text("You'll get a reminder on planned days. Days with nothing planned are rest days and don't break your streak.")
            }
        }
        .navigationTitle("Weekly Plan")
        .onChange(of: planData) {
            Task { await model.refreshReminders() }
        }
    }
}

private struct DayRow: View {
    var weekday: Int
    var rooms: [RoomType]

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(Calendar.current.weekdaySymbols[weekday - 1])
                .font(.headline)
            if rooms.isEmpty {
                Text("Rest day")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text(rooms.map { String(localized: $0.title) }.formatted(.list(type: .and)))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(minHeight: 44, alignment: .leading)
    }
}

/// One weekday: tick the rooms for that day.
struct DayPlanView: View {
    var weekday: Int

    @AppStorage(PlanStore.key) private var planData = Data()
    @AppStorage(MyRooms.key) private var myRoomsRaw = ""

    private var history: PlanHistory { PlanStore.decode(planData) }
    private var chosen: [RoomType] { history.current.rooms(onWeekday: weekday) }

    /// The user's rooms, plus any planned room they've since unticked
    /// in My Rooms (so it can still be removed here).
    private var rooms: [RoomType] {
        let mine = MyRooms.decode(myRoomsRaw)
        return RoomType.allCases.filter { mine.contains($0) || chosen.contains($0) }
    }

    var body: some View {
        List {
            Section {
                ForEach(rooms) { room in
                    let isOn = chosen.contains(room)
                    Button {
                        toggle(room)
                    } label: {
                        HStack {
                            Label {
                                Text(room.title)
                                    .foregroundStyle(.primary)
                            } icon: {
                                Image(systemName: room.symbolName)
                                    .foregroundStyle(Theme.accent)
                            }
                            Spacer()
                            if isOn {
                                Image(systemName: "checkmark")
                                    .fontWeight(.semibold)
                                    .foregroundStyle(Theme.accent)
                            }
                        }
                        .frame(minHeight: 44)
                    }
                    .tint(.primary)
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            } footer: {
                Text("Pick one or more rooms, or none for a rest day.")
            }
        }
        .navigationTitle(Calendar.current.weekdaySymbols[weekday - 1])
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.selection, trigger: planData)
    }

    private func toggle(_ room: RoomType) {
        var history = history
        var plan = history.current
        var rooms = plan.rooms(onWeekday: weekday)
        if let index = rooms.firstIndex(of: room) {
            rooms.remove(at: index)
        } else {
            rooms.append(room)
        }
        plan.days[weekday] = rooms
        history.update(plan)
        planData = PlanStore.encode(history)
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        PlannerView()
            .environment(AppModel.preview)
    }
}
#endif
