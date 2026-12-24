import Foundation

/// Room Reset's subscription setup: product IDs, links and the free limit.
/// The product IDs must match App Store Connect and `RoomReset.storekit`.
enum Plans {
    static let monthlyID = "com.ideatoapps.roomreset.plus.monthly"
    static let yearlyID = "com.ideatoapps.roomreset.plus.yearly"
    static let productIDs: Set<String> = [monthlyID, yearlyID]

    /// Free room resets before the paywall. A reset counts when it's
    /// finished, so ending one early doesn't use up a free reset.
    static let freeResets = 3

    /// Apple's standard licence agreement, which App Review accepts as terms of use.
    static let termsURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    /// OWNER TASK before release: host the privacy policy here (or change the link).
    static let privacyURL = URL(string: "https://ideatoapps01-wq.github.io/room-picker/privacy")!

    /// The paywall. `outOfFreeResets` is true when it opens because the
    /// free resets are used up; from Settings it uses a neutral message.
    /// The features name ongoing value (App Review guideline 3.1.2), and
    /// nothing that free users or phones without Apple Intelligence lack.
    /// Any free trial is shown by the store view itself, only to people
    /// who can get it.
    static func paywall(outOfFreeResets: Bool) -> PaywallContent {
        PaywallContent(
            productIDs: productIDs,
            title: "Make it a habit",
            message: outOfFreeResets
                ? "You've used your free resets. Keep going with ten minutes a day."
                : "Ten minutes a day, one room at a time.",
            features: [
                ("infinity", "Unlimited room resets"),
                ("flame", "Your streak and before and after history"),
                ("calendar", "A weekly plan with rest days"),
                ("bell", "A daily reminder for the room that's next"),
                ("lock", "No account. Photos never leave your iPhone"),
            ],
            termsURL: termsURL,
            privacyURL: privacyURL
        )
    }
}

/// How many resets have been finished without a subscription. Kept apart
/// from History, so deleting history doesn't give free resets back.
enum FreeResets {
    private static let key = "freeResetsUsed"

    static var used: Int {
        UserDefaults.standard.integer(forKey: key)
    }

    static var remaining: Int {
        max(0, Plans.freeResets - used)
    }

    static func recordUse() {
        UserDefaults.standard.set(used + 1, forKey: key)
    }

    #if DEBUG
    /// Launch with `-resetFreeUses` to start again with all free resets.
    static func resetIfRequested() {
        if ProcessInfo.processInfo.arguments.contains("-resetFreeUses") {
            UserDefaults.standard.removeObject(forKey: key)
        }
    }
    #endif
}
