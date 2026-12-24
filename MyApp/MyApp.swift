import SwiftData
import SwiftUI

@main struct MyApp: App {
    /// One model, store and subscription listener for the whole app, even
    /// with several windows open on iPad.
    @State private var model: AppModel

    init() {
        NotificationPresenter.install()
        let model = AppModel(store: .live())
        _model = State(initialValue: model)
        // Subscription status at launch, then renewals, refunds and
        // purchases from other devices for as long as the app runs.
        // Started here (not per window) so there's only ever one listener.
        Task { await model.access.observe() }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(model)
                .modelContainer(model.store.container)
        }
    }
}
