//
//  ConflictResolver.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 09/03/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   Implements field-level conflict resolution for CloudKit sync.
//   Instead of a simple "last-write-wins" on the whole note, each field
//   (title, body, tags) is resolved independently by comparing per-field
//   timestamps stored in `SyncMetadata`.
//
// Architecture Layer: Data → Sync
//   Invoked when the sync layer detects that a remote change conflicts with
//   a local change. Works hand-in-hand with `SyncMetadata` and
//   `SwiftDataNoteRepository.updateFields(...)`.
//
// How It Works:
//   1. Each device has a unique `deviceId` (generated once, persisted in
//      UserDefaults under key "deviceId").
//   2. When a note is created or updated, `SyncMetadata` records the
//      timestamp of each field change (titleLastModified, bodyLastModified,
//      tagsLastModified) along with the deviceId.
//   3. On conflict, `resolveConflict(local:remote:localMeta:remoteMeta:)`
//      compares timestamps per field:
//        - If the remote field timestamp is newer → take the remote value.
//        - Otherwise → keep the local value.
//      This produces a merged note that preserves the latest change for
//      each individual field.
//
// Key Method:
//   • `resolveConflict(local:remote:localMeta:remoteMeta:)` → Returns a
//     tuple of (title, body, tags) representing the merged result.
//
// Dependencies:
//   - Foundation (UserDefaults, UUID)
//   - `SharedModels` (`NoteRecord`, `SyncMetadata`)
//

import Foundation
import SharedModels

// if same note updates from 2 places to resolve the conflict and update the
// content to latest via date-time
final class ConflictResolver {
    static let shared = ConflictResolver()
    
    private init() {}
    
    var deviceId: String {
        let key = "device_unique_id"
        if let existing = UserDefaults.standard.string(forKey: key) {
            return existing
        }
        
        let newId = UUID().uuidString
        UserDefaults.standard.set(newId, forKey: key)
        return newId
    }
    
    func resolveConflict(
        local: NoteRecord,
        remote: NoteRecord,
        localMeta: SyncMetadata,
        remoteMeta: SyncMetadata
    ) -> (NoteRecord, SyncMetadata) {
        let resolvedTitle: String
        let resolvedTitleDate: Date
        if remoteMeta.titleModifiedAt > localMeta.titleModifiedAt {
            resolvedTitle = remote.title
            resolvedTitleDate = remoteMeta.titleModifiedAt
        } else {
            resolvedTitle = local.title
            resolvedTitleDate = localMeta.titleModifiedAt
        }
        
        let resolvedBody: String
        let resolvedBodyDate: Date
        if remoteMeta.bodyModifiedAt > localMeta.bodyModifiedAt {
            resolvedBody = remote.body
            resolvedBodyDate = remoteMeta.bodyModifiedAt
        } else {
            resolvedBody = local.body
            resolvedBodyDate = localMeta.bodyModifiedAt
        }
        
        let resolvedTags: [String]
        let resolvedTagDate: Date
        if remoteMeta.tagsModifiedAt > localMeta.tagsModifiedAt {
            resolvedTags = remote.tags
            resolvedTagDate = remoteMeta.tagsModifiedAt
        } else {
            resolvedTags = local.tags
            resolvedTagDate = localMeta.tagsModifiedAt
        }
        
        local.title = resolvedTitle
        local.body = resolvedBody
        local.tags = resolvedTags
        local.updatedAt = max(local.updatedAt, remote.updatedAt)
        
        localMeta.titleModifiedAt = resolvedTitleDate
        localMeta.bodyModifiedAt = resolvedBodyDate
        localMeta.tagsModifiedAt = resolvedTagDate
        localMeta.deviceId = deviceId
        
        return (local, localMeta)
    }
}
