//
//  HistorikView.swift
//  Min Tid
//
//  Created by Anders Jensen on 14/03/2026.
//

import SwiftUI
import SwiftData

// MARK: - Historik post type til samlet liste

enum HistorikPost: Identifiable {
    case arbejde(WorkSession)
    case ferie(FerieRegistrering)

    var id: UUID {
        switch self {
        case .arbejde(let s): return s.id
        case .ferie(let f): return f.id
        }
    }

    var dato: Date {
        switch self {
        case .arbejde(let s): return s.startTid
        case .ferie(let f): return f.fraDato
        }
    }
}

struct HistorikView: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \WorkSession.startTid, order: .reverse)
    private var alleSessioner: [WorkSession]

    @Query(sort: \FerieRegistrering.fraDato, order: .reverse)
    private var alleFerie: [FerieRegistrering]

    @State private var redigerSession: WorkSession? = nil
    @State private var redigerFerie: FerieRegistrering? = nil

    private var sorteretHistorik: [HistorikPost] {
        let arbejdePoster = alleSessioner.map { HistorikPost.arbejde($0) }
        let feriePoster = alleFerie.map { HistorikPost.ferie($0) }
        return (arbejdePoster + feriePoster).sorted { $0.dato > $1.dato }
    }

    /// Grupperet efter måned
    private var grupperetHistorik: [(nøgle: String, poster: [HistorikPost])] {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "da_DK")
        formatter.dateFormat = "MMMM yyyy"

        var grupper: [(String, [HistorikPost])] = []
        var aktuelNøgle: String = ""
        var aktuelGruppe: [HistorikPost] = []

        for post in sorteretHistorik {
            let nøgle = formatter.string(from: post.dato).capitalized
            if nøgle != aktuelNøgle {
                if !aktuelGruppe.isEmpty {
                    grupper.append((aktuelNøgle, aktuelGruppe))
                }
                aktuelNøgle = nøgle
                aktuelGruppe = [post]
            } else {
                aktuelGruppe.append(post)
            }
        }
        if !aktuelGruppe.isEmpty {
            grupper.append((aktuelNøgle, aktuelGruppe))
        }
        return grupper.map { (nøgle: $0.0, poster: $0.1) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if sorteretHistorik.isEmpty {
                    ContentUnavailableView(
                        "Ingen registreringer",
                        systemImage: "clock.badge.xmark",
                        description: Text("Du har endnu ikke registreret nogen arbejdstid eller ferie.")
                    )
                } else {
                    List {
                        ForEach(grupperetHistorik, id: \.nøgle) { gruppe in
                            Section(gruppe.nøgle) {
                                ForEach(gruppe.poster) { post in
                                    switch post {
                                    case .arbejde(let session):
                                        ArbejdeRækkView(session: session)
                                            .contentShape(Rectangle())
                                            .onTapGesture { redigerSession = session }
                                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                                Button(role: .destructive) {
                                                    sletSession(session)
                                                } label: {
                                                    Label("Slet", systemImage: "trash")
                                                }
                                            }

                                    case .ferie(let ferie):
                                        FerieRækkView(ferie: ferie)
                                            .contentShape(Rectangle())
                                            .onTapGesture { redigerFerie = ferie }
                                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                                Button(role: .destructive) {
                                                    sletFerie(ferie)
                                                } label: {
                                                    Label("Slet", systemImage: "trash")
                                                }
                                            }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Historik")
            .sheet(item: $redigerSession) { session in
                RedigerSessionSheet(session: session)
            }
            .sheet(item: $redigerFerie) { ferie in
                RedigerFerieSheet(ferie: ferie)
            }
        }
    }

    private func sletSession(_ session: WorkSession) {
        modelContext.delete(session)
    }

    private func sletFerie(_ ferie: FerieRegistrering) {
        modelContext.delete(ferie)
    }
}

// MARK: - Arbejde Række

struct ArbejdeRækkView: View {
    let session: WorkSession

    private var varighedTekst: String {
        let interval = session.varighed
        let timer = Int(interval) / 3600
        let minutter = (Int(interval) % 3600) / 60
        return "\(timer)t \(String(format: "%02d", minutter))m"
    }

    var body: some View {
        HStack {
            Image(systemName: session.erAktiv ? "clock.fill" : "checkmark.circle.fill")
                .foregroundStyle(session.erAktiv ? .orange : .green)
                .font(.title3)

            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(session.startTid, format: .dateTime.day().month().year())
                        .font(.subheadline)
                        .fontWeight(.medium)
                    if session.erAktiv {
                        Text("(Aktiv)")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }

                HStack(spacing: 4) {
                    Text(session.startTid, format: .dateTime.hour().minute())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("→")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if let slut = session.slutTid {
                        Text(slut, format: .dateTime.hour().minute())
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Ikke stoppet")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }
            }

            Spacer()

            Text(varighedTekst)
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(session.erAktiv ? .orange : .primary)
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Ferie Række

struct FerieRækkView: View {
    let ferie: FerieRegistrering

    private var antalDage: Int {
        ferie.dage.count
    }

    private var datoTekst: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "da_DK")
        formatter.dateFormat = "d. MMM"
        let fra = formatter.string(from: ferie.fraDato)
        let til = formatter.string(from: ferie.tilDato)
        if Calendar.current.isDate(ferie.fraDato, inSameDayAs: ferie.tilDato) {
            return fra
        }
        return "\(fra) – \(til)"
    }

    var body: some View {
        HStack {
            Image(systemName: "sun.max.fill")
                .foregroundStyle(.blue)
                .font(.title3)

            VStack(alignment: .leading, spacing: 2) {
                Text("Ferie")
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(datoTekst)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Text("\(antalDage) dag\(antalDage != 1 ? "e" : "")")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(.blue)
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Rediger Session Sheet

struct RedigerSessionSheet: View {
    @Bindable var session: WorkSession
    @Environment(\.dismiss) private var dismiss

    @State private var startTid: Date
    @State private var slutTid: Date
    @State private var harSlutTid: Bool

    init(session: WorkSession) {
        self.session = session
        _startTid = State(initialValue: session.startTid)
        _slutTid = State(initialValue: session.slutTid ?? Date())
        _harSlutTid = State(initialValue: session.slutTid != nil)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Arbejdssession") {
                    DatePicker("Start tidspunkt", selection: $startTid, displayedComponents: [.date, .hourAndMinute])
                        .environment(\.locale, Locale(identifier: "da_DK"))

                    Toggle("Har sluttidspunkt", isOn: $harSlutTid)

                    if harSlutTid {
                        DatePicker("Slut tidspunkt", selection: $slutTid, in: startTid..., displayedComponents: [.date, .hourAndMinute])
                            .environment(\.locale, Locale(identifier: "da_DK"))
                    }
                }

                if harSlutTid {
                    Section {
                        let interval = slutTid.timeIntervalSince(startTid)
                        let timer = Int(interval) / 3600
                        let minutter = (Int(interval) % 3600) / 60
                        Text("Varighed: \(timer)t \(String(format: "%02d", minutter))m")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Rediger session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuller") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Gem") {
                        session.startTid = startTid
                        session.slutTid = harSlutTid ? slutTid : nil
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Rediger Ferie Sheet

struct RedigerFerieSheet: View {
    @Bindable var ferie: FerieRegistrering
    @Environment(\.dismiss) private var dismiss

    @State private var fraDato: Date
    @State private var tilDato: Date

    init(ferie: FerieRegistrering) {
        self.ferie = ferie
        _fraDato = State(initialValue: ferie.fraDato)
        _tilDato = State(initialValue: ferie.tilDato)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Ferieperiode") {
                    DatePicker("Fra dato", selection: $fraDato, displayedComponents: .date)
                        .environment(\.locale, Locale(identifier: "da_DK"))
                        .onChange(of: fraDato) { _, ny in
                            if ny > tilDato { tilDato = ny }
                        }
                    DatePicker("Til dato", selection: $tilDato, in: fraDato..., displayedComponents: .date)
                        .environment(\.locale, Locale(identifier: "da_DK"))
                }

                Section {
                    let kalender = Calendar.current
                    let fra = kalender.startOfDay(for: fraDato)
                    let til = kalender.startOfDay(for: tilDato)
                    let dage = (kalender.dateComponents([.day], from: fra, to: til).day ?? 0) + 1
                    Text("Antal feriedage: \(dage)")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Rediger ferie")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuller") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Gem") {
                        ferie.fraDato = fraDato
                        ferie.tilDato = tilDato
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    HistorikView()
        .modelContainer(for: [WorkSession.self, FerieRegistrering.self], inMemory: true)
}
