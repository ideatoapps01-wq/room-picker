import SwiftUI

/// Temporary: opens straight into the Reset screen with sample data so
/// the design can be tried. Replaced by the real Home screen next.
struct ContentView: View {
    @State private var jobs = Job.garageSamples
    @State private var timer: ClosedRange<Date> = .tenMinutesFromNow

    var body: some View {
        NavigationStack {
            ResetView(
                room: .garage,
                jobs: $jobs,
                timer: timer,
                onSwap: { Job.swap($0, in: &jobs) },
                onFinish: restart,
                onEnd: restart
            )
        }
    }

    private func restart() {
        jobs = Job.garageSamples
        timer = .tenMinutesFromNow
    }
}

#Preview {
    ContentView()
}
