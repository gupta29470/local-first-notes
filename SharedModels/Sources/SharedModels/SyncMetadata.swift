//
//  SyncMetadata.swift
//  SharedModels
//
//  Created by Aakash Madhavlal Gupta on 09/03/26.
//

import Foundation
import SwiftData

@available(macOS 14, *)
@Model
public class SyncMetadata {
    public var noteId: UUID = UUID()
    public var titleModifiedAt: Date = Date.now
    public var bodyModifiedAt: Date = Date.now
    public var tagsModifiedAt: Date = Date.now
    public var deviceId: String = ""
    
    public init(
        noteId: UUID,
        titleModifiedAt: Date = .now,
        bodyModifiedAt: Date = .now,
        tagsModifiedAt: Date = .now,
        deviceId: String = ""
    ) {
        self.noteId = noteId
        self.titleModifiedAt = titleModifiedAt
        self.bodyModifiedAt = bodyModifiedAt
        self.tagsModifiedAt = tagsModifiedAt
        self.deviceId = deviceId
    }
}
