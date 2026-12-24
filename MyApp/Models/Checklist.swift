import Foundation

/// Built-in jobs for each room type, used whenever the AI path isn't.
///
/// Rules every job follows (see CLAUDE.md): one short sentence starting
/// with a verb, physical, a minute or two, and safe. No cleaning
/// products, no heavy furniture, nothing electrical, and nothing about
/// people or private items. The owner reviews this list before release.
enum Checklist {
    /// Jobs for one room. Warm-ups are easy wins that open a reset.
    struct Jobs {
        let warmUps: [String]
        let main: [String]
        var all: [String] { warmUps + main }
    }

    /// Picks five jobs: one warm-up first, then four main jobs.
    /// Avoids recently used jobs where it can, so repeats are rare.
    static func pick(for room: RoomType, count: Int = 5, avoiding recent: Set<String> = []) -> [Job] {
        let jobs = jobs(for: room)
        let warmUp = (jobs.warmUps.filter { !recent.contains($0) }.randomElement()
                      ?? jobs.warmUps.randomElement())
        var picked = warmUp.map { [$0] } ?? []

        let fresh = jobs.main.filter { !recent.contains($0) }.shuffled()
        let stale = jobs.main.filter { recent.contains($0) }.shuffled()
        for text in fresh + stale where picked.count < count {
            picked.append(text)
        }
        return picked.map { Job(text: $0) }
    }

    /// A replacement job for "Swap", never one already on screen.
    static func replacement(for room: RoomType, excluding onScreen: Set<String>, avoiding recent: Set<String> = []) -> String? {
        let candidates = jobs(for: room).all.filter { !onScreen.contains($0) }
        return candidates.filter { !recent.contains($0) }.randomElement() ?? candidates.randomElement()
    }

    static func jobs(for room: RoomType) -> Jobs {
        switch room {
        case .kitchen: kitchen
        case .bedroom: bedroom
        case .bathroom: bathroom
        case .livingRoom: livingRoom
        case .desk: desk
        case .garage: garage
        case .entryway: entryway
        case .laundry: laundry
        }
    }

    // MARK: - Lists

    private static let kitchen = Jobs(
        warmUps: [
            "Put any trash in the bin",
            "Take empty packets to the bin",
            "Put dirty cups by the sink",
            "Clear one patch of counter",
        ],
        main: [
            "Stack the plates by the sink",
            "Put loose cutlery in one cup",
            "Wipe the table with a damp cloth",
            "Put food back in the fridge",
            "Close any open cupboard doors",
            "Line up the jars at the back",
            "Put the fruit in one bowl",
            "Hang up the tea towels",
            "Put the clean dishes away",
            "Gather the loose lids together",
            "Stack the chopping boards",
            "Put the spices back in a row",
            "Sweep crumbs off the counter",
            "Put the oven gloves away",
            "Fold the shopping bags into one",
            "Push the chairs in at the table",
        ]
    )

    private static let bedroom = Jobs(
        warmUps: [
            "Put any trash in a bag",
            "Take cups and plates to the kitchen",
            "Put dirty clothes in the basket",
            "Clear one patch of floor",
        ],
        main: [
            "Pull the covers straight",
            "Plump the pillows",
            "Fold the clothes on the chair",
            "Pair up the shoes",
            "Hang up three things",
            "Put books back on the shelf",
            "Clear the top of the bedside table",
            "Put hair ties in one place",
            "Close the drawers all the way",
            "Open the curtains",
            "Hang bags on one hook",
            "Match up the loose socks",
            "Fold the blanket on the bed",
            "Put jewelry in one dish",
            "Put the toys in one box",
            "Put the slippers by the bed",
        ]
    )

    private static let bathroom = Jobs(
        warmUps: [
            "Put any trash in the bin",
            "Put used towels in the laundry basket",
            "Clear one patch of counter",
            "Take cups back to the kitchen",
        ],
        main: [
            "Hang the clean towels straight",
            "Put toothbrushes in one cup",
            "Put the caps back on bottles",
            "Line up bottles at the back",
            "Wipe the sink with a damp cloth",
            "Put empty bottles in the recycling",
            "Straighten the bath mat",
            "Fold the hand towel",
            "Put brushes and combs together",
            "Close the cabinet doors",
            "Put a new roll on the holder",
            "Wipe the mirror with a dry cloth",
            "Put the bath toys in one tub",
            "Put makeup back in its bag",
            "Straighten the shower curtain",
            "Hang up the bathrobe",
        ]
    )

    private static let livingRoom = Jobs(
        warmUps: [
            "Put any trash in a bag",
            "Take cups and plates to the kitchen",
            "Clear one patch of floor",
            "Put loose shoes by the door",
        ],
        main: [
            "Line up the cushions",
            "Fold the blankets",
            "Put the remotes in one place",
            "Clear the coffee table",
            "Put books back on the shelf",
            "Stack the magazines neatly",
            "Put toys in one box",
            "Put games back in their boxes",
            "Straighten the rug",
            "Open the curtains or blinds",
            "Put loose pens in one cup",
            "Hang coats on their hooks",
            "Check behind the cushions for stray things",
            "Water one plant",
            "Wipe the table with a damp cloth",
            "Put things that live elsewhere in one basket",
        ]
    )

    private static let desk = Jobs(
        warmUps: [
            "Put any trash in the bin",
            "Take cups and plates to the kitchen",
            "Clear one corner of the desk",
            "Put loose pens in one cup",
        ],
        main: [
            "Stack loose paper in one pile",
            "Stand the books upright",
            "Put sticky notes in one place",
            "Close the open notebooks",
            "Push the chair under the desk",
            "Dust the desk with a dry cloth",
            "Put scissors and tape in a drawer",
            "Put loose coins in one dish",
            "Put the headphones in one place",
            "Line the books up by size",
            "Put clips and the stapler together",
            "Take snacks back to the kitchen",
            "Clear the floor under the desk",
            "Hang your bag on a hook",
            "Throw away pens that don't work",
            "Put the lid back on every pen",
        ]
    )

    private static let garage = Jobs(
        warmUps: [
            "Put loose trash in a bag",
            "Clear one patch of floor",
            "Put empty bottles in the recycling",
            "Line up the shoes and boots",
        ],
        main: [
            "Hang up the coats and jackets",
            "Gather the balls into one bin",
            "Fold the empty bags flat",
            "Flatten one empty cardboard box",
            "Put the garden gloves together",
            "Sweep one corner",
            "Coil the garden hose",
            "Put the sports gear in one place",
            "Stand the brooms against the wall",
            "Stack the empty plant pots",
            "Put loose rags in one bag",
            "Close the open boxes",
            "Put the toys in one bin",
            "Hang the bike helmets on a hook",
            "Put rope and string in one box",
            "Sweep the path in front",
        ]
    )

    private static let entryway = Jobs(
        warmUps: [
            "Put any trash in the bin",
            "Pair up the shoes",
            "Clear one patch of floor",
            "Hang up the coats",
        ],
        main: [
            "Hang bags on the hooks",
            "Put keys in one bowl",
            "Line the shoes up by the wall",
            "Fold the scarves",
            "Put hats and gloves in a basket",
            "Shake out the doormat",
            "Put umbrellas in one place",
            "Sweep the floor by the door",
            "Put things that live elsewhere in one basket",
            "Clear the top of the shoe rack",
            "Put away shoes you won't wear this week",
            "Take empty bags to the kitchen",
            "Hang the dog lead on its hook",
            "Straighten the mat",
            "Flatten one empty delivery box",
            "Wipe the door handle with a damp cloth",
        ]
    )

    private static let laundry = Jobs(
        warmUps: [
            "Put any trash in the bin",
            "Gather loose socks into one pile",
            "Clear the top of the washer",
            "Put the empty hangers together",
        ],
        main: [
            "Fold five clean things",
            "Pair up the clean socks",
            "Hang damp clothes up to dry",
            "Sort the darks from the lights",
            "Put the clean towels away",
            "Hang three shirts on hangers",
            "Put the pegs in one bag",
            "Fold the empty laundry bags",
            "Line up the baskets",
            "Put odd socks in one basket",
            "Fold the tea towels",
            "Match pillowcases to their sheets",
            "Fold the drying rack away",
            "Take clean clothes to their rooms",
            "Sweep the floor in front of the washer",
            "Put stray buttons in one jar",
        ]
    )
}
