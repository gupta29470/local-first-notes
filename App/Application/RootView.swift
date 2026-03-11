//
//  RootView.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 20/02/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   The root navigation host of the app. Sets up a `NavigationStack`,
//   lazily initializes the `NotesListViewModel`, and handles deep-link
//   presentation via a `.sheet`.
//
// Architecture Layer: App → Application (Root View)
//   Direct child of `LocalFirstNotesApp`. Owns the `NavigationStack` and
//   the ViewModel lifecycle.
//
// ViewModel Initialization:
//   • `viewModel` is an optional `@State`. It’s created in `.onAppear`
//     using the `AppContainer` from the environment, ensuring the
//     ModelContext is available before the ViewModel is constructed.
//   • Once created, `indexExistingNotesIfNeeded()` is called for one-time
//     Spotlight indexing.
//
// Deep Link Sheet:
//   • Observes `deeplinkManager.selectedNoteId`. When non-nil, a sheet
//     presents the target note.
//   • `handleDeepLinkNavigation(noteId:)` uses a 3-tier fallback:
//     1. Check `displayNotes` in-memory cache.
//     2. Call `viewModel.fetchById(...)` (repository lookup + cache).
//     3. Call `container.noteRepository.fetchById(...)` directly.
//   • If no note is found, `noteNotFoundView` shows a "Note Not Found" alert.
//
// Dependencies:
//   - SwiftUI (NavigationStack, sheet)
//   - `NotesListViewModel`, `NotesListView`, `NoteDetailView`
//   - `AppContainer`, `DeeplinkManager` (from environment)
//

import SwiftUI
import SharedModels

struct RootView: View {
    @Environment(AppContainer.self) private var container
    @Environment(DeeplinkManager.self) private var deeplinkManager
    @State private var viewModel: NotesListViewModel?
    
    var body: some View {
        NavigationStack {
            if let vm = viewModel {
                NotesListView(viewModel: vm)
            } else {
                ProgressView()
                    .onAppear {
                        viewModel = NotesListViewModel(
                            repository: container.noteRepository, mediaRepository: container.mediaRepository
                        )
                        
                        viewModel?.load()
                    }
            }
        }
        .sheet(isPresented: Binding(
            get: {deeplinkManager.selectedNoteId != nil},
            set: {if !$0 { deeplinkManager.clearDeeplink()}}
        )) {
            if let noteId = deeplinkManager.selectedNoteId {
                handleDeepLinkNavigation(noteId: noteId)
            }
        }
    }
    
    // handle deeplink navigation
    @ViewBuilder
    private func handleDeepLinkNavigation(noteId: UUID) -> some View {
        let note: NoteRecord? = viewModel?.displayNotes.first(where: {$0.id == noteId}) ??
        (viewModel?.fetchById(noteId)) ?? (try? container.noteRepository.fetchById(noteId))
         
         if let note = note {
            NavigationStack {
                NoteDetailView(
                    note: note,
                    availableTags: viewModel?.availableTags ?? [],
                    onUpdate: { title, body, tags in
                        return viewModel?.updateNote(note, title: title, body: body, tags: tags)
                    },
                    onDelete: {
                        if let vm = viewModel {
                            vm.delete(note)
                        } else {
                            try? container.noteRepository.delete(note)
                        }
                    }
                )
            }
        } else {
            noteNotFoundView
        }
    }
    
    private var noteNotFoundView: some View {
        NavigationStack {
            ContentUnavailableView(
                "Note Not Found",
                systemImage: "doc.text.magnifyingglass",
                description: Text("This note may have been deleted.")
            )
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") {
                        deeplinkManager.clearDeeplink()
                    }
                }
            }
        }
    }
}

#Preview {
    RootView()
        .environment(AppContainer())
        .environment(DeeplinkManager())
}
