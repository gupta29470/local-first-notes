//
//  BackgroundTaskManager.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 09/03/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   Singleton that registers and handles iOS Background Tasks. Performs
//   maintenance work while the app is suspended:
//     1. BGAppRefreshTask — Lightweight: re-indexes Spotlight, refreshes
//        the widget timeline.
//     2. BGProcessingTask — Heavier: cleans orphaned `SyncMetadata` and
//        `MediaAttachment` records that no longer have a parent note.
//
// Architecture Layer: Data → Background
//   Operates independently from the main UI. Creates its own `ModelContext`
//   from a shared `ModelContainer` so it can read/write SwiftData on a
//   background thread without conflicting with the main context.
//
// Task Identifiers (registered in Info.plist):
//   • "com.gupta.LocalFirstNotes.dev.apprefresh"  → BGAppRefreshTask
//   • "com.gupta.LocalFirstNotes.dev.dbcleanup"   → BGProcessingTask
//
// Key Methods:
//   • `registerTasks(modelContainer:)` → Called BEFORE the ModelContainer
//     is created in the App struct. Registers both task handlers with
//     `BGTaskScheduler`.
//   • `scheduleAppRefresh()` → Requests the next refresh (earliest: +1 hour).
//   • `scheduleDatabaseCleanup()` → Requests the next cleanup (earliest:
//     +24 hours, requires power).
//   • `handleAppRefresh(_:)` → Fetches all notes, calls
//     `SpotlightService.reindexAllNotes`, reloads widget timelines, then
//     schedules the next refresh.
//   • `handleDatabaseCleanup(_:)` → Runs `clearOrphanedMetadata()` and
//     `clearOrphanedMedia()` to remove dangling records.
//   • `clearOrphanedMetadata()` → Deletes `SyncMetadata` rows whose
//     `noteId` doesn't match any existing `NoteRecord`.
//   • `clearOrphanedMedia()` → Deletes `MediaAttachment` rows whose
//     `noteId` doesn't match any existing `NoteRecord`, plus their files.
//
// Dependencies:
//   - BackgroundTasks (`BGTaskScheduler`, `BGAppRefreshTaskRequest`,
//     `BGProcessingTaskRequest`)
//   - SwiftData (`ModelContainer`, `ModelContext`)
//   - `SpotlightService`, `MediaStorageService`
//   - WidgetKit (`WidgetCenter`)
//   - `SharedModels` (`NoteRecord`, `SyncMetadata`, `MediaAttachment`)
//

import Foundation
import BackgroundTasks
import SwiftData
import SharedModels
import WidgetKit

final class BackgroundTaskManager {
    static let shared = BackgroundTaskManager()
    
    private init() {}
    
    static let appRefreshId = "com.gupta.LocalFirstNotes.dev.apprefresh"
    static let dbCleanupId = "com.gupta.LocalFirstNotes.dev.dbcleanup"
    
    func registerTasks() {
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: Self.appRefreshId,
            using: nil
        ) { task in
            self.handleAppRefresh(task as! BGAppRefreshTask)
        }
        
        BGTaskScheduler.shared.register(
            forTaskWithIdentifier: Self.dbCleanupId,
            using: nil
        ) { task in
            self.handleDatabaseCleanup(task as! BGProcessingTask)
        }
    }
    
    func scheduleDatabaseCleanup() {
            let request = BGProcessingTaskRequest(identifier: Self.dbCleanupId)
            request.earliestBeginDate = Date(timeIntervalSinceNow: 60 * 60) // 1 hour
            request.requiresNetworkConnectivity = false
            request.requiresExternalPower = false
            
            do {
                try BGTaskScheduler.shared.submit(request)
                print("✅ Database cleanup scheduled")
            } catch {
                print("❌ Failed to schedule db cleanup: \(error)")
            }
        }
    
    func scheduleAppRefresh() {
        let request = BGAppRefreshTaskRequest(identifier: Self.appRefreshId)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 15 * 60) // 15 min
        
        do {
            try  BGTaskScheduler.shared.submit(request)
        } catch {
            print("❌ Failed to schedule app refresh: \(error)")
        }
    }
    
    private func handleAppRefresh(_ task: BGAppRefreshTask) {
        scheduleAppRefresh()
        
        let operation = Task {
            do {
                let context = createModelContext()
                let allNotes = try context.fetch(FetchDescriptor<NoteRecord>())
                SpotlightService.shared.reindexAllNotes(allNotes)
                
                WidgetCenter.shared.reloadAllTimelines()
                
                task.setTaskCompleted(success: true)
            } catch {
                task.setTaskCompleted(success: false)
            }
        }
        
        task.expirationHandler = {
            operation.cancel()
        }
    }
    
    private func handleDatabaseCleanup(_ task: BGProcessingTask) {
        scheduleDatabaseCleanup()
        
        let operation = Task {
            do {
                let context = createModelContext()
                
                try clearOrphanedMetada(context: context)
                
                try clearOrphanedMedia(context: context)
                
                task.setTaskCompleted(success: true)
            } catch {
                task.setTaskCompleted(success: false)
            }
        }
        
        task.expirationHandler = {
            operation.cancel()
        }
    }
    
    private func clearOrphanedMetada(context: ModelContext) throws {
        let allMetadata = try context.fetch(FetchDescriptor<SyncMetadata>())
        let allNoteIds = Set(try context.fetch(FetchDescriptor<NoteRecord>()).map(\.id))
        
        var deletedCount = 0
        for metadata in allMetadata {
            if !allNoteIds.contains(metadata.noteId) {
                context.delete(metadata)
                deletedCount += 1
            }
        }
        
        if deletedCount > 0 {
            try context.save()
        }
    }
    
    private func clearOrphanedMedia(context: ModelContext) throws {
        let allMedia = try context.fetch(FetchDescriptor<MediaAttachment>())
        let allNoteIds = Set(try context.fetch(FetchDescriptor<NoteRecord>()).map(\.id))
        
        var deletedCount = 0
        for media in allMedia {
            if !allNoteIds.contains(media.noteId) {
                context.delete(media)
                deletedCount += 1
            }
        }
        
        if deletedCount > 0 {
            try context.save()
        }
    }
    
    private func createModelContext() -> ModelContext {
        let config = ModelConfiguration(
            "LocalFirstNotes",
            groupContainer: .identifier("group.com.gupta.LocalFirstNotes.dev"),
            cloudKitDatabase: .private("iCloud.com.gupta.LocalFirstNotes.dev")
        )
        
        let container = try! ModelContainer(
            for: NoteRecord.self, MediaAttachment.self, SyncMetadata.self,
            configurations: config
        )
        
        return ModelContext(container)
    }
}
