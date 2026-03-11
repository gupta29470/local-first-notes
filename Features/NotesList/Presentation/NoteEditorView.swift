//
//  NoteEditorView.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 20/02/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   Dual-mode editor view for creating new notes and editing existing ones.
//   Manages text input, photo picking, media attachment lifecycle, and
//   tag selection. Presented as a sheet from NotesListView (create) or
//   NoteDetailView (edit).
//
// Architecture Layer: Features → NotesList → Presentation (View)
//   Receives an `onSave` closure that returns the note’s UUID. All
//   persistence is delegated to the ViewModel / AppContainer.
//
// Dual-Mode Initializers:
//   • `init(availableTags:onSave:)` → CREATE mode. `note` is nil, fields
//     start empty, focus auto-moves to title after 0.6s.
//   • `init(noteRecord:availableTags:onSave:)` → EDIT mode. `note` is set,
//     fields pre-populate from the existing record.
//
// Photo Handling:
//   • Uses `PhotosPicker` (via `MediaPickerView`) with max 10 selections.
//   • `processSelectedPhotos()` iterates picked items asynchronously:
//     - Skips duplicates by checking `itemIdentifier` against existing
//       `mediaAttachments`.
//     - Loads `Data`, converts to `UIImage`, saves via
//       `MediaStorageService.shared.saveImage(...)`, then creates a
//       `MediaAttachment` record.
//   • `deleteMedia(_:)` removes from the local array and either deletes
//     from the repository (edit mode) or just the file (create mode).
//
// Save Flow:
//   • CREATE: Calls `onSave(...)` to get the new UUID, then saves all
//     `mediaAttachments` via `container.mediaRepository.saveMedia(...)`,
//     and links them with `updateMediaIds(...)`.
//   • EDIT: Saves only NEW attachments (not already in the repository),
//     then calls `onSave(...)` to update the note fields.
//
// Sub-Views:
//   • `MediaGalleryView` (isEditing: true → shows delete buttons)
//   • `MediaPickerView` (PhotosPicker wrapper)
//   • `TagSelectionView` (tag chips + add-new-tag input)
//
// Dependencies:
//   - SwiftUI, PhotosUI, SharedModels
//   - `AppContainer` (environment, for mediaRepository + noteRepository)
//   - `MediaStorageService` (singleton, for image saving)
//

import SwiftUI
import PhotosUI
import SharedModels

struct NoteEditorView: View {
    let note: NoteRecord?
    let onSave: (_ title: String, _ body: String, _ tags: [String]) -> UUID?
    
    @Environment(\.dismiss) private var dismiss
    @Environment(AppContainer.self) private var container
    
    @State private var title: String = ""
    @State private var bodyContent: String = ""
    @State private var selectedTags: [String]
    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var mediaAttachments: [MediaAttachment] = []
    @State private var isProcessingPhotos = false
    
    @FocusState private var focusField: Field?
    
    let availableTags: [String]
    
    enum Field {
        case title, body
    }
    
    // Initializer for CREATE mode
    init(
        availableTags: [String],
        onSave: @escaping (
            _ title: String,
            _ body: String,
            _ tags: [String]) -> UUID?) {
        self.note = nil
        self.availableTags = availableTags
        self.onSave = onSave
        self._title = State(initialValue: "")
        self._bodyContent = State(initialValue: "")
        self._selectedTags = State(initialValue: [])
    }
    
    // Initializer for EDIT mode
    init(
        noteRecord: NoteRecord,
        availableTags: [String],
        onSave: @escaping(
            _ title: String,
            _ body: String,
            _ tags: [String]) -> UUID?) {
        self.note = noteRecord
        self.availableTags = availableTags
        self.onSave = onSave
        self._title = State(initialValue: noteRecord.title)
        self._bodyContent = State(initialValue: noteRecord.body)
        self._selectedTags = State(initialValue: noteRecord.tags)
    }
    
    var body: some View {
        NavigationStack {
            ScrollView(.vertical, showsIndicators: false) {
                ZStack(alignment: .top) {
                    Color(.systemGroupedBackground)
                        .ignoresSafeArea()
                    
                    VStack(spacing: 0) {
                        TextField("Title", text: $title, axis: .vertical)
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundStyle(.primary)
                            .textFieldStyle(.plain)
                            .focused($focusField, equals: .title)
                            .padding(.horizontal, 20)
                            .padding(.top, 20)
                            .padding(.bottom, 16)
                            .submitLabel(.next)
                            .onSubmit {
                                focusField = .body
                            }
                        
                        Divider()
                            .padding(.horizontal, 20)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("BODY")
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)
                            
                            TextEditor(text: $bodyContent)
                                .font(.system(size: 17, weight: .regular))
                                .foregroundStyle(.primary)
                                .scrollContentBackground(.hidden)
                                .focused($focusField, equals: .body)
                                .frame(minHeight: 200, maxHeight: 200)
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(Color(.secondarySystemGroupedBackground))
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .stroke(focusField == .body ? Color.accentColor : Color.clear, lineWidth: 2)
                                )
                            
                            MediaGalleryView(
                                mediaAttachments: mediaAttachments,
                                onDelete: { attachment in
                                    deleteMedia(attachment)
                                },
                                isEditing: true
                            )
                            
                            MediaPickerView(
                                selectedItems: $selectedPhotos,
                                maxSelectionCount: 10
                            ).padding(.top, 8)
                            
                            if isProcessingPhotos {
                                HStack {
                                    ProgressView()
                                        .scaleEffect(0.8)
                                    
                                    Text("Procesing photos...")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.top, 8)
                            }
                            
                            TagSelectionView(
                                selectedTags: $selectedTags, availableTags: availableTags
                            )
                            .padding(.top, 16)
                            .padding(.bottom, 32)
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 16)
                    }
                }
                .navigationTitle(note == nil ? "New Note" : "Edit Note")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") {
                            dismiss()
                        }
                        .tint(.secondary)
                    }
                    
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            saveNote()
                        }
                        .fontWeight(.semibold)
                        .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isProcessingPhotos)
                    }
                }
                .onAppear {
                    if note == nil {
                        DispatchQueue.main.asyncAfter(deadline:.now() + 0.6) {
                            focusField = .title
                        }
                    }
                    
                    loadExistingMedia()
                }
                .onChange(of: selectedPhotos) { oldValue, newValue in
                    Task {
                        await processSelectedPhotos()
                    }
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }
    
    private func loadExistingMedia() {
        guard let note = note else {return}
        
        mediaAttachments = container.mediaRepository.fetchMediaForNote(note.id)
    }
    
    private func processSelectedPhotos() async {
        isProcessingPhotos = true
        
        for item in selectedPhotos {
            if let itemId = item.itemIdentifier {
                let isDuplicate = mediaAttachments.contains { attachment in
                    attachment.fileName.contains(itemId)
                }
                
                if isDuplicate {continue}
            }
            
            do {
                if let data = try await item.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    let fileName = MediaStorageService.shared.generateFileName(for: "image/jpeg")
                    
                    let fileSize = try MediaStorageService.shared.saveImage(image, fileName: fileName)
                    
                    let attachment = MediaAttachment(
                        noteId: note?.id ?? UUID(),
                        fileName: fileName,
                        mimeType: "image/jpeg",
                        fileSize: fileSize
                    )
                    
                    mediaAttachments.append(attachment)
                }
            } catch {
                print("❌ Failed to process photo: \(error.localizedDescription)")
            }
        }
        
        isProcessingPhotos = false
    }
    
    private func deleteMedia(_ attachment: MediaAttachment) {
        withAnimation {
            mediaAttachments.removeAll {$0.id == attachment.id}
            
            if note != nil {
                container.mediaRepository.deleteMedia(attachment)
            } else {
                try? MediaStorageService.shared.deleteMedia(fileName: attachment.fileName)
            }
        }
    }
    
    private func saveNote() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            if note == nil {
                let newNoteId = onSave(
                    title.trimmingCharacters(in: .whitespacesAndNewlines),
                    bodyContent.trimmingCharacters(in: .whitespacesAndNewlines),
                    selectedTags
                )
                
                guard let noteId = newNoteId else {return}
                
                for attachment in mediaAttachments {
                    attachment.noteId = noteId
                    container.mediaRepository.saveMedia(attachment)
                }
                
                if !mediaAttachments.isEmpty {
                    let mediaIds = mediaAttachments.map {$0.id}
                    container.noteRepository.updateMediaIds(for: noteId, mediaIds: mediaIds)
                }
            } else {
                let existingMedia = container.mediaRepository.fetchMediaForNote(note!.id)
                let existingIds = Set(existingMedia.map {$0.id})
                
                for attachment in mediaAttachments {
                    if !existingIds.contains(attachment.id) {
                        container.mediaRepository.saveMedia(attachment)
                    }
                }
                
                _ = onSave(
                    title.trimmingCharacters(in: .whitespacesAndNewlines),
                    bodyContent.trimmingCharacters(in: .whitespacesAndNewlines),
                    selectedTags
                )
            }
        }
        
        dismiss()
    }
}

#Preview("Create Mode") {
    NoteEditorView(
        availableTags: ["swift", "ios", "programming"],
        onSave: { _, _, _ in  return UUID() }
    )
}

#Preview("Edit Mode") {
    NoteEditorView(
        noteRecord: NoteRecord(title: "Existing Note", body: "Some content here", tags: ["swift", "ios"]),
        availableTags: ["swift", "ios", "programming", "design"],
        onSave: { _, _, _ in  return UUID()}
    )
}
