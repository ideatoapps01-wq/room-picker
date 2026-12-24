import SwiftData
import SwiftUI

/// Root of each window. The flow model and its store come from `MyApp`.
/// Keeps the next week of reminders up to date.
struct ContentView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        HomeView()
            // Reminders are one-offs for the next 7 days, so top them up
            // whenever the app comes back to the front.
            .onChange(of: scenePhase, initial: true) { _, phase in
                guard phase == .active else { return }
                Task { await model.refreshReminders() }
            }
    }
}

#if DEBUG
#Preview {
    let model = AppModel.preview
    ContentView()
        .environment(model)
        .modelContainer(model.store.container)
}
#endif
