//
//  ContentView.swift
//  Min Tid
//
//  Created by Anders Jensen on 14/03/2026.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    var body: some View {
        TabView {
            RegistrerView()
                .tabItem {
                    Label("Registrer", systemImage: "clock")
                }

            UgeView()
                .tabItem {
                    Label("Uge", systemImage: "calendar")
                }

            MånedView()
                .tabItem {
                    Label("Måned", systemImage: "calendar.badge.clock")
                }

            HistorikView()
                .tabItem {
                    Label("Historik", systemImage: "list.bullet.clipboard")
                }

            IndstillingerView()
                .tabItem {
                    Label("Indstillinger", systemImage: "gearshape")
                }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [WorkSession.self, FerieRegistrering.self], inMemory: true)
}
