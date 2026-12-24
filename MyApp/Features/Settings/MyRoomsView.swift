import SwiftUI

/// Settings › My Rooms: tick the rooms you have. At least one stays ticked.
struct MyRoomsView: View {
    @AppStorage(MyRooms.key) private var raw = ""

    private var chosen: [RoomType] { MyRooms.decode(raw) }

    var body: some View {
        List {
            Section {
                ForEach(RoomType.allCases) { room in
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
                Text("Up next and the daily reminder only suggest these rooms.")
            }
        }
        .navigationTitle("My Rooms")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.selection, trigger: raw)
    }

    private func toggle(_ room: RoomType) {
        var rooms = chosen
        if let index = rooms.firstIndex(of: room) {
            guard rooms.count > 1 else { return }  // Keep at least one.
            rooms.remove(at: index)
        } else {
            rooms.append(room)
        }
        raw = MyRooms.encode(RoomType.allCases.filter { rooms.contains($0) })
    }
}

#Preview {
    NavigationStack { MyRoomsView() }
}
