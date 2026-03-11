//
//  InMemoryMediaRepository.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 27/02/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   In-memory implementation of `MediaRepository` for SwiftUI previews and
//   unit testing. Stores `MediaAttachment` records in a plain array.
//   No file-system operations are performed.
//
// Architecture Layer: Data → Repositories (Test / Preview Double)
//
// Key Implementation Details:
//   • `fetchMediaForNote(_:)` filters the array by `noteId`.
//   • `deleteMedia(_:)` removes by matching `id`.
//   • `deleteAllMediaForNote(_:)` removes all entries with a given `noteId`.
//
// Usage:
//   Injected via `AppContainer(forPreview: true)`.
//

import Foundation
import SharedModels

final class InMemoryMediaRepository: MediaRepository {
    private var mediaStorage: [MediaAttachment] = []
    
    func fetchMediaForNote(_ noteId: UUID) -> [MediaAttachment] {
        mediaStorage.filter {$0.noteId == noteId}
            .sorted {$0.createdAt < $1.createdAt}
    }
    
    func saveMedia(_ attachment: MediaAttachment) {
        mediaStorage.append(attachment)
    }
    
    func deleteMedia(_ attachment: MediaAttachment) {
        mediaStorage.removeAll {$0.id == attachment.id}
    }
    
    func deleteAllMediaForNote(_ noteId: UUID) {
        mediaStorage.removeAll {$0.noteId == noteId}
    }
}
