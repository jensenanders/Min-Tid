//
//  Min_TidApp.swift
//  Min Tid
//
//  Created by Anders Jensen on 14/03/2026.
//

import SwiftUI
import SwiftData

@main
struct Min_TidApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            WorkSession.self,
            FerieRegistrering.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}
