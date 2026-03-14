//
//  UgeView.swift
//  Min Tid
//
//  Created by Anders Jensen on 14/03/2026.
//

import SwiftUI
import SwiftData

struct UgeView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var alleSessioner: [WorkSession]
    @Query private var alleFerie: [FerieRegistrering]

    @AppStorage("normtid") private var normtid: Double = 37.0
    @AppStorage("fejrMaj") private var fejrMaj: Bool = false
    @AppStorage("fejrGrundlov") private var fejrGrundlov: Bool = false

    @State private var valgtUgeOffset: Int = 0

    private var danskalender: Calendar {
        var kal = Calendar(identifier: .gregorian)
        kal.locale = Locale(identifier: "da_DK")
        kal.firstWeekday = 2 // Mandag
        return kal
    }

    /// Returnerer mandag i den valgte uge
    private var mandagIUge: Date {
        let idag = danskalender.startOfDay(for: Date())
        let ugeStart = danskalender.date(from: danskalender.dateComponents([.yearForWeekOfYear, .weekOfYear], from: idag))!
        return danskalender.date(byAdding: .weekOfYear, value: valgtUgeOffset, to: ugeStart)!
    }

    /// De 7 dage i den valgte uge (man–søn)
    private var dageIUge: [Date] {
        (0..<7).compactMap { danskalender.date(byAdding: .day, value: $0, to: mandagIUge) }
    }

    /// Ugenummer
    private var ugeNummer: Int {
        danskalender.component(.weekOfYear, from: mandagIUge)
    }

    /// År for den valgte uge
    private var år: Int {
        danskalender.component(.yearForWeekOfYear, from: mandagIUge)
    }

    /// Totale timer i ugen
    private var ugensTotalTimer: Double {
        dageIUge.reduce(0.0) { $0 + timerForDag($1) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // --- Navigation header ---
                HStack {
                    Button {
                        valgtUgeOffset -= 1
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.title2)
                            .padding()
                    }

                    Spacer()

                    VStack(spacing: 2) {
                        Text("Uge \(ugeNummer)")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("\(år)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Button {
                        valgtUgeOffset += 1
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.title2)
                            .padding()
                    }
                    .disabled(valgtUgeOffset >= 0)
                }

                Divider()

                // --- Ugeoversigt liste ---
                List {
                    Section {
                        ForEach(dageIUge, id: \.self) { dag in
                            DagRækkView(
                                dato: dag,
                                timer: timerForDag(dag),
                                erHelligdag: HelligdagService.erHelligdag(dag, fejrMaj: fejrMaj, fejrGrundlov: fejrGrundlov),
                                erFeriedag: erFeriedag(dag),
                                erIDag: danskalender.isDateInToday(dag)
                            )
                        }
                    }

                    Section {
                        HStack {
                            Text("Ugens total")
                                .fontWeight(.semibold)
                            Spacer()
                            Text(formatTimer(ugensTotalTimer))
                                .fontWeight(.bold)
                                .foregroundStyle(ugensTotalTimer >= normtid ? .green : .red)
                        }

                        HStack {
                            Text("Normtid")
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text(formatTimer(normtid))
                                .foregroundStyle(.secondary)
                        }

                        HStack {
                            Text("Difference")
                                .foregroundStyle(.secondary)
                            Spacer()
                            let diff = ugensTotalTimer - normtid
                            Text((diff >= 0 ? "+" : "") + formatTimer(diff))
                                .foregroundStyle(diff >= 0 ? .green : .red)
                        }
                    }
                }
            }
            .navigationTitle("Ugeoversigt")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Hjælpefunktioner

    private func timerForDag(_ dato: Date) -> Double {
        let start = danskalender.startOfDay(for: dato)
        guard let slut = danskalender.date(byAdding: .day, value: 1, to: start) else { return 0 }

        return alleSessioner
            .filter { session in
                // Sessionen overlapper med dagen
                let sessionStart = session.startTid
                let sessionSlut = session.slutTid ?? Date()
                return sessionStart < slut && sessionSlut > start
            }
            .reduce(0.0) { total, session in
                let sessionStart = max(session.startTid, start)
                let sessionSlut = min(session.slutTid ?? Date(), slut)
                return total + max(0, sessionSlut.timeIntervalSince(sessionStart)) / 3600
            }
    }

    private func erFeriedag(_ dato: Date) -> Bool {
        let dagStart = danskalender.startOfDay(for: dato)
        return alleFerie.contains { ferie in
            let fraStart = danskalender.startOfDay(for: ferie.fraDato)
            let tilStart = danskalender.startOfDay(for: ferie.tilDato)
            return dagStart >= fraStart && dagStart <= tilStart
        }
    }

    private func formatTimer(_ timer: Double) -> String {
        let absTimer = abs(timer)
        let t = Int(absTimer)
        let m = Int((absTimer - Double(t)) * 60)
        let prefix = timer < 0 ? "-" : ""
        return "\(prefix)\(t)t \(String(format: "%02d", m))m"
    }
}

// MARK: - Dag Række

struct DagRækkView: View {
    let dato: Date
    let timer: Double
    let erHelligdag: Bool
    let erFeriedag: Bool
    let erIDag: Bool

    private var dagNavn: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "da_DK")
        formatter.dateFormat = "EEEE d. MMM"
        return formatter.string(from: dato).capitalized
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(dagNavn)
                        .fontWeight(erIDag ? .bold : .regular)
                        .foregroundStyle(erIDag ? .blue : .primary)

                    if erHelligdag {
                        Text("🎉")
                            .font(.caption)
                    }
                    if erFeriedag {
                        Text("🏖️")
                            .font(.caption)
                    }
                }
            }

            Spacer()

            if erFeriedag && timer == 0 {
                Text("Ferie")
                    .foregroundStyle(.blue)
                    .font(.subheadline)
            } else if timer > 0 {
                Text(formatTimer(timer))
                    .fontWeight(erIDag ? .bold : .regular)
                    .foregroundStyle(erIDag ? .blue : .primary)
            } else {
                Text("—")
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }

    private func formatTimer(_ t: Double) -> String {
        let timer = Int(t)
        let minutter = Int((t - Double(timer)) * 60)
        return "\(timer)t \(String(format: "%02d", minutter))m"
    }
}

#Preview {
    UgeView()
        .modelContainer(for: [WorkSession.self, FerieRegistrering.self], inMemory: true)
}
