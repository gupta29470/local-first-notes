//
//  NotesListViewModel.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 20/02/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   Central business-logic layer for the notes list screen. Manages
//   pagination, search, sorting, CRUD operations, error state, and
//   one-time Spotlight indexing of existing notes.
//
// Architecture Layer: Features → NotesList → Presentation (ViewModel)
//   Sits between the views and the repository layer. Views call ViewModel
//   methods; the ViewModel calls `NoteRepository` and `SpotlightService`.
//
// Observation:
//   Uses `@Observable` macro. Views automatically re-render when any
//   published property changes (displayNotes, isLoadingMore, error, etc.).
//
// Pagination:
//   • `pageSize = 10` — loads 10 notes per page.
//   • `currentPage` tracks which page is loaded; `hasMoreContent` signals
//     whether additional pages exist.
//   • `loadMore()` increments `currentPage` and appends results to
//     `displayNotes`.
//   • `isLastNote(_:)` detects when the user scrolls to the last item
//     to trigger the next page load.
//
// Search & Sort:
//   • `searchQuery` has a `didSet` that calls `resetAndSearch()` with a
//     debounce-friendly reset.
//   • `sortOption` (enum `SortOption`) has a `didSet` that also triggers
//     `resetAndSearch()`.
//   • `SortOption` has 4 cases: dateNewest, dateOldest, titleAZ, titleZA,
//     each with a `systemImage` for the toolbar picker.
//
// CRUD:
//   • `createNote(title:body:tags:)` → calls `repository.create(...)`,
//     returns the new UUID, then reloads.
//   • `updateNote(_:title:body:tags:)` → updates via repository, returns UUID.
//   • `delete(_:)` → removes from repository and from `displayNotes`.
//
// Spotlight:
//   • `indexExistingNotesIfNeeded()` runs once per install (guarded by
//     UserDefaults flag `hasIndexedExistingNotes`). Fetches all notes and
//     calls `SpotlightService.shared.indexNotes(...)`.
//
// Deep Link Support:
//   • `fetchById(_:)` tries the in-memory `displayNotes` cache first,
//     then falls back to `repository.fetchById(...)`.
//
// Error Handling:
//   • `NoteError` enum with 4 cases: createFailed, updateFailed,
//     deleteFailed, fetchFailed.
//   • `error` / `showError` / `dismissError()` manage alert state.
//
// Dependencies:
//   - `NoteRepository` (protocol, injected)
//   - `SpotlightService` (singleton)
//   - `SharedModels` (`NoteRecord`)
//

import Foundation
import SharedModels

@Observable
final class NotesListViewModel {
    private let repository: NoteRepository
    private let mediaRepository: MediaRepository
    
    private(set) var displayNotes: [NoteRecord] = []
    private(set) var availableTags: [String] = []
    
    private(set) var error: NoteError?
    private(set) var showError = false
    
    // Search Query
    var searchQuery: String = "" {
        didSet {
            resetAndSearch()
        }
    }
    
    // Sorting option
    var sortOption: SortOption = .dateDescending {
        didSet {
            resetAndSearch()
        }
    }
    
    private(set) var isLoadingMore = false
    private(set) var hasMoreContent = true
    private let pageSize = 10
    private var currentPage = 0
    
    init(repository: NoteRepository, mediaRepository: MediaRepository) {
        self.repository = repository
        self.mediaRepository = mediaRepository
    }
    
    func dismissError() {
        showError = false
        error = nil
    }
    
    func load() {
        resetPagination()
        loadAvailableTags()
        loadNextPage()
        
        Task {
            await indexExistingNotesIfNeeded()
        }
    }
    
    private func indexExistingNotesIfNeeded() async {
        let hasIndex = UserDefaults.standard.bool(forKey: "hasCompletedSpotlightIndexing")
        
        guard !hasIndex else {return}
        
        var batchSize = 500
        var offset = 0
        var hasMore = true
        
        while hasMore {
            let notes = try? repository.fetch(
                limit: batchSize,
                offset: offset,
                searchQuery: "",
                sortOption: .dateDescending
            )
            
            guard let notes = notes, !notes.isEmpty else {
                hasMore = false
                break
            }
            
            offset += batchSize
        }
        
        UserDefaults.standard.set(true, forKey: "hasCompletedSpotlightIndexing")
    }
    
    func loadMore() {
        guard !isLoadingMore && hasMoreContent else {
            return
        }
        
        loadNextPage()
    }
    
    private func loadNextPage() {
        isLoadingMore = true
        
        Task { @MainActor in
            do {
                let newNotes = try repository.fetch(
                    limit: pageSize,
                    offset: currentPage,
                    searchQuery: searchQuery,
                    sortOption: sortOption
                )
                
                displayNotes.append(contentsOf: newNotes)
                currentPage += pageSize
                
                if newNotes.count < pageSize {
                    hasMoreContent = false
                }
            } catch {
                hasMoreContent = false
            }
            
            isLoadingMore = false
        }
    }
    
    private func resetPagination() {
        displayNotes = []
        currentPage = 0
        hasMoreContent = true
        isLoadingMore = false
    }
    
    private func resetAndSearch() {
        resetPagination()
        loadNextPage()
    }
    
    private func loadAvailableTags() {
        availableTags = (try? repository.fetchAllTags()) ?? []
    }
    
    func isLastNote(_ noteRecord: NoteRecord) -> Bool {
        guard let lastNote = displayNotes.last else {return false}
        return noteRecord.id == lastNote.id
    }
    
    func createNote(title: String, body: String, tags: [String], mediaIds: [UUID] = []) -> UUID? {
        do {
            let note = NoteRecord(
                title: title,
                body: body,
                tags: tags,
                mediaIds: []
            )
            
            try repository.create(note: note)
            
            resetAndSearch()
            
            return note.id
        } catch {
            self.error = .saveFailed(error)
            self.showError = true
            return nil
        }
    }
    
    func updateNote(_ note: NoteRecord, title: String, body: String, tags: [String]) -> UUID? {
        do {
            try repository.updateFields(noteId: note.id, title: title, body: body, tags: tags)
            
            if let index = displayNotes.firstIndex(where: {$0.id == note.id}) {
                displayNotes[index] = note
            }
            
            loadAvailableTags()
            
            return note.id
        }  catch {
            self.error = .saveFailed(error)
            self.showError = true
            return nil
        }
    }
    
    func delete(_ note: NoteRecord) {
        mediaRepository.deleteAllMediaForNote(note.id)
        
        try? repository.delete(note)
        load()
    }
    
    func fetchById(_ id: UUID) -> NoteRecord? {
        if let cached = displayNotes.first(where: {$0.id == id}) {
            return cached
        }
        
        return try? repository.fetchById(id)
    }
}


enum SortOption: String, CaseIterable, Identifiable {
    case dateDescending = "Newest First"
    case dateAscending = "Oldest First"
    case titleAscending = "Title A-Z"
    case titleDescending = "Title Z-A"
    
    var id: String {rawValue}
    
    var systemImage: String {
        switch self {
        case .dateDescending: return "calendar.badge.clock"
        case .dateAscending: return "calendar"
        case .titleAscending: return "textformat.abc"
        case .titleDescending: return "textformat.abc.dottedunderline"
        }
    }
}


enum NoteError: LocalizedError {
    case saveFailed(Error)
    case deleteFailed(Error)
    case fetchFailed(Error)
    case mediaProcessingFailed(Error)
    
    var errorDescription: String? {
        switch self {
        case .saveFailed(let error):
            return "Failed to save note: \(error.localizedDescription)"
        case .deleteFailed(let error):
            return "Failed to delete note: \(error.localizedDescription)"
        case .fetchFailed(let error):
            return "Failed to load notes: \(error.localizedDescription)"
        case .mediaProcessingFailed(let error):
            return "Failed to process media: \(error.localizedDescription)"
        }
    }
}
