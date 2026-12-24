import SwiftUI

/// Home: what's up next, the last before/after, and one way in.
struct HomeView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model

        NavigationStack {
            List {
                Section("Up next") {
                    UpNextRow(room: model.suggestedRoom)
                }

                if let last = model.lastResult {
                    Section("Last reset") {
                        LastResetRow(result: last)
                    }
                } else {
                    Section {
                        HowItWorksRow(symbol: "camera", text: "Take a photo of one messy spot")
                        HowItWorksRow(symbol: "checklist", text: "Do five quick jobs in ten minutes")
                        HowItWorksRow(symbol: "square.split.2x1", text: "See the before and after")
                    } header: {
                        Text("How it works")
                    } footer: {
                        Label("Your photos stay on your iPhone.", systemImage: "lock")
                    }
                }
            }
            .navigationTitle("Room Reset")
            .safeAreaBar(edge: .bottom) {
                PhotoSourceBar(onTakePhoto: { model.startWithCamera() },
                               onPicked: { model.start(with: $0) })
            }
        }
        .fullScreenCover(item: $model.session) { session in
            ResetSessionView(session: session)
                .environment(model)
        }
    }
}

// MARK: - Rows

private struct UpNextRow: View {
    var room: RoomType

    var body: some View {
        HStack(spacing: Theme.Spacing.m) {
            Image(systemName: room.symbolName)
                .font(.title2)
                .foregroundStyle(Theme.accent)
                .frame(minWidth: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(room.title)
                    .font(.headline)
                Text("5 quick jobs · 10 minutes")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(minHeight: Theme.minTapSize)
        .accessibilityElement(children: .combine)
    }
}

private struct LastResetRow: View {
    var result: ResetResult

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            BeforeAfterPair(before: result.before, after: result.after, cornerRadius: 16)
                .aspectRatio(result.after == nil ? 4 / 3 : 3 / 2, contentMode: .fit)
            HStack {
                Text(result.room.title)
                    .font(.headline)
                Spacer()
                Text(result.date, format: .relative(presentation: .named))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Text("\(result.jobsDone) of \(result.jobsTotal) jobs done")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, Theme.Spacing.xs)
        .accessibilityElement(children: .combine)
    }
}

private struct HowItWorksRow: View {
    var symbol: String
    var text: LocalizedStringKey

    var body: some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: symbol)
                .foregroundStyle(Theme.accent)
        }
        .frame(minHeight: 44)
    }
}

// MARK: - Previews

#Preview("Home · First launch") {
    HomeView()
        .environment(AppModel())
}

#Preview("Home · After a reset") {
    HomeView()
        .environment(AppModel.previewWithResult)
}
