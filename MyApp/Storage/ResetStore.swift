import Foundation
import os
import SwiftData
import UIKit

/// Saved resets: a small local SwiftData store (no cloud sync) plus the
/// JPEG files in `PhotoStore`. Deleting a record always deletes its photos.
final class ResetStore {
    let container: ModelContainer
    private var context: ModelContext { container.mainContext }
    private let logger = Logger(subsystem: "com.ideatoapps.roomreset", category: "ResetStore")

    /// True when the saved store couldn't be opened and this one is a
    /// temporary in-memory stand-in. The real store and its photos are
    /// still on disk, so nothing here may delete photo files in bulk.
    private(set) var isDegraded = false

    init(inMemory: Bool = false) {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: inMemory, cloudKitDatabase: .none)
        do {
            container = try ModelContainer(for: Schema(versionedSchema: SchemaV1.self),
                                           migrationPlan: ResetMigrationPlan.self,
                                           configurations: configuration)
        } catch {
            // A broken store shouldn't stop the app opening; use a temporary
            // one in memory, and leave the saved store and photos alone.
            logger.fault("Couldn't open the reset store: \(error, privacy: .public)")
            container = try! ModelContainer(for: ResetRecord.self,
                                            configurations: ModelConfiguration(isStoredInMemoryOnly: true))
            isDegraded = true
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
        do {
            return try context.fetch(descriptor)
        } catch {
            logger.error("Couldn't read resets: \(error, privacy: .public)")
            return []
        }
    }

    /// Saves a finished reset and its photos.
    func save(_ result: ResetResult, startedAt: Date, jobTexts: [String], source: JobSource) async {
        guard let beforeFile = await PhotoStore.save(result.before) else {
            logger.error("Couldn't save the before photo; the reset wasn't saved.")
            return
        }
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
        do {
            try context.save()
        } catch {
            // Don't leave photo files that no record points to.
            logger.error("Couldn't save a reset: \(error, privacy: .public)")
            context.delete(record)
            PhotoStore.delete([beforeFile] + [afterFile].compactMap { $0 })
        }
    }

    /// Deletes the record first, and its photos only once that's saved,
    /// so a failed save never leaves a record pointing at missing photos.
    func delete(_ record: ResetRecord) {
        let files = [record.beforeFile] + [record.afterFile].compactMap { $0 }
        context.delete(record)
        do {
            try context.save()
            PhotoStore.delete(files)
        } catch {
            logger.error("Couldn't delete a reset: \(error, privacy: .public)")
            context.rollback()
        }
    }

    /// "Delete all photos and history".
    func deleteAll() {
        do {
            try context.delete(model: ResetRecord.self)
            try context.save()
        } catch {
            logger.error("Couldn't delete all resets: \(error, privacy: .public)")
            context.rollback()
            return
        }
        // While degraded, the photos belong to the store that couldn't be
        // opened, not this one, so keep them.
        guard !isDegraded else { return }
        PhotoStore.deleteAll()
    }
}
