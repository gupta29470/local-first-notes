//
//  MediaStorageService.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 27/02/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   Singleton service that handles all physical file I/O for media
//   attachments. Stores images and videos in the app’s Documents/Media/
//   directory using FileManager.
//
// Architecture Layer: Data → MediaStorage
//   Sits below the repository layer. `SwiftDataMediaRepository` calls this
//   service to delete files when a record is removed. `NoteEditorView` calls
//   it directly to save images picked by the user.
//
// Key Methods:
//   • `generateFileName(for:)` → Creates a UUID-based filename with the
//     correct extension derived from the MIME type.
//   • `saveImage(_:fileName:)` → Compresses a UIImage to JPEG (quality 0.8)
//     and writes it to the Media directory. Returns file size in bytes.
//   • `saveVideo(data:fileName:)` → Copies raw video data to the Media dir.
//     Returns file size in bytes.
//   • `fileURL(for:)` → Returns the full URL for a given filename.
//   • `loadImage(fileName:)` → Reads a UIImage from disk by filename.
//   • `deleteMedia(fileName:)` → Removes a single file from disk.
//   • `deleteAllMedia(fileNames:)` → Batch file deletion.
//
// Storage Details:
//   - Base path: Documents/Media/
//   - Image format: JPEG at 0.8 compression quality.
//   - Directory is created automatically on first access if it doesn’t exist.
//
// Dependencies:
//   - Foundation (`FileManager`)
//   - UIKit (`UIImage` for image compression)
//

import Foundation
import UIKit
import SharedModels

final class MediaStorageService {
    static let shared = MediaStorageService()
    
    private let fileManager = FileManager.default
    
    private var mediaDirectory: URL {
        let documentDirectory = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documentDirectory.appendingPathComponent("Media", isDirectory: true)
    }
    
    private init() {
        mediaDirectoryIfNeeded()
    }
    
    private func mediaDirectoryIfNeeded() {
        if !fileManager.fileExists(atPath: mediaDirectory.path) {
            try? fileManager.createDirectory(at: mediaDirectory, withIntermediateDirectories: true)
        }
    }
    
    func saveImage(_ image: UIImage, fileName: String) throws -> Int64 {
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            throw MediaStorageError.compressionFailed
        }
        
        let fileURL = mediaDirectory.appendingPathComponent(fileName)
        
        try imageData.write(to: fileURL, options: .atomic)
        
        return Int64(imageData.count)
    }
    
    func saveVideo(from sourceURL: URL, fileName: String) throws -> Int64 {
        let destinationURL = mediaDirectory.appendingPathComponent(fileName)
        
        if fileManager.fileExists(atPath: destinationURL.path) {
            try fileManager.removeItem(at: destinationURL)
        }
        
        try fileManager.copyItem(at: sourceURL, to: destinationURL)
        
        let attributes = try fileManager.attributesOfItem(atPath: destinationURL.path)
        let fileSize = attributes[.size] as? Int64 ?? 0
        
        return fileSize
    }
    
    func fileURL(for fileName: String) -> URL {
        mediaDirectory.appendingPathComponent(fileName)
    }
    
    func loadImage(fileName: String) -> UIImage? {
        let fileURL = mediaDirectory.appendingPathComponent(fileName)
        guard let data  = try? Data(contentsOf: fileURL) else {return nil}
        return UIImage(data: data)
    }
    
    func deleteMedia(fileName: String) throws {
        let fileURL = mediaDirectory.appendingPathComponent(fileName)
        
        if fileManager.fileExists(atPath: fileURL.path) {
            try fileManager.removeItem(at: fileURL)
        }
    }
    
    func deleteAllMedia(for noteId: UUID, attachments: [MediaAttachment]) {
        for attachment in attachments {
            try? deleteMedia(fileName: attachment.fileName)
        }
    }
    
    func getTotalMediaSize() -> Int64 {
        guard let files = try? fileManager.contentsOfDirectory(at: mediaDirectory, includingPropertiesForKeys: [.fileSizeKey]) else {
            return 0
        }
        
        var totalSize: Int64 = 0
        for fileURL in files {
            if let resourceValues = try? fileURL.resourceValues(forKeys: [.fileSizeKey]),
               let fileSize = resourceValues.fileSize {
                totalSize += Int64(fileSize)
            }
        }
        
        return totalSize
    }
    
    func generateFileName(for mimeType: String) -> String {
        let uuid = UUID().uuidString
        let ext = fileExtension(for: mimeType)
        return "\(uuid).\(ext)"
    }
    
    private func fileExtension(for mimeType: String) -> String {
        switch mimeType {
        case "image/jpeg": return "jpg"
        case "image/png": return "png"
        case "image/heic": return "heic"
        case "video/mp4": return "mp4"
        case "video/quicktime": return "mov"
        default: return "dat"
        }
    }
}

enum MediaStorageError: LocalizedError {
    case compressionFailed
    case fileNotFound
    case saveFailed
    
    var errorDescription: String? {
        switch self {
        case .compressionFailed: return "Failed to compress image"
        case .fileNotFound: return "Media file not found"
        case .saveFailed: return "Failed to save media"
        }
    }
}
