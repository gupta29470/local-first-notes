//
//  AppContainer.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 20/02/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   Lightweight dependency injection container that holds the concrete
//   repository instances and exposes them as protocol types. Injected
//   into the SwiftUI environment so every view can access persistence.
//
// Architecture Layer: App → DI
//   Acts as the composition root. Created once in `LocalFirstNotesApp`
//   and passed down via `.environment(container)`.
//
// Initializers:
//   • `init(context:)` → Production path. Receives the ModelContext from
//     the ModelContainer and creates `SwiftDataNoteRepository` +
//     `SwiftDataMediaRepository`.
//   • `init(forPreview:)` → Preview / testing path. Creates
//     `InMemoryNoteRepository` + `InMemoryMediaRepository` with no
//     database dependency.
//
// Properties:
//   • `noteRepository: NoteRepository`   → Protocol-typed, used by ViewModel.
//   • `mediaRepository: MediaRepository` → Protocol-typed, used by Editor/Detail.
//
// Dependencies:
//   - Observation (`@Observable` macro)
//   - All four repository implementations
//

import Foundation
import SwiftData

@Observable
final class AppContainer {
    var noteRepository: NoteRepository
    var mediaRepository: MediaRepository
    
    init(modelContext: ModelContext) {
        self.noteRepository = SwiftDataNoteRepository(modelContext: modelContext)
        self.mediaRepository = SwiftDataMediaRepository(context: modelContext)
    }
    
    init() {
        self.noteRepository = InMemoryNoteRepository()
        self.mediaRepository = InMemoryMediaRepository()
    }
}
