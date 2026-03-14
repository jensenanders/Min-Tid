//
//  Item.swift
//  Min Tid
//
//  Created by Anders Jensen on 14/03/2026.
//

import Foundation
import SwiftData

// MARK: - SwiftData Modeller

@Model
final class WorkSession {
    var id: UUID
    var startTid: Date
    var slutTid: Date?

    init(startTid: Date, slutTid: Date? = nil) {
        self.id = UUID()
        self.startTid = startTid
        self.slutTid = slutTid
    }

    var varighed: TimeInterval {
        let slut = slutTid ?? Date()
        return slut.timeIntervalSince(startTid)
    }

    var erAktiv: Bool {
        slutTid == nil
    }
}

@Model
final class FerieRegistrering {
    var id: UUID
    var fraDato: Date
    var tilDato: Date

    init(fraDato: Date, tilDato: Date) {
        self.id = UUID()
        self.fraDato = fraDato
        self.tilDato = tilDato
    }

    /// Returnerer alle dage i ferieperioden (kun dato-del, ikke tid)
    var dage: [Date] {
        var kalender = Calendar.current
        kalender.firstWeekday = 2
        var dage: [Date] = []
        var current = kalender.startOfDay(for: fraDato)
        let slut = kalender.startOfDay(for: tilDato)
        while current <= slut {
            dage.append(current)
            guard let næste = kalender.date(byAdding: .day, value: 1, to: current) else { break }
            current = næste
        }
        return dage
    }
}

// MARK: - Helligdag Service

struct HelligdagService {

    /// Beregner alle danske helligdage for et givet år.
    /// fejrMaj: om 1. maj skal medtages
    /// fejrGrundlov: om Grundlovsdag (5. juni) skal medtages
    static func helligdage(år: Int, fejrMaj: Bool = false, fejrGrundlov: Bool = false) -> [Date] {
        var dage: [Date] = []
        let kalender = Calendar(identifier: .gregorian)

        func dato(_ dag: Int, _ måned: Int) -> Date? {
            var komponent = DateComponents()
            komponent.year = år
            komponent.month = måned
            komponent.day = dag
            komponent.hour = 12
            return kalender.date(from: komponent)
        }

        // --- Påskeberegning (Gauss algoritme) ---
        let påskedag = beregnPåskedag(år: år, kalender: kalender)

        if let d = påskedag {
            // Skærtorsdag (-3 dage fra påske)
            if let skær = kalender.date(byAdding: .day, value: -3, to: d) { dage.append(skær) }
            // Langfredag (-2)
            if let lang = kalender.date(byAdding: .day, value: -2, to: d) { dage.append(lang) }
            // Påskedag
            dage.append(d)
            // 2. påskedag (+1)
            if let anden = kalender.date(byAdding: .day, value: 1, to: d) { dage.append(anden) }
            // Kr. himmelfartsdag (+39)
            if let himmel = kalender.date(byAdding: .day, value: 39, to: d) { dage.append(himmel) }
            // Pinsedag (+49)
            if let pinse = kalender.date(byAdding: .day, value: 49, to: d) { dage.append(pinse) }
            // 2. pinsedag (+50)
            if let pinse2 = kalender.date(byAdding: .day, value: 50, to: d) { dage.append(pinse2) }
        }

        // --- Faste helligdage ---
        // Nytårsdag
        if let d = dato(1, 1) { dage.append(d) }
        // Juledag
        if let d = dato(25, 12) { dage.append(d) }
        // 2. juledag
        if let d = dato(26, 12) { dage.append(d) }

        // --- Valgfrie helligdage ---
        if fejrMaj, let d = dato(1, 5) { dage.append(d) }
        if fejrGrundlov, let d = dato(5, 6) { dage.append(d) }

        return dage
    }

    /// Returner om en given dato er en helligdag
    static func erHelligdag(_ dato: Date, fejrMaj: Bool = false, fejrGrundlov: Bool = false) -> Bool {
        let kalender = Calendar(identifier: .gregorian)
        let år = kalender.component(.year, from: dato)
        let dage = helligdage(år: år, fejrMaj: fejrMaj, fejrGrundlov: fejrGrundlov)
        let startOfDato = kalender.startOfDay(for: dato)
        return dage.contains { kalender.startOfDay(for: $0) == startOfDato }
    }

    /// Beregner påskedagen for et givet år (anonym algoritme / Computus)
    private static func beregnPåskedag(år: Int, kalender: Calendar) -> Date? {
        let a = år % 19
        let b = år / 100
        let c = år % 100
        let d = b / 4
        let e = b % 4
        let f = (b + 8) / 25
        let g = (b - f + 1) / 3
        let h = (19 * a + b - d - g + 15) % 30
        let i = c / 4
        let k = c % 4
        let l = (32 + 2 * e + 2 * i - h - k) % 7
        let m = (a + 11 * h + 22 * l) / 451
        let måned = (h + l - 7 * m + 114) / 31
        let dag = ((h + l - 7 * m + 114) % 31) + 1

        var komponent = DateComponents()
        komponent.year = år
        komponent.month = måned
        komponent.day = dag
        komponent.hour = 12
        return kalender.date(from: komponent)
    }
}
