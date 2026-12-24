import Foundation

/// The rooms the user actually has (Settings › My Rooms). "Up next" and
/// the daily reminder only suggest these. Stored in UserDefaults as a
/// comma-separated list of raw values; empty means "all rooms".
nonisolated enum MyRooms {
    static let key = "myRooms"

    /// The chosen rooms in the usual order. Never empty.
    static func decode(_ raw: String) -> [RoomType] {
        let chosen = Set(raw.split(separator: ",").compactMap { RoomType(rawValue: String($0)) })
        let rooms = RoomType.allCases.filter { chosen.contains($0) }
        return rooms.isEmpty ? RoomType.allCases : rooms
    }

    static func encode(_ rooms: [RoomType]) -> String {
        rooms.map(\.rawValue).joined(separator: ",")
    }

    static var current: [RoomType] {
        decode(UserDefaults.standard.string(forKey: key) ?? "")
    }
}
