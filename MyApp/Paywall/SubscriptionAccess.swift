import StoreKit

/// Whether the user has an active subscription, straight from StoreKit's
/// current entitlements. No server and no receipt checking of our own.
///
/// Reusable: knows nothing about Room Reset. Give it the product IDs and
/// call `observe()` once at launch (it keeps running for app updates,
/// renewals, refunds and purchases made on other devices).
@Observable
final class SubscriptionAccess {
    let productIDs: Set<String>
    private(set) var isSubscribed = false
    /// False until StoreKit has answered once, so the UI doesn't flash
    /// "out of free resets" at launch for people who have paid.
    private(set) var hasChecked = false

    init(productIDs: Set<String>) {
        self.productIDs = productIDs
    }

    /// Checks entitlements now, then listens for changes forever.
    /// Call from a long-lived `.task`.
    func observe() async {
        await refresh()
        for await update in Transaction.updates {
            if case .verified(let transaction) = update {
                await transaction.finish()
            }
            await refresh()
        }
    }

    /// Re-reads current entitlements (after a purchase or restore).
    func refresh() async {
        var active = false
        for await entitlement in Transaction.currentEntitlements {
            guard case .verified(let transaction) = entitlement,
                  productIDs.contains(transaction.productID),
                  transaction.revocationDate == nil else { continue }
            if let expires = transaction.expirationDate, expires < .now { continue }
            active = true
        }
        isSubscribed = active
        hasChecked = true
    }

    /// "Restore Purchases": asks the App Store to sync this Apple
    /// Account's purchases. May ask the user to sign in, so only call it
    /// when they tap the button.
    func restore() async {
        try? await AppStore.sync()
        await refresh()
    }
}
