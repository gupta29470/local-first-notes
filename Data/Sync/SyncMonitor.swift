//
//  SyncMonitor.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 09/03/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   Observable service that monitors CloudKit sync activity and exposes
//   a `SyncState` enum to the UI. Views bind to `state` to show a
//   spinner while syncing, a checkmark on success, or a warning on failure.
//
// Architecture Layer: Data → Sync
//   Injected into the SwiftUI environment so any view can read sync status.
//
// How It Works:
//   • Listens to `NSPersistentCloudKitContainer.eventChangedNotification`
//     via NotificationCenter.
//   • Extracts `NSPersistentCloudKitContainer.Event` from the notification's
//     userInfo.
//   • If the event has no `endDate` → sync is in-progress (→ `.syncing`).
//   • If it has an `endDate` and no error → `.succeeded(Date)`.
//   • If it has an error → `.failed(String)`.
//
// State Enum:
//   • `.idle`           → Initial state, no sync activity observed yet.
//   • `.syncing`        → CloudKit push/pull in progress.
//   • `.succeeded(Date)` → Last sync completed successfully at this time.
//   • `.failed(String)` → Last sync failed with this error message.
//
// UI Integration:
//   - `NotesListView` toolbar shows a cloud icon / spinner based on `state`.
//   - Injected as `@Environment(SyncMonitor.self)` throughout the app.
//
// Dependencies:
//   - CoreData (NSPersistentCloudKitContainer notification)
//   - Observation (`@Observable` macro)
//

import Foundation
import SwiftData
import CoreData
import Combine

// cloudkit syncing
@Observable
final class SyncMonitor {
    
    enum SyncState: Equatable {
        case idle
        case syncing
        case succeeded(Date)
        case failed(String)
    }
    
    var state: SyncState = .idle
    
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        listenForSyncEvents()
    }
    
    private func listenForSyncEvents() {
        NotificationCenter.default.publisher(
            for: NSPersistentCloudKitContainer.eventChangedNotification
        ).compactMap { notification -> NSPersistentCloudKitContainer.Event? in
            notification.userInfo?[NSPersistentCloudKitContainer.eventNotificationUserInfoKey] as? NSPersistentCloudKitContainer.Event
        }
        .receive(on: DispatchQueue.main)
        .sink { [weak self] event in
            self?.handleEvent(event)
        }
        .store(in: &cancellables)
    }
    
    private func handleEvent(_ event: NSPersistentCloudKitContainer.Event) {
        if event.endDate == nil {
            state = .syncing
        } else if let error = event.error {
            state = .failed(error.localizedDescription)
        } else {
            state = .succeeded(Date.now)
        }
    }
}
