//
//  MediaGalleryView.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 02/03/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   Displays a grid of image thumbnails for a note’s media attachments.
//   Used in both the detail view (read-only) and the editor view (with
//   delete buttons).
//
// Architecture Layer: Features → NotesList → Presentation (View)
//   A reusable component composed into `NoteDetailView` and `NoteEditorView`.
//
// Layout:
//   • 3-column `LazyVGrid` with 8pt spacing.
//   • Each cell is a `MediaThumbnailView` that loads the image from disk
//     via `MediaStorageService.shared.loadImage(fileName:)`.
//   • Shows an "EmptyView" when `mediaAttachments` is empty.
//   • Section header label: "Photos" with a photo.on.rectangle icon.
//
// Props:
//   • `mediaAttachments: [MediaAttachment]` — the attachments to display.
//   • `onDelete: (MediaAttachment) -> Void` — callback when a delete button
//     is tapped (only active when `isEditing` is true).
//   • `isEditing: Bool` — toggles delete overlay on thumbnails.
//
// Dependencies:
//   - SwiftUI, SharedModels
//   - `MediaStorageService` (image loading)
//   - `MediaThumbnailView`
//

import SwiftUI
import SharedModels

struct MediaGalleryView: View {
    let mediaAttachments: [MediaAttachment]
    let onDelete: (MediaAttachment) -> Void
    let isEditing: Bool
    
    private let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]
    
    var body: some View {
        if mediaAttachments.isEmpty {
            EmptyView()
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Label("Photos", systemImage: "photo.on.rectangle")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                
                LazyVGrid(columns: columns, spacing: 8) {
                    ForEach(mediaAttachments) { media in
                        if let image = MediaStorageService.shared.loadImage(fileName: media.fileName) {
                            MediaThumbnailView(
                                image: image,
                                isEditing: isEditing,
                                onDelete: {
                                    onDelete(media)
                                }
                            )
                        }
                    }
                }
            }
            .padding(.top, 8)
        }
    }
}





#Preview {
    MediaGalleryView(
        mediaAttachments: [],
        onDelete: { media in
            print("Delete: \(media.fileName)")
        },
        isEditing: false
    )
}

#Preview("With Photos") {
    let sampleMedia = [
        MediaAttachment(
            noteId: UUID(),
            fileName: "sample1.jpg",
            mimeType: "image/jpeg"
        ),
        MediaAttachment(
            noteId: UUID(),
            fileName: "sample2.jpg",
            mimeType: "image/jpeg"
        ),
        MediaAttachment(
            noteId: UUID(),
            fileName: "sample3.jpg",
            mimeType: "image/jpeg"
        )
    ]
    
    return MediaGalleryView(
        mediaAttachments: sampleMedia,
        onDelete: { media in
            print("Delete: \(media.fileName)")
        },
        isEditing: true
    )
    .padding()
}
