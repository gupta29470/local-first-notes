//
//  MediaAttachment.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 27/02/26.
//

import Foundation
import SwiftData

@available(macOS 14, *)
@Model
public class MediaAttachment: Hashable {
    public var id: UUID = UUID()
    public var noteId: UUID = UUID()
    public var fileName: String = ""
    public var mimeType: String = ""
    public var fileSize: Int64 = 0
    public var createdAt: Date = Date.now
    
    public init(
        id: UUID = UUID(),
        noteId: UUID,
        fileName: String,
        mimeType: String,
        fileSize: Int64 = 0,
        createdAt: Date = .now
    ) {
        self.id = id
        self.noteId = noteId
        self.fileName = fileName
        self.mimeType = mimeType
        self.fileSize = fileSize
        self.createdAt = createdAt
    }
    
    public var isImage: Bool {
        mimeType.hasPrefix("image/")
    }
    
    public var isVideo: Bool {
        mimeType.hasPrefix("video/")
    }
    
    public static func == (lhs: MediaAttachment, rhs: MediaAttachment) -> Bool {
        lhs.id == rhs.id
    }
    
    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
