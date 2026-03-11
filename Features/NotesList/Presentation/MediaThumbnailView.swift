//
//  MediaThumbnailView.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 02/03/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   Displays a single 110×110pt image thumbnail. Supports two modes:
//   • View mode (isEditing = false): tap opens `FullScreenImageView` as
//     a fullScreenCover.
//   • Edit mode (isEditing = true): shows a red "xmark.circle.fill" delete
//     button overlaid at the top-right corner.
//
// Architecture Layer: Features → NotesList → Presentation (View)
//   Child of `MediaGalleryView`. One instance per attachment in the grid.
//
// Props:
//   • `image: UIImage` — the already-loaded image to display.
//   • `isEditing: Bool` — toggles between view/edit behavior.
//   • `onDelete: () -> Void` — triggered when the delete button is tapped.
//
// Dependencies:
//   - SwiftUI
//   - `FullScreenImageView` (presented via fullScreenCover)
//

import SwiftUI

struct MediaThumbnailView: View {
    let image: UIImage
    let isEditing: Bool
    let onDelete: () -> Void
    
    @State private var showFullScreen = false
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 110, height: 110)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .contentShape(Rectangle())
                .onTapGesture {
                    if !isEditing {
                        showFullScreen = true
                    }
                }
            
            if isEditing {
                Button(action: onDelete) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(.white)
                        .background(
                            Circle()
                                .fill(Color.red)
                                .frame(width: 22, height: 22)
                        )
                }
                .offset(x: 8, y: -8)
            }
        }
        .fullScreenCover(isPresented: $showFullScreen) {
            FullScreenImageView(image: image)
        }
    }
}

#Preview {
    MediaThumbnailView(
        image: UIImage(systemName: "photo.fill")!.withTintColor(.blue, renderingMode: .alwaysOriginal),
        isEditing: false,
        onDelete: {}
    )
}
