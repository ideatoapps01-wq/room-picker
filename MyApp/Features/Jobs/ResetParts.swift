import SwiftUI

/// Full-bleed room photo that stretches when the list is pulled down.
struct ResetHeader: View {
    var photo: Image?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        RoomPhotoView(image: photo)
            .frame(height: dynamicTypeSize.isAccessibilitySize ? 220 : 340)
            .visualEffect { [reduceMotion] content, proxy in
                let pull = reduceMotion ? 0 : max(0, proxy.frame(in: .scrollView(axis: .vertical)).minY)
                return content.scaleEffect(1 + pull / max(proxy.size.height, 1), anchor: .bottom)
            }
    }
}

/// Room name plus "N of 5 done" progress.
struct ResetSummary: View {
    var room: RoomType
    var doneCount: Int
    var total: Int

    private var allDone: Bool { doneCount == total }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Text(room.title)
                .font(.largeTitle.bold())

            HStack(spacing: Theme.Spacing.s) {
                ProgressView(value: Double(doneCount), total: Double(total))
                    .frame(maxWidth: 120)
                    .accessibilityHidden(true)
                Text(allDone ? "All done" : "\(doneCount) of \(total) done")
                    .font(.subheadline)
                    .bold()
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
            }
            .animation(.snappy, value: doneCount)
        }
        .accessibilityElement(children: .combine)
    }
}

/// The main action at the bottom. Appears only once it's needed.
struct FinishButton: View {
    var isShown: Bool
    var action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button {
            action()
        } label: {
            Label("Take After Photo", systemImage: "camera.fill")
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glassProminent)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .padding(.horizontal, Theme.Spacing.m)
        .padding(.bottom, Theme.Spacing.s)
        .opacity(isShown ? 1 : 0)
        // Slide up only when motion is allowed; otherwise just fade.
        .offset(y: isShown || reduceMotion ? 0 : 40)
        .disabled(!isShown)
        // While hidden, let taps fall through to the last row underneath.
        .allowsHitTesting(isShown)
        .accessibilityHidden(!isShown)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.4, bounce: 0.25), value: isShown)
    }
}
