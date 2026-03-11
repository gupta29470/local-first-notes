//
//  LocalFirstNotesWidgetBundle.swift
//  LocalFirstNotesWidget
//
//  Created by Aakash Madhavlal Gupta on 07/03/26.
//

// MARK: - Code Documentation
//
// Purpose:
//   `@main` entry point for the widget extension. Declares the bundle
//   of widgets that this extension provides.
//
// Architecture Layer: Widget Extension (Entry Point)
//   Equivalent to `LocalFirstNotesApp` but for the widget target.
//
// Body:
//   • Contains a single widget: `LocalFirstNotesWidget()`.
//   • Additional widgets (e.g., a "Tags" widget) can be added here later.
//
// Dependencies:
//   - WidgetKit, SwiftUI
//

import WidgetKit
import SwiftUI

@main
struct LocalFirstNotesWidgetBundle: WidgetBundle {
    var body: some Widget {
        LocalFirstNotesWidget()
    }
}
