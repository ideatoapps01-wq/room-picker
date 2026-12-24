import SwiftUI

/// Root of the app. Owns the flow model and shows Home.
struct ContentView: View {
    @State private var model = AppModel()

    var body: some View {
        HomeView()
            .environment(model)
    }
}

#Preview {
    ContentView()
}
