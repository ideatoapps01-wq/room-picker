import Charts
import SwiftData
import SwiftUI

/// Planned vs done for any week or month: a headline number, a chart by
/// day, each room, and each day. Neutral wording: "Not done", never "missed".
struct ReportsView: View {
    enum Period: String, CaseIterable, Identifiable {
        case week, month
        var id: Self { self }
        var title: LocalizedStringKey { self == .week ? "Week" : "Month" }
        var component: Calendar.Component { self == .week ? .weekOfYear : .month }
    }

    @Query(sort: \ResetRecord.finishedAt, order: .reverse) private var records: [ResetRecord]
    @AppStorage(PlanStore.key) private var planData = Data()

    @State private var period: Period = .week
    /// 0 = this week/month, -1 = the one before, and so on.
    @State private var offset = 0

    private let calendar = Calendar.current

    /// Grows with Dynamic Type so the bars keep room under larger axis labels.
    @ScaledMetric(relativeTo: .caption) private var chartHeight: CGFloat = 180

    private var interval: DateInterval {
        let reference = calendar.date(byAdding: period.component, value: offset, to: .now) ?? .now
        return calendar.dateInterval(of: period.component, for: reference) ?? DateInterval(start: .now, duration: 0)
    }

    private var lastDay: Date {
        calendar.date(byAdding: .second, value: -1, to: interval.end) ?? interval.end
    }

    private var history: PlanHistory { PlanStore.decode(planData) }

    /// Every day in the period, including ones still to come (for the chart's axis).
    private var periodDays: [Date] {
        var days: [Date] = []
        var day = interval.start
        while day < interval.end {
            days.append(day)
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return days
    }

    private var report: PlanReport {
        Insights.report(from: interval.start, to: lastDay, history: history,
                        resets: records.map { ($0.room, $0.finishedAt) })
    }

    var body: some View {
        let report = report
        List {
            Section {
                periodControls
            }

            if report.days.isEmpty {
                ContentUnavailableView("Nothing Yet", systemImage: "calendar",
                                       description: Text("This period hasn't started."))
            } else if report.plannedCount == 0 {
                Section {
                    if let start = history.firstDay, report.days.allSatisfy(\.beforePlan) {
                        ContentUnavailableView {
                            Label("Before Your Plan", systemImage: "calendar")
                        } description: {
                            Text("Your weekly plan started on \(start.formatted(.dateTime.weekday(.wide).month().day())). Earlier days aren't measured.")
                        }
                    } else if history.firstDay != nil {
                        ContentUnavailableView("Rest Days", systemImage: "leaf",
                                               description: Text("Nothing was planned for these days."))
                    } else {
                        ContentUnavailableView {
                            Label("No Plan Yet", systemImage: "calendar.badge.plus")
                        } description: {
                            Text("Plan rooms for each weekday to see what you've done against your plan.")
                        } actions: {
                            NavigationLink("Set Up Weekly Plan") { PlannerView() }
                        }
                    }
                    if report.extraCount > 0 {
                        LabeledContent("Resets done", value: report.extraCount, format: .number)
                    }
                }
            } else {
                Section {
                    Headline(report: report)
                    DayChart(period: period, allDays: periodDays, results: report.days)
                        .frame(height: chartHeight)
                        .padding(.vertical, Theme.Spacing.s)
                }

                Section("Rooms") {
                    ForEach(report.rooms) { line in
                        RoomLineRow(line: line)
                    }
                }

                Section("Days") {
                    ForEach(report.days.reversed()) { day in
                        DayLineRow(day: day)
                    }
                }
            }
        }
        .navigationTitle("Reports")
        .toolbar {
            if report.plannedCount > 0 {
                ToolbarItem(placement: .primaryAction) {
                    ShareLink(item: shareText(report)) {
                        Label("Share Report", systemImage: "square.and.arrow.up")
                    }
                }
            }
        }
        .onChange(of: period) { offset = 0 }
    }

    // MARK: Period

    private var periodControls: some View {
        VStack(spacing: Theme.Spacing.s) {
            Picker("Period", selection: $period) {
                ForEach(Period.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)

            HStack {
                periodButton("Earlier", systemImage: "chevron.left") { offset -= 1 }
                Spacer()
                Text(periodTitle)
                    .font(.headline)
                    .monospacedDigit()
                    .multilineTextAlignment(.center)
                Spacer()
                periodButton("Later", systemImage: "chevron.right") { offset += 1 }
                    .disabled(offset >= 0)
            }
            .buttonStyle(.borderless)
            .frame(minHeight: 44)
        }
    }

    /// Icon-only chevron with a full 44pt tap target (the bare symbol is
    /// only about 20pt wide). The title is still read by VoiceOver.
    private func periodButton(_ title: LocalizedStringKey, systemImage: String,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .labelStyle(.iconOnly)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(.rect)
        }
    }

    private var periodTitle: String {
        switch period {
        case .week:
            if offset == 0 { return String(localized: "This Week") }
            if offset == -1 { return String(localized: "Last Week") }
            return "\(interval.start.formatted(.dateTime.month(.abbreviated).day())) – \(lastDay.formatted(.dateTime.month(.abbreviated).day()))"
        case .month:
            return interval.start.formatted(.dateTime.month(.wide).year())
        }
    }

    // MARK: Share

    private func shareText(_ report: PlanReport) -> String {
        var lines = [
            String(localized: "Room Reset · \(periodTitle)"),
            String(localized: "\(report.doneCount) of \(report.plannedCount) planned resets done"),
            "",
        ]
        for line in report.rooms where line.planned > 0 {
            lines.append("\(String(localized: line.room.title)): \(line.done)/\(line.planned)")
        }
        return lines.joined(separator: "\n")
    }
}

// MARK: - Pieces

/// "8 of 10 planned resets done" with a progress bar.
private struct Headline: View {
    var report: PlanReport

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(report.doneCount) of \(report.plannedCount)")
                    .font(.largeTitle.bold())
                    .monospacedDigit()
                Spacer()
                Text(report.fraction, format: .percent.precision(.fractionLength(0)))
                    .font(.title3.bold())
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Text("planned resets done")
                .foregroundStyle(.secondary)
            ProgressView(value: report.fraction)
                .tint(Theme.accent)
            Text("^[\(report.completeDays) of \(report.plannedDays) planned day](inflect: true) fully done")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if report.extraCount > 0 {
                Text("Plus \(report.extraCount) extra, not planned")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, Theme.Spacing.xs)
        .accessibilityElement(children: .combine)
    }
}

/// Stacked bars per day: done (green) on the baseline, not done (gray)
/// above. Days are categories (not dates) so each label sits under its
/// bar, and the whole week or month is shown even before it's over.
private struct DayChart: View {
    var period: ReportsView.Period
    var allDays: [Date]
    var results: [DayResult]

    private struct Bar: Identifiable {
        let id: String
        let label: String
        let spoken: String
        let status: Status
        let count: Int
    }

    private enum Status: String, Plottable {
        case done, notDone

        var name: String {
            self == .done ? String(localized: "Done") : String(localized: "Not done")
        }
    }

    private func label(for day: Date) -> String {
        period == .week
            ? day.formatted(.dateTime.weekday(.abbreviated))
            : day.formatted(.dateTime.day())
    }

    private var bars: [Bar] {
        let byDay = Dictionary(results.map { ($0.date, $0) }, uniquingKeysWith: { first, _ in first })
        return allDays.flatMap { day -> [Bar] in
            let result = byDay[day]
            let label = label(for: day)
            let spoken = day.formatted(.dateTime.weekday(.wide).month().day())
            return [
                Bar(id: label + "d", label: label, spoken: spoken, status: .done, count: result?.donePlanned.count ?? 0),
                Bar(id: label + "n", label: label, spoken: spoken, status: .notDone, count: result?.notDonePlanned.count ?? 0),
            ]
        }
    }

    /// Month view labels only every 7th day so they stay readable.
    private var axisLabels: [String] {
        let labels = allDays.map(label(for:))
        guard period == .month else { return labels }
        return labels.enumerated().filter { $0.offset % 7 == 0 }.map(\.element)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            legend
            Chart(bars) { bar in
                BarMark(x: .value("Day", bar.label), y: .value("Resets", bar.count))
                    .foregroundStyle(bar.status == .done ? Theme.accent : Color(.systemGray4))
                    .clipShape(.rect(cornerRadius: 4))
                    .accessibilityLabel(bar.spoken)
                    .accessibilityValue("\(bar.count) \(bar.status.name)")
            }
            .chartXAxis {
                AxisMarks(values: axisLabels) {
                    AxisValueLabel()
                        .font(.caption)
                        .foregroundStyle(Color(.secondaryLabel))
                }
            }
            .chartYAxis {
                AxisMarks(values: .automatic(desiredCount: 3)) {
                    AxisGridLine().foregroundStyle(.quaternary)
                    AxisValueLabel()
                        .font(.caption)
                        .foregroundStyle(Color(.secondaryLabel))
                }
            }
        }
    }

    /// Our own legend: readable text size and primary ink.
    private var legend: some View {
        HStack(spacing: Theme.Spacing.m) {
            legendItem(Theme.accent, "Done")
            legendItem(Color(.systemGray4), "Not done")
        }
        .font(.subheadline)
        .accessibilityHidden(true)
    }

    private func legendItem(_ color: Color, _ text: LocalizedStringKey) -> some View {
        HStack(spacing: Theme.Spacing.xs) {
            RoundedRectangle(cornerRadius: 3)
                .fill(color)
                .frame(width: 12, height: 12)
            Text(text)
        }
    }
}

private struct RoomLineRow: View {
    var line: PlanReport.RoomLine

    var body: some View {
        HStack(spacing: Theme.Spacing.m) {
            Image(systemName: line.room.symbolName)
                .foregroundStyle(Theme.accent)
                .frame(minWidth: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(line.room.title)
                if line.extra > 0 {
                    Text("+\(line.extra) extra")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            if line.planned > 0 {
                Text("\(line.done) of \(line.planned)")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct DayLineRow: View {
    var day: DayResult

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            HStack {
                Text(day.date, format: .dateTime.weekday(.wide).day().month())
                    .font(.headline)
                Spacer()
                if day.isComplete {
                    Label("Done", systemImage: "checkmark.circle.fill")
                        .labelStyle(.iconOnly)
                        .foregroundStyle(Theme.accent)
                }
            }
            if day.beforePlan && day.extraRooms.isEmpty {
                Text("Before your plan")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else if !day.isPlanned && day.extraRooms.isEmpty {
                Text("Rest day")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ForEach(day.planned) { room in
                let done = day.resetRooms.contains(room)
                Label {
                    Text("\(Text(room.title)) · \(done ? Text("Done") : Text("Not done"))")
                } icon: {
                    Image(systemName: done ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(done ? Theme.accent : .secondary)
                }
                .font(.subheadline)
            }
            ForEach(day.extraRooms) { room in
                Label {
                    Text("\(Text(room.title)) · Extra")
                } icon: {
                    Image(systemName: "plus.circle")
                        .foregroundStyle(.secondary)
                }
                .font(.subheadline)
            }
        }
        .padding(.vertical, Theme.Spacing.xs)
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview {
    NavigationStack {
        ReportsView()
    }
    .environment(AppModel.preview)
}

#Preview("With plan") {
    @Previewable @State var model: AppModel?
    NavigationStack {
        if let model {
            ReportsView()
                .environment(model)
                .modelContainer(model.store.container)
        }
    }
    .task {
        var history = PlanHistory()
        var plan = WeeklyPlan()
        for weekday in 1...7 { plan.days[weekday] = [.kitchen, .desk] }
        history.update(plan, now: .now.addingTimeInterval(-20 * 86_400))
        UserDefaults.standard.set(PlanStore.encode(history), forKey: PlanStore.key)
        model = await AppModel.previewWithHistory()
    }
}
#endif
