//
//  MediaRepository.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 27/02/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   Defines the `MediaRepository` protocol — the contract for all media
//   attachment persistence operations (images, videos). Mirrors the
//   `NoteRepository` pattern to keep persistence swappable.
//
// Architecture Layer: Domain → Protocols
//   Pure abstraction with no dependency on SwiftData or file-system APIs.
//
// Methods:
//   • fetchMediaForNote(_:)       → Returns all `MediaAttachment` records
//       linked to a given note UUID.
//   • saveMedia(_:)               → Persists a single `MediaAttachment` record.
//   • deleteMedia(_:)             → Removes a single media record (and its
//       underlying file via `MediaStorageService`).
//   • deleteAllMediaForNote(_:)   → Bulk-deletes every media record for a note.
//
// Integration:
//   - Consumed by `NoteEditorView` for photo attachment management.
//   - Consumed by `NoteDetailView` for loading gallery images.
//   - Consumed by `BackgroundTaskManager` for orphan media cleanup.
//   - Implemented by `SwiftDataMediaRepository` (production) and
//     `InMemoryMediaRepository` (previews / unit tests).
//

import Foundation
import SharedModels

protocol MediaRepository {
    func fetchMediaForNote(_ noteId: UUID) -> [MediaAttachment]
    
    func saveMedia(_ attachment: MediaAttachment)
    
    func deleteMedia(_ attachment: MediaAttachment)
    
    func deleteAllMediaForNote(_ noteId: UUID)
}
