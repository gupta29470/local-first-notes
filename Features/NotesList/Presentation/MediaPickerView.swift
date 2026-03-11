//
//  MediaPickerView.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 27/02/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   Thin wrapper around SwiftUI’s `PhotosPicker` that provides a styled
//   "Add Photo" button. Binds selected items back to the parent
//   (`NoteEditorView`) for async processing.
//
// Architecture Layer: Features → NotesList → Presentation (View)
//   Embedded inside `NoteEditorView`, below the body TextEditor.
//
// Props:
//   • `selectedItems: Binding<[PhotosPickerItem]>` — two-way binding to the
//     editor’s photo selection array.
//   • `maxSelectionCount: Int` (default 5) — maximum photos the user can pick
//     at once.
//
// Filtering:
//   • `.matching: .images` — only images are shown in the picker (no video).
//
// Dependencies:
//   - SwiftUI, PhotosUI
//

import SwiftUI
import PhotosUI

struct MediaPickerView: View {
    @Binding var selectedItems: [PhotosPickerItem]
    let maxSelectionCount: Int
    
    @State private var isPresented = false
    
    init(
        selectedItems: Binding<[PhotosPickerItem]>,
        maxSelectionCount: Int = 5
    ) {
        self._selectedItems = selectedItems
        self.maxSelectionCount = maxSelectionCount
    }
    
    var body: some View {
        PhotosPicker(
            selection: $selectedItems,
            maxSelectionCount: maxSelectionCount,
            matching: .images
        ) {
            Label("Add Photo", systemImage: "photo.badge.plus")
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(.white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.accentColor)
                )
        }
    }
}

#Preview {
    MediaPickerView(
        selectedItems: .constant([])
    )
}
