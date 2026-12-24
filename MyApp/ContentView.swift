import SwiftData
import SwiftUI

/// Root of the app. Owns the flow model and its on-device store, and
/// keeps the next week of reminders up to date.
struct ContentView: View {
    @State private var model = AppModel(store: .live())
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        HomeView()
            .environment(model)
            .modelContainer(model.store.container)
            // Reminders are one-offs for the next 7 days, so top them up
            // whenever the app comes back to the front.
            .onChange(of: scenePhase, initial: true) { _, phase in
                guard phase == .active else { return }
                Task { await model.refreshReminders() }
            }
            // Subscription status at launch, then renewals, refunds and
            // purchases from other devices for as long as the app runs.
            .task { await model.access.observe() }
    }
}

#Preview {
    ContentView()
}
