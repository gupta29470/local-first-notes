# Local First Notes

A notes app built entirely with Apple-native frameworks. No third-party dependencies.

Local-first with CloudKit sync, field-level conflict resolution, Core Spotlight search, home screen widgets, and media attachments.

<br>

---

## Demo

<p align="center">
  <img src="demo.gif" width="300" alt="Local First Notes demo" />
</p>

<br>

---

## Features

| Feature | Details |
|---|---|
| **Full CRUD** | Create, read, update, delete notes with title, body, and tags |
| **Media attachments** | PhotosPicker, up to 10 images per note, JPEG compression, full-screen viewer |
| **CloudKit sync** | Automatic via SwiftData + private CloudKit database |
| **Field-level conflict resolution** | Per-field timestamps — editing title on Device A and body on Device B merges correctly |
| **Core Spotlight** | Notes indexed in iOS system search, deep-links back into the app |
| **Home screen widget** | Small + medium sizes, shows latest note, refreshes every 30 min |
| **Universal Links** | Shareable note URLs with deep link handling |
| **Pagination** | 10 notes per page, infinite scroll, pull-to-refresh |
| **Search & sort** | Real-time search (title + body), 4 sort options |
| **Tag system** | Create, select, remove tags with chip UI and suggestions |
| **Sync status** | Real-time toolbar indicator (idle / syncing / succeeded / failed) |
| **Background tasks** | Periodic Spotlight re-indexing + orphaned record cleanup |

<br>

---

## Architecture

**Clean Architecture + MVVM** — 4 layers with strict dependency rules:

```
App/              → Entry point, DI container, navigation, deep links
Domain/           → Repository protocols (zero framework imports)
Data/             → SwiftData repos, CloudKit sync, Spotlight, media storage, background tasks
Features/         → MVVM: ViewModel + SwiftUI views
SharedModels/     → Swift Package: SwiftData @Model classes shared between app & widget
```

<br>

---

## Tech

`SwiftUI` · `SwiftData` · `CloudKit` · `Core Spotlight` · `WidgetKit` · `PhotosUI` · `BackgroundTasks` · `App Groups` · `Observation` · `Universal Links`

**Zero third-party dependencies.**

<br>

---

## Key Implementation Details

- **Field-level conflict resolution** — Each field (title, body, tags) has its own timestamp in `SyncMetadata`. On CloudKit conflict, the resolver picks the newest value *per field*, not whole-note last-write-wins.

- **Shared Swift Package** — SwiftData models are in a local Swift Package (`SharedModels`) so both the main app and widget extension share the same schema.

- **App Group container** — `ModelConfiguration` uses a shared App Group so the widget reads the same database as the main app.

- **3-tier deep link fallback** — On deep link: (1) check in-memory cache → (2) ViewModel fetch → (3) direct repository fetch. The note is found even if the list hasn't loaded.

- **Side effects on every mutation** — Create/update/delete automatically re-indexes Spotlight and reloads widget timelines.

- **Orphan cleanup** — A `BGProcessingTask` runs ~every 24h to delete `SyncMetadata` and `MediaAttachment` records whose parent note no longer exists.
