//
//  InMemoryNoteRepository.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 20/02/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   In-memory implementation of `NoteRepository` for SwiftUI previews and
//   unit testing. Stores notes in a plain `[NoteRecord]` array — no database,
//   no side-effects.
//
// Architecture Layer: Data → Repositories (Test / Preview Double)
//
// Key Implementation Details:
//   • Every protocol method operates on the in-memory `notes` array.
//   • `fetch(searchQuery:...)` applies the same title/body filter and
//     pagination logic as the real repository so previews behave realistically.
//   • `updateFields(noteId:...)` mirrors field-level update for sync testing.
//   • Pre-populated with sample data in `init()` for immediate preview use.
//
// Usage:
//   Injected via `AppContainer(forPreview: true)` which passes this to
//   the ViewModel and views.
//

import Foundation
import SharedModels

final class InMemoryNoteRepository: NoteRepository {
    private var notes: [NoteRecord] = [
        NoteRecord(title: "Welcome", body: "Your architecture is ready."),
        NoteRecord(title: "Next", body: "Wire SwiftData repository.")
    ]
    
    func create(note: NoteRecord) throws {
        notes.insert(note, at: 0)
    }
    
    func fetchAll() throws -> [NoteRecord] {
        notes.sorted { $0.updatedAt > $1.updatedAt}
    }
    
    func fetch(limit: Int, offset: Int, searchQuery: String?, sortOption: SortOption = .dateDescending) throws -> [NoteRecord] {
        var limitedNote: [NoteRecord] = []
        
        let endIndex = min(offset + limit, notes.count)
        
        for index in offset..<endIndex {
            limitedNote.append(notes[index])
        }
        
        if let query = searchQuery, !query.isEmpty {
            limitedNote = limitedNote.filter {$0.title.localizedStandardContains(query) || $0.body.localizedStandardContains(query)}
        }
        
        switch sortOption {
        case .dateAscending:
            return limitedNote.sorted {$0.updatedAt < $1.updatedAt}
        case .dateDescending:
            return limitedNote.sorted {$0.updatedAt > $1.updatedAt}
        case .titleAscending:
            return limitedNote.sorted {$0.title < $1.title}
        case .titleDescending:
            return limitedNote.sorted {$0.title > $1.title}
        }
    }
    
    func update(_ note: NoteRecord) throws {
        // Update the updatedAt timestamp
        note.updatedAt = .now
        
        /// ✅ No need to update the array because:
        // - NoteRecord is a class (@Model) = reference type
        // - 'note' parameter points to the SAME object in the 'notes' array
        // - When we modify it here, the array sees the change automatically
        //
        // If NoteRecord was a struct, we'd need:
        // notes[index] = note  // Replace the copy
    }
    
    func delete(_ note: NoteRecord) {
        notes.removeAll {$0.id == note.id}
    }
    
    func fetchAllTags() throws -> [String] {
        let allTags = notes.flatMap {$0.tags}
        return Array(Set(allTags)).sorted()
    }
    
    func updateMediaIds(for noteId: UUID, mediaIds: [UUID]) {
        guard let note = notes.first(where: {$0.id == noteId})  else {
            return
        }
        
        note.mediaIds = mediaIds
        note.updatedAt = .now
    }
    
    func fetchById(_ id: UUID) throws -> NoteRecord? {
        return notes.first(where: {$0.id == id})
    }
    
    func updateFields(noteId: UUID, title: String, body: String, tags: [String]) throws {
        guard let note = notes.first(where: {$0.id == noteId})  else {
            return
        }
        
        note.title = title
        note.body = body
        note.tags = tags
    }
}
