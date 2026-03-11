//
//  LocalFirstNotesApp.swift
//  LocalFirstNotes
//
//  Created by Aakash Madhavlal Gupta on 20/02/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   The `@main` entry point of the app. Responsible for:
//     1. Registering background tasks (BEFORE creating the ModelContainer).
//     2. Building the `ModelContainer` with App Group + CloudKit config.
//     3. Creating and injecting the DI container, DeeplinkManager, and
//        SyncMonitor into the SwiftUI environment.
//     4. Handling deep links from Core Spotlight and Universal Links.
//     5. Scheduling background tasks when the app enters the background.
//
// Architecture Layer: App → Application
//   Top of the dependency graph. Everything flows downward from here.
//
// Container Setup:
//   • Models: `NoteRecord`, `MediaAttachment`, `SyncMetadata` (from SharedModels).
//   • `ModelConfiguration` uses:
//     - `groupContainer: .identifier("group.com.gupta.LocalFirstNotes.dev")`
//       so the widget can read the same database.
//     - `cloudKitDatabase: .private("iCloud.com.gupta.LocalFirstNotes.dev")`
//       for automatic CloudKit sync.
//
// Deep Link Flow:
//   • `onContinueUserActivity` → Spotlight result tapped → extracts UUID from
//     `CSSearchableItemActivityIdentifier` → `deeplinkManager.handleDeepLink`.
//   • `onOpenURL` → Universal Link opened → `deeplinkManager.handleUniversalLink`.
//
// Background Tasks:
//   • `BackgroundTaskManager.shared.registerTasks(modelContainer:)` is called
//     in the initializer.
//   • `scheduleAppRefresh()` + `scheduleDatabaseCleanup()` are triggered by
//     `UIApplication.didEnterBackgroundNotification`.
//
// Dependencies:
//   - SwiftUI, SwiftData, CoreSpotlight, WidgetKit
//   - `AppContainer`, `DeeplinkManager`, `SyncMonitor`,
//     `BackgroundTaskManager`
//   - `SharedModels` (NoteRecord, MediaAttachment, SyncMetadata)
//

import SwiftUI
import SwiftData
import CoreSpotlight
import SharedModels

@main
struct LocalFirstNotesApp: App {
    let modelContainer: ModelContainer
    @State private var deeplinkManager = DeeplinkManager()
    @State private var syncMonitor = SyncMonitor()
    
    init() {
        // Registering tasks for app refresh and db cleanup
        // Like spotlight indexes, clear orphaned media and notes
        BackgroundTaskManager.shared.registerTasks()
        
        do {
            let config = ModelConfiguration(
                "LocalFirstNotes",
                groupContainer: .identifier("group.com.gupta.LocalFirstNotes.dev"),
                cloudKitDatabase: .private("iCloud.com.gupta.LocalFirstNotes.dev")
            )
            
            modelContainer = try ModelContainer(
                for: NoteRecord.self, MediaAttachment.self, SyncMetadata.self,
                configurations: config
            )
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }
    
    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(AppContainer(modelContext: modelContainer.mainContext))
                .environment(deeplinkManager)
                .environment(syncMonitor)
                .onContinueUserActivity(CSSearchableItemActionType) { userActivity in
                    handleSpotlightDeeplink(userActivity)
                }
                .onOpenURL {url in
                    deeplinkManager.handleUniversalLink(url)
                }
                .onReceive(NotificationCenter.default.publisher(
                    for: UIApplication.didEnterBackgroundNotification
                )) { _ in
                    BackgroundTaskManager.shared.scheduleAppRefresh()
                    BackgroundTaskManager.shared.scheduleDatabaseCleanup()
                }
                
        }
        .modelContainer(modelContainer)
    }
    
    private func handleSpotlightDeeplink(_ userActivity: NSUserActivity) {
        guard let identifier = userActivity.userInfo?[CSSearchableItemActivityIdentifier] as? String,
              let noteId = UUID(uuidString: identifier) else {
            return
        }
        
        deeplinkManager.handleDeepLink(to: noteId)
    }
}
