//
//  TagSelectionView.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 26/02/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   Tag management component used inside `NoteEditorView`. Lets the user:
//   1. See and remove currently selected tags (horizontal scroll of chips).
//   2. Pick from suggested (unselected) tags.
//   3. Create brand-new tags via a text field.
//
// Architecture Layer: Features → NotesList → Presentation (View)
//   Pure UI component. All tag state is managed via `@Binding`.
//
// Layout:
//   • Header row: "TAGS" label + selected count badge.
//   • Selected tags: horizontal `TagChip` list, tap to remove.
//   • Suggestions: unselected tags from `availableTags`, tap to add.
//   • Add tag: text field with "#" icon, submit to create custom tag.
//     Trims whitespace, lowercases, prevents duplicates.
//
// Sub-View: `TagChip`
//   • A reusable capsule button showing "#tagName" text.
//   • `isSelected = true` shows accent fill + white text + xmark icon.
//   • `isSelected = false` shows tertiary fill + primary text.
//
// Props:
//   • `selectedTags: Binding<[String]>` — currently chosen tags.
//   • `availableTags: [String]` — all tags that exist across notes
//     (from `viewModel.availableTags`).
//
// Dependencies:
//   - SwiftUI
//

import SwiftUI

struct TagSelectionView: View {
    @Binding var selectedTags: [String]
    let availableTags: [String]
    @State private var newTagText = ""
    @FocusState private var isTextFieldFocused: Bool
    
    let columns = [
        GridItem(.adaptive(minimum: 60))
    ]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Tags")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                
                Spacer()
                
                if !selectedTags.isEmpty {
                    Text("\(selectedTags.count)")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(Color(.tertiarySystemFill)))
                }
            }
            
            if !selectedTags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(selectedTags, id: \.self) { tag in
                            TagChip(
                                text: tag, isSelected: true, onTap: {
                                    withAnimation(.spring(response: 0.3)) {
                                        selectedTags.removeAll {$0 == tag}
                                    }
                                }
                            )
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
            
            let unselectedTags = availableTags.filter {!selectedTags.contains($0)}
            if !unselectedTags.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Suggestions")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(unselectedTags, id: \.self) { tag in
                                TagChip(
                                    text: tag, isSelected: true, onTap: {
                                        withAnimation(.spring(response: 0.3)) {
                                            selectedTags.append(tag)
                                        }
                                    }
                                )
                            }
                        }
                    }
                }
            }
            
            // Add new tag
            HStack(spacing: 8) {
                Image(systemName: "number")
                    .font(.system(size: 14))
                    .foregroundStyle(.tertiary)
                
                TextField("Add tag", text: $newTagText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 15))
                    .focused($isTextFieldFocused)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .onSubmit {
                        addNewTag()
                    }
                
                if !newTagText.isEmpty {
                    Button {
                        addNewTag()
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 20))
                            .symbolRenderingMode(.hierarchical)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
    
    private func addNewTag() {
            let trimmed = newTagText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !trimmed.isEmpty, !selectedTags.contains(trimmed) else { return }
            
            withAnimation(.spring(response: 0.3)) {
                selectedTags.append(trimmed)
            }
            newTagText = ""
        }
}

struct TagChip: View {
    let text: String
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 6) {
                Text("#\(text)")
                    .font(.system(size: 14, weight: .medium))
                    .lineLimit(1)
                    .fixedSize()  // Prevents text wrapping!
                
                if isSelected {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 13))
                        .imageScale(.small)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(
                Capsule()
                    .fill(isSelected ? Color.accentColor : Color(.tertiarySystemGroupedBackground))
            )
            .foregroundStyle(isSelected ? .white : .primary)
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    VStack(spacing: 40) {
        // With selected tags
        TagSelectionView(
            selectedTags: .constant(["swift", "ios", "development", "swift2", "ios2", "development2"]),
            availableTags: ["programming", "design", "tutorial", "architecture", "beginner", "advanced"]
        )
        
        // Empty state
        TagSelectionView(
            selectedTags: .constant([]),
            availableTags: ["swift", "ios", "programming", "design"]
        )
    }
    .padding()
    .background(Color(.systemGroupedBackground))
}
