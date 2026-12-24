import Foundation
import SwiftData
import UIKit

/// Saved resets: a small local SwiftData store (no cloud sync) plus the
/// JPEG files in `PhotoStore`. Deleting a record always deletes its photos.
final class ResetStore {
    let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    init(inMemory: Bool = false) {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: inMemory, cloudKitDatabase: .none)
        do {
            container = try ModelContainer(for: Schema(versionedSchema: SchemaV1.self),
                                           migrationPlan: ResetMigrationPlan.self,
                                           configurations: configuration)
        } catch {
            // A broken store shouldn't stop the app opening; start fresh in memory.
            container = try! ModelContainer(for: ResetRecord.self,
                                            configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        }
    }

    /// The live store, or an empty in-memory one for UI tests
    /// (launch argument `-inMemoryStore`, debug builds only).
    static func live() -> ResetStore {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-inMemoryStore") {
            return ResetStore(inMemory: true)
        }
        #endif
        return ResetStore()
    }

    /// All resets, newest first.
    func records() -> [ResetRecord] {
        let descriptor = FetchDescriptor<ResetRecord>(sortBy: [SortDescriptor(\.finishedAt, order: .reverse)])
        return (try? context.fetch(descriptor)) ?? []
    }

    /// Saves a finished reset and its photos.
    func save(_ result: ResetResult, startedAt: Date, jobTexts: [String], source: JobSource) async {
        guard let beforeFile = await PhotoStore.save(result.before) else { return }
        var afterFile: String?
        if let after = result.after {
            afterFile = await PhotoStore.save(after)
        }
        let record = ResetRecord(
            id: result.id, startedAt: startedAt, finishedAt: result.date, room: result.room,
            beforeFile: beforeFile, afterFile: afterFile, jobTexts: jobTexts,
            jobsDone: result.jobsDone, jobsTotal: result.jobsTotal,
            secondsUsed: Int(result.timeUsed.components.seconds), source: source
        )
        context.insert(record)
        try? context.save()
    }

    func delete(_ record: ResetRecord) {
        PhotoStore.delete([record.beforeFile] + [record.afterFile].compactMap { $0 })
        context.delete(record)
        try? context.save()
    }

    /// "Delete all photos and history".
    func deleteAll() {
        try? context.delete(model: ResetRecord.self)
        try? context.save()
        PhotoStore.deleteAll()
    }
}
