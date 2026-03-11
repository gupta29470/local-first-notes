//
//  NotesListView.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 20/02/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   Main list screen that displays all notes with search, sort, pagination,
//   create-note sheet, swipe-to-delete, pull-to-refresh, and sync status.
//
// Architecture Layer: Features → NotesList → Presentation (View)
//   Driven by `NotesListViewModel`. Delegates all business logic upward;
//   this file is purely declarative UI.
//
// Layout:
//   • Group switches between a ProgressView (initial load), an empty-state
//     `ContentUnavailableView`, or a `notesList`.
//   • `.searchable` bound to `viewModel.searchQuery` for real-time filtering.
//   • Toolbar: sort picker (leading), create button + sync indicator (trailing).
//
// Notes List:
//   • `NoteRowView` renders each row with title, body preview, relative date,
//     word count, and a blue dot for notes < 24 h old.
//   • `highlightSearchText(_:)` (Text extension) is a placeholder for future
//     search-term highlighting.
//   • `.matchedTransitionSource(id:in:)` pairs with
//     `.navigationTransition(.zoom(...))` on the destination for iOS 18’s
//     hero zoom animation.
//   • Infinite scroll: `.onAppear` on each row checks `isLastNote(_:)` to
//     trigger `loadMore()`.
//   • Loading spinner shown when `isLoadingMore` is true.
//   • "All Caught Up" footer when `hasMoreContent` is false.
//
// Navigation:
//   • `NavigationLink(value: note)` + `.navigationDestination(for: NoteRecord.self)`
//     pushes `NoteDetailView` with the zoom transition.
//
// Sync Status (Toolbar):
//   • Reads `SyncMonitor` from the environment; shows cloud icon, spinner,
//     filled cloud, or exclamation cloud based on `syncMonitor.state`.
//
// Create Note:
//   • Sheet presents `NoteEditorView` in CREATE mode.
//   • `onSave` closure calls `viewModel.createNote(...)` with spring animation.
//
// Error Handling:
//   • `.alert` bound to `viewModel.showError` displays the error message.
//
// Dependencies:
//   - SwiftUI, SharedModels
//   - `NotesListViewModel`, `NoteEditorView`, `NoteDetailView`
//   - `SyncMonitor` (environment)
//

import SwiftUI
import SharedModels


struct NotesListView: View {
    @Namespace private var heroAnimation
    @State var viewModel: NotesListViewModel
    @State private var isShowingEditor = false
    
    @Environment(SyncMonitor.self) private var syncMonitor
    
    var body: some View {
        Group {
            if viewModel.displayNotes.isEmpty && viewModel.isLoadingMore {
                ProgressView("Loading notes...")
            }
            else if viewModel.displayNotes.isEmpty {
                emptyStateView
            } else {
                notesList
            }
        }
        .navigationTitle("Notes")
        .searchable(
            text: $viewModel.searchQuery,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "Search Notes"
        )
        .background(Color(.systemGroupedBackground))
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Menu {
                    Picker("Sort By", selection: $viewModel.sortOption) {
                        ForEach(SortOption.allCases) { option in
                            Label(option.rawValue, systemImage: option.systemImage)
                                .tag(option)
                        }
                    }
                } label: {
                    Label("Sort", systemImage: "arrow.up.arrow.down")
                        .symbolRenderingMode(.hierarchical)
                }
            }
            
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 16) {
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            isShowingEditor = true
                        }
                    } label: {
                        Image(systemName: "square.and.pencil")
                            .symbolRenderingMode(.hierarchical)
                            .imageScale(.large)
                    }
                    .accessibilityLabel("Create Note")
                    
                    
                    switch syncMonitor.state {
                    case .idle:
                        Image(systemName: "cloud")
                    case .syncing:
                        ProgressView()
                    case .succeeded(let date):
                        Image(systemName: "cloud.fill")  // or show date
                    case .failed(let error):
                        Image(systemName: "exclamationmark.icloud")
                    }
                }
            }
        }
        .sheet(isPresented: $isShowingEditor) {
            NoteEditorView(
                availableTags: viewModel.availableTags,
                onSave: { title, body, tags in
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        return viewModel.createNote(title: title, body: body, tags: tags)
                    }
                }
            )
        }
        .alert("Error", isPresented: Binding(
            get: {viewModel.showError},
            set: {if !$0 {viewModel.dismissError()}}
        )) {
            Button("OK") { viewModel.dismissError() }
        } message: {
            if let error = viewModel.error {
                Text(error.localizedDescription)
            }
        }
    }
    
    private var notesList: some View {
        List {
            ForEach(viewModel.displayNotes, id: \.id) { note in
                NavigationLink(value: note) {
                    NoteRowView(note: note, searchQuery: viewModel.searchQuery)
                }
                .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
                .listRowSeparator(.hidden)
                .listRowBackground(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(.secondarySystemGroupedBackground))
                        .padding(.vertical, 4)
                )
                .matchedTransitionSource(id: note.id, in: heroAnimation)
                .onAppear {
                    if viewModel.isLastNote(note) {
                        viewModel.loadMore()
                    }
                }
            }
            .onDelete {indexSet in
                for index in indexSet {
                    withAnimation {
                        viewModel.delete(viewModel.displayNotes[index])
                    }
                }
            }
            
            if viewModel.isLoadingMore {
                HStack {
                    Spacer()
                    ProgressView()
                        .padding(.vertical, 16)
                    Spacer()
                }
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            }
            
            if !viewModel.hasMoreContent && !viewModel.displayNotes.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.tertiary)
                        
                        Text("All Caught up")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 20)
                    Spacer()
                }
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .navigationDestination(for: NoteRecord.self) { note in
            NoteDetailView(
                note: note,
                availableTags: viewModel.availableTags,
                onUpdate: { title, body, tags in
                    return viewModel.updateNote(note, title: title, body: body, tags: tags)
                },
                onDelete: {
                    viewModel.delete(note)
                }
            )
            .navigationTransition(.zoom(sourceID: note.id, in: heroAnimation))
        }
        .padding(.horizontal, 16)
        .refreshable {
            viewModel.load()
        }
    }
    
    private var emptyStateView: some View {
        ContentUnavailableView {
            Label(emptyStateTitle, systemImage: emptyStateIcon)
        } description: {
            Text(emptyStateDescription)
        }
    }
    
    private var emptyStateTitle: String {
        if !viewModel.searchQuery.isEmpty {
            return "No Results"
        }
        
        return "No Notes Yet"
    }
    
    private var emptyStateIcon: String {
        if !viewModel.searchQuery.isEmpty {
            return "magnifyingglass"
        }
        
        return "note.text"
    }
    
    private var emptyStateDescription: String {
        if !viewModel.searchQuery.isEmpty {
            return "Try different search term"
        }
        
        return "Tap the button to create your first note"
    }
    
    struct NoteRowView: View {
        let note: NoteRecord
        let searchQuery: String
        
        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    Text(note.title)
                        .highlightSearchText(searchQuery)
                        .font(.system(size: 18, weight: .semibold, design: .rounded))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        
                    
                    Spacer()
                    
                    if note.createdAt.timeIntervalSinceNow > -86400 {
                        Circle()
                            .fill(Color.accentColor)
                            .frame(width: 8, height: 8)
                            .overlay(
                                Circle()
                                    .stroke(Color.accentColor.opacity(0.3), lineWidth: 4)
                            )
                    }
                }
                
                if !note.body.isEmpty {
                    Text(note.body)
                        .highlightSearchText(searchQuery)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                        .lineSpacing(4)
                        
                }
                
                HStack(spacing: 12) {
                    Text(note.updatedAt, style: .relative)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                    
                    Text("•")
                        .foregroundStyle(.quaternary)
                    
                    Text("\(note.body.split(separator: " ").count) words")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .padding(.top, 4)
            }
            .padding(.vertical, 8)
        }
    }
}

extension Text {
    func highlightSearchText(_ query: String) -> Text {
        return self
    }
}

//#Preview {
//    NavigationStack {
//        NotesListView(
//            viewModel: NotesListViewModel(
//                repository: InMemoryNoteRepository(),
//                mediaRepository: SwiftDataMediaRepository(context: <#T##ModelContext#>)
//            )
//        )
//    }
//}
