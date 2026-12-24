import SwiftData
import SwiftUI

/// Every saved reset, newest first. Swipe a row to delete it.
struct HistoryView: View {
    @Environment(AppModel.self) private var model
    @Query(sort: \ResetRecord.finishedAt, order: .reverse) private var records: [ResetRecord]

    var body: some View {
        Group {
            if records.isEmpty {
                ContentUnavailableView("No Resets Yet", systemImage: "square.split.2x1",
                                       description: Text("Your before and after photos will show up here."))
            } else {
                List {
                    ForEach(records) { record in
                        // View-based link: History is itself pushed from Home,
                        // so a value-based destination declared here isn't seen.
                        NavigationLink {
                            HistoryDetailView(record: record)
                        } label: {
                            HistoryRow(record: record)
                        }
                    }
                    .onDelete { offsets in
                        for index in offsets { model.delete(records[index]) }
                    }
                }
            }
        }
        .navigationTitle("History")
    }
}

private struct HistoryRow: View {
    var record: ResetRecord
    @ScaledMetric(relativeTo: .body) private var thumbHeight: CGFloat = 64
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Thumbnail beside the text normally; above it at accessibility
    /// sizes, where the scaled thumbnail leaves too little room for text.
    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.Spacing.s))
            : AnyLayout(HStackLayout(spacing: Theme.Spacing.m))
    }

    var body: some View {
        layout {
            StoredPairView(record: record, cornerRadius: 10, showsCaptions: false)
                .frame(width: thumbHeight * (record.afterFile == nil ? 0.75 : 1.5), height: thumbHeight)
                // Same slot width for every row so the text lines up.
                .frame(width: thumbHeight * 1.5, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                Text(record.room.title)
                    .font(.headline)
                Text(record.finishedAt.dayLabel)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("\(record.jobsDone) of \(record.jobsTotal) jobs done")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, Theme.Spacing.xs)
        .accessibilityElement(children: .combine)
    }
}

/// One saved reset: the pair, its jobs, Share and Delete.
struct HistoryDetailView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    var record: ResetRecord

    @State private var shareImage: Image?
    @State private var isConfirmingDelete = false

    var body: some View {
        List {
            Section {
                StoredPairView(record: record, fullSize: true, cornerRadius: 20)
                    .aspectRatio(record.afterFile == nil ? 3 / 4 : 3 / 2, contentMode: .fit)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }
            Section {
                LabeledContent("Jobs done", value: "\(record.jobsDone) of \(record.jobsTotal)")
                LabeledContent("Time") {
                    Text(record.timeUsed, format: .units(allowed: [.minutes, .seconds], width: .abbreviated))
                }
            }
            Section("Jobs") {
                ForEach(record.jobTexts, id: \.self) { text in
                    Text(text)
                }
            }
            Section {
                Button("Delete Reset", role: .destructive) { isConfirmingDelete = true }
                    .frame(maxWidth: .infinity)
                    .confirmationDialog("Delete this reset?", isPresented: $isConfirmingDelete,
                                        titleVisibility: .visible) {
                        Button("Delete", role: .destructive) {
                            // Leave this screen first so it never reads a deleted record.
                            let record = record
                            dismiss()
                            Task {
                                try? await Task.sleep(for: .milliseconds(450))
                                model.delete(record)
                            }
                        }
                    } message: {
                        Text("Its photos are removed from this iPhone.")
                    }
            }
        }
        .navigationTitle(Text(record.room.title))
        .navigationSubtitle(Text(record.finishedAt, format: .dateTime.weekday(.wide).day().month().year()))
        .toolbar {
            if let shareImage {
                ToolbarItem(placement: .primaryAction) {
                    ShareLink(item: shareImage, preview: SharePreview("Before and after", image: shareImage))
                }
            }
        }
        .task(id: record.id) {
            guard let afterFile = record.afterFile,
                  let before = await PhotoStore.load(record.beforeFile),
                  let after = await PhotoStore.load(afterFile) else { return }
            shareImage = ShareCard.render(before: before, after: after,
                                         jobsDone: record.jobsDone, jobsTotal: record.jobsTotal)
        }
    }
}

extension Date {
    /// "Today", "Yesterday", or "Monday, Dec 21".
    var dayLabel: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(self) { return String(localized: "Today") }
        if calendar.isDateInYesterday(self) { return String(localized: "Yesterday") }
        return formatted(.dateTime.weekday(.wide).day().month())
    }
}
