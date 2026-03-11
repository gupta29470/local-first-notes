//
//  DeeplinkManager.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 07/03/26.
//
// MARK: - Code Documentation
//
// Purpose:
//   Observable state holder for deep-link navigation. When a note is opened
//   from Spotlight or a Universal Link, this manager stores the target
//   `noteId` so the UI can react and present the correct note.
//
// Architecture Layer: App → Application
//   Injected into the SwiftUI environment. `RootView` observes
//   `selectedNoteId` to trigger a detail sheet.
//
// Deep Link Sources:
//   1. Core Spotlight → `onContinueUserActivity` extracts the note UUID
//      from `CSSearchableItemActivityIdentifier` and calls `handleDeepLink`.
//   2. Universal Links → `onOpenURL` passes a URL like
//      `https://localfirstnotes.app/note/{uuid}` to `handleUniversalLink`
//      which parses the path and calls `handleDeepLink`.
//
// Key Methods:
//   • `handleDeepLink(to:)` → Sets `selectedNoteId`, triggering the UI.
//   • `handleUniversalLink(_:)` → Parses a URL path for `/note/{uuid}`,
//     extracts the UUID, and delegates to `handleDeepLink`.
//   • `clearDeeplink()` → Resets `selectedNoteId` to nil after the UI
//     has finished presenting the note.
//   • `shareURL(for:)` → Static helper that builds a Universal Link URL
//     for a given note UUID.
//
// Dependencies:
//   - Foundation (URL, UUID)
//   - Observation (`@Observable` macro)
//
import Foundation

/*
 Add Associated Domains Capability
 In Xcode:

 Select LocalFirstNotes target → Signing & Capabilities
 Click + Capability → Associated Domains
 Add: applinks:localfirstnotes.github.io?mode=developer
 The ?mode=developer flag tells iOS to skip verifying the AASA file — useful for development. In production, you'd remove it and use your real domain.
 
 
 Server-Side AASA File
 When you have a real domain, you'll host this JSON at https://yourdomain.com/.well-known/apple-app-site-association:


 
 */
@Observable
final class DeeplinkManager {
    var selectedNoteId: UUID?
    
    func handleDeepLink(to noteId: UUID) {
        selectedNoteId = noteId
    }
    
    func handleUniversalLink(_ url: URL) -> Bool {
        let pathComponents = url.pathComponents
        
        guard pathComponents.count >= 3,
              pathComponents[1] == "note",
                let noteId = UUID(uuidString: pathComponents[2]) else {
            return false
        }
        
        handleDeepLink(to: noteId)
        return true
    }
    
    func clearDeeplink() {
        selectedNoteId = nil
    }
}


extension DeeplinkManager {
    /// Create a shareable Universal Link for a note
    static func shareURL(for noteId: UUID) -> URL {
        URL(string: "https://localfirstnotes.github.io/note/\(noteId.uuidString)")!
    }
}
