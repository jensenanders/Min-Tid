//
//  RegistrerView.swift
//  Min Tid
//
//  Created by Anders Jensen on 14/03/2026.
//

import SwiftUI
import SwiftData

struct RegistrerView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(filter: #Predicate<WorkSession> { $0.slutTid == nil })
    private var aktiveSessioner: [WorkSession]

    @Query(sort: \WorkSession.startTid, order: .reverse)
    private var alleSessioner: [WorkSession]

    @State private var visTimer: TimeInterval = 0
    @State private var timerAktiv = false
    @State private var timer: Timer? = nil
    @State private var visFerieSheet = false
    @State private var visAdvarsel = false

    // Ferie sheet state
    @State private var ferieFraDato = Date()
    @State private var ferieTilDato = Date()

    private var aktivSession: WorkSession? {
        aktiveSessioner.first
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                Spacer()

                // --- Status sektion ---
                VStack(spacing: 8) {
                    if let session = aktivSession {
                        Image(systemName: "clock.fill")
                            .font(.system(size: 60))
                            .foregroundStyle(.orange)

                        Text("Arbejde i gang")
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundStyle(.orange)

                        Text(formatVarighed(visTimer))
                            .font(.system(size: 48, weight: .bold, design: .monospaced))
                            .foregroundStyle(.primary)

                        Text("Startet \(session.startTid, format: .dateTime.hour().minute())")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        Image(systemName: "clock")
                            .font(.system(size: 60))
                            .foregroundStyle(.secondary)

                        Text("Ingen aktiv session")
                            .font(.title2)
                            .fontWeight(.semibold)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding()

                // --- Knapper ---
                VStack(spacing: 16) {
                    // Start knap
                    Button {
                        startArbejde()
                    } label: {
                        Label("Start arbejde", systemImage: "play.fill")
                            .font(.title3)
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                    .disabled(aktivSession != nil)

                    // Stop knap
                    Button {
                        stopArbejde()
                    } label: {
                        Label("Stop arbejde", systemImage: "stop.fill")
                            .font(.title3)
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                    .disabled(aktivSession == nil)

                    // Ferie knap
                    Button {
                        ferieFraDato = Date()
                        ferieTilDato = Date()
                        visFerieSheet = true
                    } label: {
                        Label("Registrer ferie", systemImage: "sun.max.fill")
                            .font(.title3)
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                            .padding()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.blue)
                }
                .padding(.horizontal)

                Spacer()
            }
            .navigationTitle("Min Tid")
            .navigationBarTitleDisplayMode(.large)
            .alert("Aktiv session eksisterer", isPresented: $visAdvarsel) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Du har allerede en igangværende arbejdssession. Stop den først, inden du starter en ny.")
            }
            .sheet(isPresented: $visFerieSheet) {
                FerieSheet(fraDato: $ferieFraDato, tilDato: $ferieTilDato) { fra, til in
                    gemFerie(fra: fra, til: til)
                }
            }
            .onAppear {
                genoptagTimer()
            }
            .onDisappear {
                timer?.invalidate()
                timer = nil
            }
        }
    }

    // MARK: - Funktioner

    private func startArbejde() {
        // Tjek om der allerede er en åben session
        if aktivSession != nil {
            visAdvarsel = true
            return
        }
        let session = WorkSession(startTid: Date())
        modelContext.insert(session)
        startTimer(fra: session.startTid)
    }

    private func stopArbejde() {
        guard let session = aktivSession else { return }
        session.slutTid = Date()
        stopTimer()
    }

    private func gemFerie(fra: Date, til: Date) {
        let ferie = FerieRegistrering(fraDato: fra, tilDato: til)
        modelContext.insert(ferie)
    }

    private func startTimer(fra: Date) {
        timer?.invalidate()
        visTimer = Date().timeIntervalSince(fra)
        timerAktiv = true
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            Task { @MainActor in
                visTimer = Date().timeIntervalSince(fra)
            }
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
        timerAktiv = false
        visTimer = 0
    }

    private func genoptagTimer() {
        if let session = aktivSession {
            startTimer(fra: session.startTid)
        }
    }

    private func formatVarighed(_ interval: TimeInterval) -> String {
        let timer = Int(interval) / 3600
        let minutter = (Int(interval) % 3600) / 60
        let sekunder = Int(interval) % 60
        return String(format: "%02d:%02d:%02d", timer, minutter, sekunder)
    }
}

// MARK: - Ferie Sheet

struct FerieSheet: View {
    @Binding var fraDato: Date
    @Binding var tilDato: Date
    let onGem: (Date, Date) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Ferieperiode") {
                    DatePicker("Fra dato", selection: $fraDato, displayedComponents: .date)
                        .environment(\.locale, Locale(identifier: "da_DK"))
                    DatePicker("Til dato", selection: $tilDato, in: fraDato..., displayedComponents: .date)
                        .environment(\.locale, Locale(identifier: "da_DK"))
                }

                Section {
                    let antal = beregnAntalDage()
                    Text("Antal feriedage: \(antal)")
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Registrer ferie")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuller") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Gem") {
                        onGem(fraDato, tilDato)
                        dismiss()
                    }
                }
            }
        }
    }

    private func beregnAntalDage() -> Int {
        let kalender = Calendar.current
        let fra = kalender.startOfDay(for: fraDato)
        let til = kalender.startOfDay(for: tilDato)
        let komponenter = kalender.dateComponents([.day], from: fra, to: til)
        return (komponenter.day ?? 0) + 1
    }
}

#Preview {
    RegistrerView()
        .modelContainer(for: [WorkSession.self, FerieRegistrering.self], inMemory: true)
}
