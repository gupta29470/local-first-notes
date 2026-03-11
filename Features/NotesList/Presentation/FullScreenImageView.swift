//
//  FullScreenImageView.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 02/03/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   Full-screen image viewer presented as a `.fullScreenCover` when the
//   user taps a thumbnail in view mode. Black background with the image
//   scaled to fit, and an “X” dismiss button at the top-right.
//
// Architecture Layer: Features → NotesList → Presentation (View)
//   Presented by `MediaThumbnailView` via `fullScreenCover`.
//
// Layout:
//   • Full black background (`Color.black.ignoresSafeArea()`).
//   • Image centered with `.aspectRatio(contentMode: .fit)`.
//   • Dismiss button: white "xmark" icon on a semi-transparent black circle,
//     positioned top-right.
//
// Props:
//   • `image: UIImage` — the image to display full-screen.
//
// Dependencies:
//   - SwiftUI
//

import SwiftUI

struct FullScreenImageView: View {
    let image: UIImage
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .ignoresSafeArea()
            
            VStack {
                HStack {
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(12)
                            .background(
                                Circle()
                                    .fill(Color.black.opacity(0.6))
                            )
                    }
                    .padding()
                }
                
                Spacer()
            }
        }
    }
}

#Preview {
    FullScreenImageView(
        image: UIImage(systemName: "photo.fill")!.withTintColor(.blue, renderingMode: .alwaysOriginal),
    )
}
