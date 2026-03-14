//
//  IndstillingerView.swift
//  Min Tid
//
//  Created by Anders Jensen on 14/03/2026.
//

import SwiftUI

struct IndstillingerView: View {
    @AppStorage("normtid") private var normtid: Double = 37.0
    @AppStorage("fejrMaj") private var fejrMaj: Bool = false
    @AppStorage("fejrGrundlov") private var fejrGrundlov: Bool = false

    private var månedligNormtid: Double {
        // Ca. 4.33 uger pr. måned
        normtid * (52.0 / 12.0)
    }

    var body: some View {
        NavigationStack {
            Form {
                // --- Normtid sektion ---
                Section {
                    HStack {
                        Text("Timer pr. uge")
                        Spacer()
                        Text("\(Int(normtid)) timer")
                            .foregroundStyle(.secondary)
                            .fontWeight(.medium)
                    }

                    Stepper(
                        value: $normtid,
                        in: 1...60,
                        step: 0.5
                    ) {
                        EmptyView()
                    }

                    HStack {
                        Text("Timer pr. dag (5-dages uge)")
                            .foregroundStyle(.secondary)
                            .font(.caption)
                        Spacer()
                        Text(String(format: "%.1f t", normtid / 5.0))
                            .foregroundStyle(.secondary)
                            .font(.caption)
                    }
                } header: {
                    Text("Normtid")
                } footer: {
                    Text("Normtiden bruges til at beregne om du har arbejdet nok i løbet af en uge og en måned.")
                }

                // --- Valgfrie helligdage sektion ---
                Section {
                    Toggle(isOn: $fejrMaj) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("1. maj")
                            Text("Arbejdernes internationale kampdag")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Toggle(isOn: $fejrGrundlov) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Grundlovsdag")
                            Text("5. juni — Danmarks grundlovsdag")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                } header: {
                    Text("Valgfrie helligdage")
                } footer: {
                    Text("Aktiverede helligdage trækkes fra den månedlige normtid og markeres i ugeoversigten.")
                }

                // --- Faste helligdage sektion (info) ---
                Section("Faste helligdage") {
                    HelligdagRækkView(navn: "Nytårsdag", dato: "1. januar")
                    HelligdagRækkView(navn: "Skærtorsdag", dato: "Varierer (påske)")
                    HelligdagRækkView(navn: "Langfredag", dato: "Varierer (påske)")
                    HelligdagRækkView(navn: "Påskedag", dato: "Varierer")
                    HelligdagRækkView(navn: "2. påskedag", dato: "Varierer")
                    HelligdagRækkView(navn: "Kr. Himmelfartsdag", dato: "Varierer (påske + 39)")
                    HelligdagRækkView(navn: "Pinsedag", dato: "Varierer (påske + 49)")
                    HelligdagRækkView(navn: "2. Pinsedag", dato: "Varierer (påske + 50)")
                    HelligdagRækkView(navn: "Juledag", dato: "25. december")
                    HelligdagRækkView(navn: "2. Juledag", dato: "26. december")
                }
            }
            .navigationTitle("Indstillinger")
        }
    }
}

// MARK: - Helligdag Række

struct HelligdagRækkView: View {
    let navn: String
    let dato: String

    var body: some View {
        HStack {
            Text("🎉")
            Text(navn)
            Spacer()
            Text(dato)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

#Preview {
    IndstillingerView()
}
