//
//  SwiftDataMediaRepository.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 27/02/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   Production implementation of `MediaRepository` backed by SwiftData.
//   Persists `MediaAttachment` records and delegates physical file deletion
//   to `MediaStorageService`.
//
// Architecture Layer: Data → Repositories
//   Works alongside `SwiftDataNoteRepository` to manage the one-to-many
//   relationship between notes and their media attachments.
//
// Key Implementation Details:
//   • `fetchMediaForNote(_:)` uses a `#Predicate` filtering on `noteId`.
//   • `saveMedia(_:)` inserts into `ModelContext` and calls `context.save()`.
//   • `deleteMedia(_:)` removes the SwiftData record AND deletes the
//     underlying file via `MediaStorageService.shared.deleteMedia(fileName:)`.
//   • `deleteAllMediaForNote(_:)` fetches all attachments for a note, deletes
//     each file from disk, then removes the records from the ModelContext.
//
// Dependencies:
//   - SwiftData (`ModelContext`)
//   - `MediaStorageService` (file I/O)
//   - `SharedModels` (`MediaAttachment`)
//

import Foundation
import SwiftData
import SharedModels

final class SwiftDataMediaRepository: MediaRepository {
    private let context: ModelContext
    private let storageService = MediaStorageService.shared
    
    init(context: ModelContext) {
        self.context = context
    }
    
    func fetchMediaForNote(_ noteId: UUID) -> [MediaAttachment] {
        let predicate = #Predicate<MediaAttachment> { attachment in
            attachment.noteId == noteId
        }
        
        let descriptor = FetchDescriptor<MediaAttachment>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )
        
        return (try? context.fetch(descriptor)) ?? []
    }
    
    func saveMedia(_ attachment: MediaAttachment) {
        context.insert(attachment)
        try? context.save()
    }
    
    func deleteMedia(_ attachment: MediaAttachment) {
        try? storageService.deleteMedia(fileName: attachment.fileName)
        
        context.delete(attachment)
        try? context.save()
    }
    
    func deleteAllMediaForNote(_ noteId: UUID) {
        let mediaList = fetchMediaForNote(noteId)
        
        for media in mediaList {
            try? storageService.deleteMedia(fileName: media.fileName)
            context.delete(media)
        }
        
        try? context.save()
    }
}
