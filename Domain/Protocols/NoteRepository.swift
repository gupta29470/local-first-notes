//
//  NoteRepository.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 20/02/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   Defines the `NoteRepository` protocol — the single contract for all note
//   persistence operations. Every concrete store (SwiftData, in-memory, etc.)
//   conforms to this protocol, making the persistence layer fully swappable.
//
// Architecture Layer: Domain → Protocols
//   Sits at the innermost ring of Clean Architecture. It has ZERO knowledge of
//   SwiftData, CoreData, or any persistence framework — only Foundation types.
//
// Methods:
//   • create(title:body:tags:)        → Creates a new note, returns its UUID.
//   • fetchAll()                       → Returns every note without filtering.
//   • fetch(searchQuery:sortBy:page:pageSize:) → Paginated + filtered fetch.
//   • update(_:title:body:tags:)       → Full update of a note's fields.
//   • delete(_:)                       → Removes a note by its model object.
//   • fetchAllTags()                   → Aggregates all unique tags across notes.
//   • updateMediaIds(for:mediaIds:)    → Links media attachment IDs to a note.
//   • fetchById(_:)                    → Single-note lookup by UUID.
//   • updateFields(noteId:title:body:tags:) → Field-level update used by
//       conflict resolution during CloudKit sync.
//
// Integration:
//   - Consumed by `NotesListViewModel` for CRUD and pagination.
//   - Consumed by `RootView` for deep-link note lookups.
//   - Consumed by `BackgroundTaskManager` for orphan cleanup.
//   - Implemented by `SwiftDataNoteRepository` (production) and
//     `InMemoryNoteRepository` (previews / unit tests).
//

import Foundation
import SharedModels

protocol NoteRepository {
    func create(note: NoteRecord) throws
    
    func fetchAll() throws -> [NoteRecord]
    
    func fetch(limit: Int, offset: Int, searchQuery: String?, sortOption: SortOption) throws -> [NoteRecord]
    
    func update(_ note: NoteRecord) throws
    
    func delete(_ note: NoteRecord) throws
    
    func fetchAllTags() throws -> [String]
    
    func updateMediaIds(for noteId: UUID, mediaIds: [UUID])
    
    func fetchById(_ id: UUID) throws -> NoteRecord?
    
    func updateFields(noteId: UUID, title: String, body: String, tags: [String]) throws
}

