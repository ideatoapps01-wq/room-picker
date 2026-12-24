import Foundation
import SwiftData

/// Version 1 of the saved data. New fields later go in a SchemaV2 with a
/// migration stage, so existing users never lose their history.
enum SchemaV1: VersionedSchema {
    static var versionIdentifier: Schema.Version { Schema.Version(1, 0, 0) }
    static var models: [any PersistentModel.Type] { [ResetRecord.self] }

    /// One finished reset. Photos are JPEG files in the app's private
    /// folder; only their file names are stored here.
    @Model
    final class ResetRecord {
        @Attribute(.unique) var id: UUID
        var startedAt: Date
        var finishedAt: Date
        var roomRaw: String
        var beforeFile: String
        var afterFile: String?
        var jobTexts: [String]
        var jobsDone: Int
        var jobsTotal: Int
        var secondsUsed: Int
        /// "photo" or "checklist".
        var sourceRaw: String

        init(id: UUID, startedAt: Date, finishedAt: Date, room: RoomType, beforeFile: String,
             afterFile: String?, jobTexts: [String], jobsDone: Int, jobsTotal: Int,
             secondsUsed: Int, source: JobSource) {
            self.id = id
            self.startedAt = startedAt
            self.finishedAt = finishedAt
            self.roomRaw = room.rawValue
            self.beforeFile = beforeFile
            self.afterFile = afterFile
            self.jobTexts = jobTexts
            self.jobsDone = jobsDone
            self.jobsTotal = jobsTotal
            self.secondsUsed = secondsUsed
            self.sourceRaw = source == .photo ? "photo" : "checklist"
        }
    }
}

typealias ResetRecord = SchemaV1.ResetRecord

extension ResetRecord {
    var room: RoomType { RoomType(rawValue: roomRaw) ?? .kitchen }
    var timeUsed: Duration { .seconds(secondsUsed) }
}

enum ResetMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}
