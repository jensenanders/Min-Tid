//
//  MånedView.swift
//  Min Tid
//
//  Created by Anders Jensen on 14/03/2026.
//

import SwiftUI
import SwiftData

struct MånedView: View {
    @Query private var alleSessioner: [WorkSession]
    @Query private var alleFerie: [FerieRegistrering]

    @AppStorage("normtid") private var normtid: Double = 37.0
    @AppStorage("fejrMaj") private var fejrMaj: Bool = false
    @AppStorage("fejrGrundlov") private var fejrGrundlov: Bool = false

    @State private var månedOffset: Int = 0

    private var danskalender: Calendar {
        var kal = Calendar(identifier: .gregorian)
        kal.locale = Locale(identifier: "da_DK")
        kal.firstWeekday = 2
        return kal
    }

    /// Den første dag i den valgte måned
    private var førsteDagIMåned: Date {
        let idag = Date()
        var komponenter = danskalender.dateComponents([.year, .month], from: idag)
        komponenter.day = 1
        let førsteDag = danskalender.date(from: komponenter)!
        return danskalender.date(byAdding: .month, value: månedOffset, to: førsteDag)!
    }

    private var månedNavn: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "da_DK")
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: førsteDagIMåned).capitalized
    }

    private var år: Int {
        danskalender.component(.year, from: førsteDagIMåned)
    }

    /// Alle dage i måneden
    private var dageIMåned: [Date] {
        guard let range = danskalender.range(of: .day, in: .month, for: førsteDagIMåned) else { return [] }
        return range.compactMap { dag -> Date? in
            var comp = danskalender.dateComponents([.year, .month], from: førsteDagIMåned)
            comp.day = dag
            return danskalender.date(from: comp)
        }
    }

    /// Antal mandag–fredag-dage i måneden minus helligdage
    private var arbejdsdageIMåned: Int {
        let helligdage = HelligdagService.helligdage(år: år, fejrMaj: fejrMaj, fejrGrundlov: fejrGrundlov)
        let helligdagStartOfDay = Set(helligdage.map { danskalender.startOfDay(for: $0) })

        return dageIMåned.filter { dag in
            let ugedag = danskalender.component(.weekday, from: dag)
            // 2=mandag, 3=tirsdag, 4=onsdag, 5=torsdag, 6=fredag
            let erHverdag = (2...6).contains(ugedag)
            let erHelligdag = helligdagStartOfDay.contains(danskalender.startOfDay(for: dag))
            return erHverdag && !erHelligdag
        }.count
    }

    /// Månedlig normtid baseret på arbejdsdage
    private var månedligNormtid: Double {
        Double(arbejdsdageIMåned) * (normtid / 5.0)
    }

    /// Totale arbejdstimer i måneden
    private var månedligeArbejdstimer: Double {
        dageIMåned.reduce(0.0) { $0 + timerForDag($1) }
    }

    /// Antal feriedage i måneden
    private var feriedageIMåned: Int {
        dageIMåned.filter { erFeriedag($0) }.count
    }

    /// Antal helligdage i måneden
    private var helligdageIMåned: [Date] {
        let helligdage = HelligdagService.helligdage(år: år, fejrMaj: fejrMaj, fejrGrundlov: fejrGrundlov)
        return dageIMåned.filter { dag in
            let dagStart = danskalender.startOfDay(for: dag)
            return helligdage.contains { danskalender.startOfDay(for: $0) == dagStart }
        }
    }

    private var difference: Double {
        månedligeArbejdstimer - månedligNormtid
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // --- Navigation header ---
                HStack {
                    Button {
                        månedOffset -= 1
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.title2)
                            .padding()
                    }

                    Spacer()

                    Text(månedNavn)
                        .font(.title2)
                        .fontWeight(.bold)

                    Spacer()

                    Button {
                        månedOffset += 1
                    } label: {
                        Image(systemName: "chevron.right")
                            .font(.title2)
                            .padding()
                    }
                    .disabled(månedOffset >= 0)
                }

                Divider()

                List {
                    // --- Arbejdstimer sektion ---
                    Section("Arbejdstimer") {
                        StatRækkView(
                            label: "Registrerede timer",
                            værdi: formatTimer(månedligeArbejdstimer),
                            farve: .primary
                        )
                        StatRækkView(
                            label: "Månedlig normtid",
                            værdi: formatTimer(månedligNormtid),
                            farve: .secondary
                        )
                        HStack {
                            Text("Difference")
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text((difference >= 0 ? "+" : "") + formatTimer(difference))
                                .fontWeight(.semibold)
                                .foregroundStyle(difference >= 0 ? .green : .red)
                        }
                    }

                    // --- Oversigt sektion ---
                    Section("Oversigt") {
                        StatRækkView(
                            label: "Arbejdsdage i måneden",
                            værdi: "\(arbejdsdageIMåned) dage",
                            farve: .primary
                        )
                        StatRækkView(
                            label: "Feriedage",
                            værdi: "\(feriedageIMåned) dage",
                            farve: feriedageIMåned > 0 ? .blue : .secondary
                        )
                        StatRækkView(
                            label: "Helligdage",
                            værdi: "\(helligdageIMåned.count) dage",
                            farve: helligdageIMåned.count > 0 ? .orange : .secondary
                        )
                    }

                    // --- Status sektion ---
                    Section {
                        HStack {
                            Spacer()
                            VStack(spacing: 8) {
                                let procent = månedligNormtid > 0 ? min(månedligeArbejdstimer / månedligNormtid, 2.0) : 0
                                let procentTekst = månedligNormtid > 0 ? Int((månedligeArbejdstimer / månedligNormtid) * 100) : 0

                                ProgressView(value: procent, total: 1.0)
                                    .tint(difference >= 0 ? .green : .orange)
                                    .scaleEffect(x: 1, y: 2)
                                    .padding(.horizontal)

                                Text("\(procentTekst)% af normtid opfyldt")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity)
                            Spacer()
                        }
                        .padding(.vertical, 8)
                    }
                }
            }
            .navigationTitle("Månedsoversigt")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Hjælpefunktioner

    private func timerForDag(_ dato: Date) -> Double {
        let start = danskalender.startOfDay(for: dato)
        guard let slut = danskalender.date(byAdding: .day, value: 1, to: start) else { return 0 }

        return alleSessioner
            .filter { session in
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

    private func formatTimer(_ t: Double) -> String {
        let absT = abs(t)
        let timer = Int(absT)
        let minutter = Int((absT - Double(timer)) * 60)
        let prefix = t < 0 ? "-" : ""
        return "\(prefix)\(timer)t \(String(format: "%02d", minutter))m"
    }
}

// MARK: - Stat Række

struct StatRækkView: View {
    let label: String
    let værdi: String
    let farve: Color

    var body: some View {
        HStack {
            Text(label)
                .foregroundStyle(.primary)
            Spacer()
            Text(værdi)
                .fontWeight(.medium)
                .foregroundStyle(farve)
        }
    }
}

#Preview {
    MånedView()
        .modelContainer(for: [WorkSession.self, FerieRegistrering.self], inMemory: true)
}
