import StoreKit
import SwiftUI

/// What a paywall shows. Each app fills this in; the view stays the same.
struct PaywallContent {
    var productIDs: Set<String>
    var title: LocalizedStringResource
    var message: LocalizedStringResource
    /// Short lines with an SF Symbol each, e.g. ("infinity", "Unlimited resets").
    var features: [(symbol: String, text: LocalizedStringResource)]
    var termsURL: URL
    var privacyURL: URL
}

/// Apple's own subscription store (prices, periods and the buy button
/// come from the App Store, never hard-coded), with Restore, Terms,
/// Privacy and a close button.
///
/// Reusable: everything app-specific comes in through `PaywallContent`.
struct PaywallView: View {
    var content: PaywallContent
    var access: SubscriptionAccess

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SubscriptionStoreView(productIDs: content.productIDs) {
            header
        }
        .subscriptionStoreControlStyle(.prominentPicker)
        .subscriptionStoreButtonLabel(.multiline)
        .storeButton(.visible, for: .restorePurchases, .policies, .cancellation)
        .subscriptionStorePolicyDestination(url: content.termsURL, for: .termsOfService)
        .subscriptionStorePolicyDestination(url: content.privacyURL, for: .privacyPolicy)
        .onInAppPurchaseCompletion { _, result in
            // Handling this ourselves means we must finish the transaction.
            if case .success(.success(let verification)) = result,
               case .verified(let transaction) = verification {
                await transaction.finish()
            }
            await access.refresh()
            if access.isSubscribed { dismiss() }
        }
        .onChange(of: access.isSubscribed) { _, subscribed in
            // Restore, or a purchase finishing elsewhere.
            if subscribed { dismiss() }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text(content.title)
                    .font(.largeTitle.bold())
                Text(content.message)
                    .foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                ForEach(content.features.indices, id: \.self) { index in
                    let feature = content.features[index]
                    Label {
                        Text(feature.text)
                    } icon: {
                        Image(systemName: feature.symbol)
                            .foregroundStyle(Theme.accent)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Theme.Spacing.m)
        .padding(.top, Theme.Spacing.xl)
    }
}
