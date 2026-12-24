import Foundation

/// Room Reset's subscription setup: product IDs, links and the free limit.
/// The product IDs must match App Store Connect and `RoomReset.storekit`.
enum Plans {
    static let monthlyID = "com.ideatoapps.roomreset.plus.monthly"
    static let yearlyID = "com.ideatoapps.roomreset.plus.yearly"
    static let productIDs: Set<String> = [monthlyID, yearlyID]

    /// Free room resets before the paywall. A reset counts when its timer starts.
    static let freeResets = 3

    /// Apple's standard licence agreement, which App Review accepts as terms of use.
    static let termsURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    /// OWNER TASK before release: host the privacy policy here (or change the link).
    static let privacyURL = URL(string: "https://ideatoapps01-wq.github.io/room-picker/privacy")!

    static var paywall: PaywallContent {
        PaywallContent(
            productIDs: productIDs,
            title: "Keep resetting",
            message: "You've used your free resets. Subscribe for unlimited ten-minute resets.",
            features: [
                ("infinity", "Unlimited room resets"),
                ("camera.viewfinder", "Jobs picked from your photo"),
                ("lock", "Photos stay on your iPhone"),
            ],
            termsURL: termsURL,
            privacyURL: privacyURL
        )
    }
}

/// How many resets have been started without a subscription. Kept apart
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
