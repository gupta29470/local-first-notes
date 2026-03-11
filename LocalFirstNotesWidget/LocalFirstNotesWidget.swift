//
//  LocalFirstNotesWidget.swift
//  LocalFirstNotesWidget
//
//  Created by Aakash Madhavlal Gupta on 07/03/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   Home-screen widget that displays the most recently updated note.
//   Supports `.systemSmall` and `.systemMedium` families.
//
// Architecture Layer: Widget Extension
//   Runs in its own process. Reads the shared SwiftData database via the
//   App Group container ("group.com.gupta.LocalFirstNotes.dev").
//
// Timeline Provider (`Provider`):
//   • `placeholder(in:)` → returns a dummy `NoteEntry` for the placeholder.
//   • `getSnapshot(in:completion:)` → fetches the latest note for the
//     widget gallery preview.
//   • `getTimeline(in:completion:)` → fetches the latest note and schedules
//     the next update 30 minutes from now (`.after(nextUpdate)`).
//   • `fetchLatestNoteEntry()` → Creates a one-off `ModelContainer` with
//     the App Group config, fetches the top note sorted by `updatedAt`
//     descending (fetchLimit: 1), and wraps it in a `NoteEntry`.
//
// Entry Model (`NoteEntry`):
//   • `date`, `title`, `body`, `tags`, `isEmpty` — simple struct conforming
//     to `TimelineEntry`.
//
// View (`LocalFirstNotesWidgetEntryView`):
//   • `.systemSmall` → note icon, title (2 lines), relative date.
//   • `.systemMedium` → header row (icon, title, date), body (3 lines),
//     up to 3 tag chips.
//   • Uses `.containerBackground(.fill.tertiary, for: .widget)` for the
//     iOS 17 widget background.
//
// Widget Configuration (`LocalFirstNotesWidget`):
//   • `StaticConfiguration` (no user-configurable intents).
//   • Display name: "Recent Note".
//   • Supported families: `.systemSmall`, `.systemMedium`.
//
// Dependencies:
//   - WidgetKit, SwiftUI, SwiftData
//   - `SharedModels` (`NoteRecord`)
//

import WidgetKit
import SwiftUI
import SwiftData
import SharedModels

struct NoteEntry: TimelineEntry {
    let date: Date
    let title: String
    let body: String
    let tags: [String]
    let isEmpty: Bool
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> NoteEntry {
        NoteEntry(date: .now, title: "My Note", body: "Note content here...", tags: ["swift"], isEmpty: false)
    }
    
    func getSnapshot(in context: Context, completion: @escaping (NoteEntry) -> Void) {
        let entry = fetchLatestNoteEntry()
        completion(entry)
    }
    
    func getTimeline(in context: Context, completion: @escaping (Timeline<NoteEntry>) -> Void) {
        let entry = fetchLatestNoteEntry()
        
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: .now)!
        let timeline = Timeline(entries: [entry], policy: .after(nextUpdate))
        
        completion(timeline)
    }
    
    private func fetchLatestNoteEntry() -> NoteEntry {
        do {
            let config = ModelConfiguration(
                "LocalFirstNotes",
                groupContainer: .identifier("group.com.gupta.LocalFirstNotes.dev")
            )
            
            let container = try ModelContainer(for: NoteRecord.self, configurations: config)
            let context = ModelContext(container)
            
            var descriptor = FetchDescriptor<NoteRecord>(
                sortBy: [SortDescriptor(\.updatedAt, order: .reverse)]
            )
            
            descriptor.fetchLimit = 1
            
            let notes = try context.fetch(descriptor)
            
            if let note = notes.first {
                return NoteEntry(date: .now, title: note.title, body: note.body, tags: note.tags, isEmpty: false)
            }
        } catch {
            print("Widget: Failed to fetch notes: \(error)")
        }
        
        return NoteEntry(date: .now, title: "No Notes", body: "Create your first note!", tags: [], isEmpty: true)
    }
}

struct LocalFirstNotesWidgetEntryView: View {
    var entry: NoteEntry
    @Environment(\.widgetFamily) var widgetFamily
    
    var body: some View {
        switch widgetFamily {
        case .systemSmall:
             smallWidget
        case .systemMedium:
             mediumWidget
        default:
             mediumWidget
        }
    }
    
    private var smallWidget: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "note.text")
                .font(.title3)
                .foregroundStyle(Color.accentColor)
            
            Spacer()
            
            Text(entry.title)
                .font(.headline)
                .lineLimit(2)
            
            Text(entry.date, style: .relative)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .containerBackground(.fill.tertiary, for: .widget)
    }
    
    private var mediumWidget: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "note.text")
                    .foregroundStyle(Color.accentColor)
                Text(entry.title)
                    .font(.headline)
                    .lineLimit(1)
                Spacer()
                Text(entry.date, style: .relative)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            
            Text(entry.body)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(3)
            
            if !entry.tags.isEmpty {
                HStack(spacing: 4) {
                    ForEach(entry.tags.prefix(3), id: \.self) { tag in
                        Text("#\(tag)")
                            .font(.caption2)
                            .foregroundStyle(Color.accentColor)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

struct LocalFirstNotesWidget: Widget {
    let kind: String = "LocalFirstNotesWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            LocalFirstNotesWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Recent Note")
        .description("Shows your most recently updated note.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Preview
#Preview(as: .systemSmall) {
    LocalFirstNotesWidget()
} timeline: {
    NoteEntry(date: .now, title: "Shopping List", body: "Milk, eggs, bread", tags: ["groceries"], isEmpty: false)
}

#Preview(as: .systemMedium) {
    LocalFirstNotesWidget()
} timeline: {
    NoteEntry(date: .now, title: "Shopping List", body: "Milk, eggs, bread, butter, cheese, and some fruits for the week.", tags: ["groceries", "weekly"], isEmpty: false)
}
