//
//  NoteDetailView.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 24/02/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   Read-only detail screen for a single note. Shows the full title, body,
//   tags, metadata (relative date, word count), and a media gallery.
//   Provides an overflow menu with Edit and Delete actions.
//
// Architecture Layer: Features → NotesList → Presentation (View)
//   Receives data and callbacks from the parent (NotesListView via
//   navigationDestination, or RootView via deep-link sheet).
//
// Layout:
//   • ScrollView with title, horizontal tag chips, metadata bar (clock icon
//     + relative time, word count), divider, media gallery, and body text.
//   • Body text has `.textSelection(.enabled)` for copy support.
//
// Media Gallery:
//   • `MediaGalleryView` is embedded with `isEditing: false` (no delete buttons).
//   • `loadMedia()` fetches attachments from `container.mediaRepository`
//     on appear and after the editor sheet dismisses.
//
// Edit Flow:
//   • Toolbar overflow menu → "Edit" button → presents `NoteEditorView`
//     in EDIT mode as a sheet.
//   • `onSave` closure propagates back to the ViewModel's `updateNote(...)`.
//   • On sheet dismiss, `loadMedia()` re-fetches to pick up new attachments.
//
// Delete Flow:
//   • Toolbar overflow menu → "Delete" button → confirmation alert.
//   • On confirm, calls `onDelete()` closure and dismisses the detail view.
//
// Dependencies:
//   - SwiftUI, SharedModels
//   - `AppContainer` (environment, for mediaRepository)
//   - `NoteEditorView`, `MediaGalleryView`
//

import SwiftUI
import SharedModels

struct NoteDetailView: View {
    let note: NoteRecord
    let availableTags: [String]
    let onUpdate: (String, String, [String]) -> UUID?
    let onDelete: () -> Void
    
    @State private var isShowingEditor = false
    @State private var isShowingDeleteAlert = false
    @State private var mediaAttachments: [MediaAttachment] = []
    
    @Environment(\.dismiss) private var dismiss
    @Environment(AppContainer.self) private var container
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Title
                Text(note.title)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                
                if !note.tags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(note.tags, id: \.self) { tag in
                                Text("#\(tag)")
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule()
                                            .fill(Color.accentColor.opacity(0.2))
                                    )
                                    .foregroundStyle(Color.accentColor)
                            }
                        }
                    }
                }
                
                // Metadata bar
                HStack(spacing: 16) {
                    Label {
                        Text(note.updatedAt, style: .relative)
                    } icon: {
                        Image(systemName: "clock")
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    
                    Spacer()
                    
                    // Word
                    Text("\(note.body.split(separator: " ").count) words")
                        .font(.subheadline)
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 4)
                
                Divider()
                    .padding(.vertical, 8)
                
                MediaGalleryView(
                    mediaAttachments: mediaAttachments,
                    onDelete: {_ in},
                    isEditing: false
                )
                
                // Body content with reading-optimized typography
                Text(note.body)
                    .font(.system(size: 17, weight: .regular, design: .default))
                    .foregroundStyle(.primary)
                    .lineSpacing(8)
                    .multilineTextAlignment(.leading)
                    .textSelection(.enabled)
                
                Spacer(minLength: 40)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 32)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Note")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            isShowingEditor = true
                        }
                    } label: {
                        Label("Edit", systemImage: "pencil")
                            .symbolRenderingMode(.hierarchical)
                    }
                    
                    Divider()
                    
                    Button(role: .destructive) {
                        isShowingDeleteAlert = true
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .symbolRenderingMode(.hierarchical)
                }
                .tint(.accentColor)
                .disabled(isShowingEditor)
            }
        }
        .sheet(isPresented: $isShowingEditor) {
            loadMedia()
        } content: {
            NoteEditorView(
                noteRecord: note,
                availableTags: availableTags,
                onSave: {title, body, tags in
                    return onUpdate(title, body, tags)
                }
            )
        }
        .alert("Delete Note?", isPresented: $isShowingDeleteAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Delete", role: .destructive) {
                withAnimation {
                    onDelete()
                }
                dismiss()
            }
        } message: {
            Text("This action cannot be undone.")
        }
        .onAppear {
            loadMedia()
        }
    }
    
    private func loadMedia() {
        mediaAttachments = container.mediaRepository.fetchMediaForNote(note.id)
        print("Media Saved Attachments: \(mediaAttachments.count) \(mediaAttachments)")
    }
}

#Preview("Light Mode") {
    NavigationStack {
        NoteDetailView(
            note: NoteRecord(
                title: "The Art of iOS Development",
                body: """
                Creating beautiful, functional applications requires attention to both design and engineering. \
                Typography establishes visual hierarchy, while color creates mood and emphasis. \
                
                Animation breathes life into static interfaces, guiding users through interactions with subtle motion. \
                Each element should serve a purpose, contributing to an intuitive user experience.
                
                Remember: Great design is invisible. Users shouldn't notice the interface—they should simply enjoy using it.
                """,
                tags: ["swift", "ios", "programming", "design"]
            ),
            availableTags: ["swift", "ios", "programming", "design"],
            onUpdate: {_, _, _ in  return UUID()},
            onDelete: {}
        )
    }
    .preferredColorScheme(.light)
}

#Preview("Dark Mode") {
    NavigationStack {
        NoteDetailView(
            note: NoteRecord(
                title: "The Art of iOS Development",
                body: """
                Creating beautiful, functional applications requires attention to both design and engineering. \
                Typography establishes visual hierarchy, while color creates mood and emphasis.
                """,
                tags: ["swift", "ios", "programming", "design", "dd"]
            ),
            availableTags: ["swift", "ios", "programming", "design"],
            onUpdate: {_, _, _ in  return UUID()},
            onDelete: {}
        )
    }
    .preferredColorScheme(.dark)
}
