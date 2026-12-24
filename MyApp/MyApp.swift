import SwiftUI

@main struct MyApp: App {
    init() {
        NotificationPresenter.install()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
