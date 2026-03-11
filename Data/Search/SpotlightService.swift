//
//  SpotlightService.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 06/03/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   Singleton service that manages Core Spotlight indexing so notes appear
//   in system-wide search results. Each note is indexed as a
//   `CSSearchableItem` with title, body (contentDescription), and tags
//   (keywords).
//
// Architecture Layer: Data → Search
//   Called by `SwiftDataNoteRepository` after create/update/delete, and by
//   `BackgroundTaskManager` during periodic re-index tasks.
//
// Key Methods:
//   • `indexNote(_:)` → Indexes a single `NoteRecord` using its UUID as
//     the `uniqueIdentifier`.
//   • `indexNotes(_:)` → Batch-indexes an array of notes in one call.
//   • `deindexNote(_:)` → Removes a single note from the Spotlight index.
//   • `deindexAllNotes()` → Wipes the entire domain from the index.
//   • `reindexAllNotes(_:)` → Full re-index: deletes all existing entries
//     then batch-indexes the provided notes.
//   • `createSearchableItem(from:)` → Private helper that builds a
//     `CSSearchableItem` with a `CSSearchableItemAttributeSet` containing
//     title, contentDescription, keywords, and contentModificationDate.
//
// Spotlight Details:
//   - Domain identifier: "com.gupta.LocalFirstNotes.dev.notes"
//   - Expiration: `.distantFuture` (items never expire automatically)
//   - Activity type (for deep links): "com.gupta.LocalFirstNotes.dev.viewNote"
//
// Dependencies:
//   - CoreSpotlight (`CSSearchableIndex`, `CSSearchableItem`)
//   - `SharedModels` (`NoteRecord`)
//

import Foundation
import CoreSpotlight
import MobileCoreServices
import UniformTypeIdentifiers
import SharedModels

// with this service we can search notes from app search
final class SpotlightService {
    static let shared = SpotlightService()
    
    private let searchableIndex = CSSearchableIndex.default()
    
    private init() {}
    
    func indexNote(_ note: NoteRecord) {
        let searchableItem = createSearchableItem(from: note)
        
        searchableIndex.indexSearchableItems([searchableItem]) { error in
            if let error = error {
                print("❌ Spotlight: Failed to index note \(note.id): \(error.localizedDescription)")
            } else {
                print("✅ Spotlight: Indexed note '\(note.title)'")
            }
        }
    }
    
    func indexNotes(_ notes: [NoteRecord]) {
        let searchableItems = notes.map {
            createSearchableItem(from: $0)
        }
        
        searchableIndex.indexSearchableItems(searchableItems) { error in
            if let error = error {
                print("❌ Spotlight: Failed to index \(notes.count) notes: \(error.localizedDescription)")
            } else {
                print("✅ Spotlight: Indexed \(notes.count) notes")
            }
        }
    }
    
    func deindexNote(withId noteId: UUID) {
        let identifier = noteId.uuidString
        
        searchableIndex.deleteSearchableItems(withIdentifiers: [identifier]) { error in
            if let error = error {
                print("❌ Spotlight: Failed to deindex note \(identifier): \(error.localizedDescription)")
            } else {
                print("✅ Spotlight: Deindexed note \(identifier)")
            }
        }
    }
    
    func deindexAllNotes() {
        searchableIndex.deleteSearchableItems(withDomainIdentifiers: ["notes"]) { error in
            if let error = error {
                print("❌ Spotlight: Failed to deindex all notes: \(error.localizedDescription)")
            } else {
                print("✅ Spotlight: Deindexed all notes")
            }
        }
    }
    
    func reindexAllNotes(_ notes: [NoteRecord]) {
        searchableIndex.deleteAllSearchableItems { error in
            if let error = error {
                print("❌ Spotlight: Failed to clear index: \(error.localizedDescription)")
                return
            }
            
            self.indexNotes(notes)
        }
    }
    
    private func createSearchableItem(from note: NoteRecord) -> CSSearchableItem {
        let attributeSet = CSSearchableItemAttributeSet(contentType: .text)
        
        attributeSet.title = note.title
        attributeSet.contentDescription = note.body
        
        attributeSet.keywords = note.tags
        
        attributeSet.contentCreationDate = note.createdAt
        attributeSet.contentModificationDate = note.updatedAt
        
        attributeSet.creator = "LocalFirstNotes"
        
        if !note.mediaIds.isEmpty {
            attributeSet.thumbnailData = nil
        }
        
        let item = CSSearchableItem(
            uniqueIdentifier: note.id.uuidString,
            domainIdentifier: "notes",
            attributeSet: attributeSet
        )
        
        item.expirationDate = nil
        
        return item
    }
}

/*
 Widgets + App Groups — self-contained feature, teaches App Extensions
 Modularization — Swift Package to share code between app and widget
 Custom Navigation Transitions — polish the UX
 CloudKit Sync — hardest feature, save for when you're comfortable
 Background Tasks — pairs with CloudKit syncing
 Universal Links — server-side setup needed


 */
