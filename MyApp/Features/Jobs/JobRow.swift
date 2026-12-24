import SwiftUI

/// One job, Reminders style. The whole row is the tap target.
struct JobRow: View {
    @Binding var job: Job

    /// Grows with Dynamic Type so the tick circle stays in proportion.
    @ScaledMetric(relativeTo: .title2) private var iconWidth: CGFloat = 28

    var body: some View {
        Button {
            withAnimation(.snappy) { job.isDone.toggle() }
        } label: {
            HStack(spacing: Theme.Spacing.m) {
                Image(systemName: job.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(job.isDone ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(.tertiary))
                    .contentTransition(.symbolEffect(.replace))
                    .symbolEffect(.bounce, value: job.isDone)
                    .frame(width: iconWidth)
                    .accessibilityHidden(true)

                Text(job.text)
                    .font(.body)
                    .foregroundStyle(job.isDone ? .secondary : .primary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    // Line the separator up with the text, like Reminders.
                    .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
            }
            .padding(.vertical, Theme.Spacing.xs)
            .frame(minHeight: Theme.minTapSize)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(job.isDone ? .isSelected : [])
        .accessibilityHint(job.isDone ? "Double-tap to mark as not done." : "Double-tap to mark as done.")
    }
}

// MARK: - Time left

/// Live "7:42" countdown, or "Time's up".
struct TimeLeftLabel: View {
    let timer: ClosedRange<Date>
    let isTimeUp: Bool

    var body: some View {
        Group {
            if isTimeUp {
                Text("Time's up")
            } else {
                Text(timerInterval: timer, countsDown: true)
                    .monospacedDigit()
            }
        }
        .accessibilityLabel(isTimeUp ? Text("Time's up") : Text("Time left"))
        .accessibilityValue(isTimeUp ? Text(verbatim: "") : Text(timerInterval: timer, countsDown: true))
    }
}
