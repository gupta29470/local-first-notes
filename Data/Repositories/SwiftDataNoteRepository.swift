//
//  SwiftDataNoteRepository.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 25/02/26.
//
// MARK: - Code Documentation
//
// Purpose:
//   Production implementation of `NoteRepository` backed by SwiftData.
//   Every mutating operation also triggers side-effects:
//     1. Core Spotlight indexing  (via `SpotlightService`)
//     2. Widget timeline refresh  (via `WidgetCenter`)
//     3. Sync metadata tracking   (via `SyncMetadata` model)
//
// Architecture Layer: Data → Repositories
//   Concrete persistence that the Domain layer never sees directly.
//   Injected through `AppContainer` as a `NoteRepository`.
//
// Key Implementation Details:
//   • Uses `ModelContext` for all CRUD; `FetchDescriptor` for queries.
//   • `fetch(searchQuery:sortBy:page:pageSize:)` builds a compound
//     `#Predicate` (title OR body contains query) and applies offset-based
//     pagination via `fetchOffset` / `fetchLimit`.
//   • `create` inserts a `SyncMetadata` record alongside the note so that
//     `ConflictResolver` can do field-level merge on CloudKit conflicts.
//   • `updateFields` updates only the fields whose timestamps are newer,
//     supporting selective field-level sync resolution.
//   • `delete` also removes the associated `SyncMetadata` record.
//   • `fetchOrCreateMetadata(for:)` is a helper that lazily creates
//     `SyncMetadata` for notes that existed before the sync layer was added.
//
// Dependencies:
//   - SwiftData (`ModelContext`)
//   - `SpotlightService` (search indexing)
//   - `WidgetKit` (timeline reload)
//   - `SharedModels` (`NoteRecord`, `SyncMetadata`)
//
import Foundation
import SwiftData
import WidgetKit
import SharedModels

final class SwiftDataNoteRepository: NoteRepository {
    private let modelContext: ModelContext
    private let spotlightService = SpotlightService.shared
    private let conflictResolver = ConflictResolver.shared
    
    func fetch(limit: Int, offset: Int, searchQuery: String?, sortOption: SortOption = .dateDescending) throws -> [NoteRecord] {
       var descriptor = FetchDescriptor<NoteRecord>()
        
        if let query = searchQuery, !query.isEmpty {
            descriptor.predicate = #Predicate<NoteRecord> { note in
                note.title.localizedStandardContains(query) ||
                note.body.localizedStandardContains(query)
            }
        }
        
        switch sortOption {
        case .dateAscending:
            descriptor.sortBy = [SortDescriptor(\.updatedAt, order: .forward)]
        case .dateDescending:
            descriptor.sortBy = [SortDescriptor(\.updatedAt, order: .reverse)]
        case .titleAscending:
            descriptor.sortBy = [SortDescriptor(\.title, order: .forward)]
        case .titleDescending:
            descriptor.sortBy = [SortDescriptor(\.title, order: .reverse)]
        }
        
        descriptor.fetchLimit = limit
        descriptor.fetchOffset = offset
        
        return try modelContext.fetch(descriptor)
    }
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }
    
    func create(note: NoteRecord) throws  {
        modelContext.insert(note)
        
        let metadata = SyncMetadata(
            noteId: note.id,
            titleModifiedAt: note.createdAt,
            bodyModifiedAt: note.createdAt,
            tagsModifiedAt: note.createdAt,
            deviceId: conflictResolver.deviceId
        )
        
        modelContext.insert(metadata)
        
        try modelContext.save()
        
        spotlightService.indexNote(note)
        WidgetCenter.shared.reloadAllTimelines()
    }
    
    func fetchAll() throws -> [NoteRecord] {
        let descriptor = FetchDescriptor<NoteRecord>(
            sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
        )
        
        return try modelContext.fetch(descriptor)
    }
    
    func update(_ note: NoteRecord) throws {
        note.updatedAt = .now
        try modelContext.save()
        
        spotlightService.indexNote(note)
        WidgetCenter.shared.reloadAllTimelines()
    }
    
    func updateFields(noteId: UUID, title: String, body: String, tags: [String]) throws {
        guard let note = try fetchById(noteId) else {return}
        
        let now = Date.now
        let metadata = try fetchOrCreateMetadata(for: noteId)
        
        if title != note.title {
            note.title = title
            metadata.titleModifiedAt = now
        }
        
        if body != note.body {
            note.body = body
            metadata.bodyModifiedAt = now
        }
        
        if tags != note.tags {
            note.tags = tags
            metadata.tagsModifiedAt = now
        }
        
        metadata.deviceId = conflictResolver.deviceId
        note.updatedAt = now
        
        try modelContext.save()
        
        spotlightService.indexNote(note)
        WidgetCenter.shared.reloadAllTimelines()
    }
    
    func delete(_ note: NoteRecord) throws {
        let noteId = note.id
        
        modelContext.delete(note)
        try modelContext.save()
        
        spotlightService.deindexNote(withId: noteId)
        WidgetCenter.shared.reloadAllTimelines()
    }
    
    func fetchAllTags() throws -> [String] {
        let allNotes = try fetchAll()
        let allTags = allNotes.flatMap {$0.tags}
        return Array(Set(allTags)).sorted()
    }
    
    func updateMediaIds(for noteId: UUID, mediaIds: [UUID]) {
        let predicate = #Predicate<NoteRecord> { note in
            note.id == noteId
        }
        
        let descriptor = FetchDescriptor<NoteRecord>(predicate: predicate)
        
        guard let note = try? modelContext.fetch(descriptor).first else {
            return
        }
        
        note.mediaIds = mediaIds
        note.updatedAt = .now
        
        do {
            try modelContext.save()
        } catch {
            print("❌ Failed to update mediaIds: \(error)")
        }
    }
    
    func fetchById(_ id: UUID) throws -> NoteRecord? {
        let descriptor = FetchDescriptor<NoteRecord> (
            predicate: #Predicate<NoteRecord> { note in
                note.id == id
            }
        )
        
        return try modelContext.fetch(descriptor).first
    }
    
    private func fetchMetadata(for noteId: UUID) throws -> SyncMetadata? {
        let descriptor = FetchDescriptor<SyncMetadata>(
            predicate: #Predicate<SyncMetadata> {$0.noteId == noteId}
        )
        
        return try modelContext.fetch(descriptor).first
    }
    
    private func fetchOrCreateMetadata(for noteId: UUID) throws -> SyncMetadata {
        if let existing = try fetchMetadata(for: noteId) {
            return existing
        }
        
        let metadata = SyncMetadata(
            noteId: noteId,
            deviceId: conflictResolver.deviceId
        )
        
        modelContext.insert(metadata)
        
        return metadata
    }
}
