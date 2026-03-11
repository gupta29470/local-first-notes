//
//  File.swift
//  SharedModels
//
//  Created by Aakash Madhavlal Gupta on 07/03/26.
//

//
//  NoteRecord.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 20/02/26.
//

import Foundation
import SwiftData

// class is final to stop inheritance
@available(macOS 14, *)
@Model
public class NoteRecord: Hashable {
    public var id: UUID = UUID()
    public var title: String = ""
    public var body: String = ""
    public var createdAt: Date = Date.now
    public var updatedAt: Date = Date.now
    public var tags: [String] = []
    public var mediaIds: [UUID] = []
    
    public init(
        id: UUID = UUID(),
        title: String,
        body: String,
        createdAt: Date = .now,
        updatedAt: Date = .now,
        tags: [String] = [],
        mediaIds: [UUID] = []
    ) {
        self.id = id
        self.title = title
        self.body = body
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.tags = tags
        self.mediaIds = mediaIds
    }
    
    public static func == (lhs: NoteRecord, rhs: NoteRecord) -> Bool {
        lhs.id == rhs.id
    }
    
    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

