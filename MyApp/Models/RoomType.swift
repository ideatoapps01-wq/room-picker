import Foundation

/// The kinds of room the app knows about. Used by the no-AI checklist path.
nonisolated enum RoomType: String, CaseIterable, Identifiable, Codable {
    case kitchen, bedroom, bathroom, livingRoom, desk, garage, entryway, laundry

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .kitchen: "Kitchen"
        case .bedroom: "Bedroom"
        case .bathroom: "Bathroom"
        case .livingRoom: "Living room"
        case .desk: "Desk"
        case .garage: "Garage"
        case .entryway: "Entryway"
        case .laundry: "Laundry"
        }
    }

    /// SF Symbol shown on the room picker tiles.
    var symbolName: String {
        switch self {
        case .kitchen: "fork.knife"
        case .bedroom: "bed.double"
        case .bathroom: "shower"
        case .livingRoom: "sofa"
        case .desk: "desktopcomputer"
        case .garage: "car"
        case .entryway: "door.left.hand.open"
        case .laundry: "washer"
        }
    }
}
