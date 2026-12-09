import Foundation

enum RhythmFeature: String, CaseIterable, Identifiable, Codable {
    case long, eighths, sixteenths, dotted, saltillo, triplets, rests, ties, slurs, syncopation
    var id: String { rawValue }

    var label: String {
        switch self {
        case .long: "\(FigureNaming.current.plural(.half)) y \(FigureNaming.current.plural(.whole).lowercased())"
        case .eighths: FigureNaming.current.plural(.eighth)
        case .sixteenths: FigureNaming.current.plural(.sixteenth)
        case .dotted: "Puntillo"
        case .saltillo: "Saltillo"
        case .triplets: "Tresillos"
        case .rests: "Silencios"
        case .ties: "Ligaduras de prolongación"
        case .slurs: "Ligaduras de expresión (legato)"
        case .syncopation: "Síncopas"
        }
    }
}

/// Duración en ticks: negra = 48 (divisible para tresillos y semicorcheas).
enum NoteValue: Int {
    case whole = 192, half = 96, quarter = 48, eighth = 24, sixteenth = 12

    var beams: Int {
        switch self {
        case .eighth: 1
        case .sixteenth: 2
        default: 0
        }
    }

    var hasStem: Bool { self != .whole }
}

struct CellItem {
    let value: NoteValue
    var dotted = false
    var triplet = false
    var rest = false

    var ticks: Int {
        var t = value.rawValue
        if dotted { t = t * 3 / 2 }
        if triplet { t = t * 2 / 3 }
        return t
    }
}

/// Célula rítmica que llena uno o más tiempos.
struct RhythmCell {
    let items: [CellItem]
    let requires: Set<RhythmFeature>

    var ticks: Int { items.reduce(0) { $0 + $1.ticks } }
    var hasRest: Bool { items.contains { $0.rest } }

    static func library(for meter: Meter) -> [RhythmCell] {
        func n(_ v: NoteValue, dot: Bool = false, tri: Bool = false) -> CellItem {
            CellItem(value: v, dotted: dot, triplet: tri)
        }
        func r(_ v: NoteValue, dot: Bool = false, tri: Bool = false) -> CellItem {
            CellItem(value: v, dotted: dot, triplet: tri, rest: true)
        }

        if meter.isIrregular {
            // 5/8 y 7/8: se llenan grupo a grupo con células de 2 y de 3 corcheas.
            return library(for: .fourFour).filter { $0.ticks == 48 } + library(for: .sixEight).filter { $0.ticks == 72 }
        }

        if meter.isCompound {
            return [
                RhythmCell(items: [n(.quarter, dot: true)], requires: []),
                RhythmCell(items: [r(.quarter, dot: true)], requires: [.rests]),
                RhythmCell(items: [n(.quarter), r(.eighth)], requires: [.eighths, .rests]),
                RhythmCell(items: [n(.quarter), n(.eighth)], requires: [.eighths]),
                RhythmCell(items: [n(.eighth), n(.quarter)], requires: [.eighths]),
                RhythmCell(items: [n(.eighth), n(.eighth), n(.eighth)], requires: [.eighths]),
                RhythmCell(items: [r(.eighth), n(.eighth), n(.eighth)], requires: [.eighths, .rests]),
                RhythmCell(items: [r(.quarter), n(.eighth)], requires: [.eighths, .rests]),
                RhythmCell(items: [n(.eighth, dot: true), n(.sixteenth), n(.eighth)], requires: [.saltillo]),
                RhythmCell(items: [n(.sixteenth), n(.sixteenth), n(.eighth), n(.eighth)], requires: [.sixteenths]),
                RhythmCell(items: [n(.eighth), n(.eighth), n(.sixteenth), n(.sixteenth)], requires: [.sixteenths]),
                RhythmCell(items: [n(.half, dot: true)], requires: [.long]),
            ]
        }

        var cells = [
            RhythmCell(items: [n(.quarter)], requires: []),
            RhythmCell(items: [r(.quarter)], requires: [.rests]),
            RhythmCell(items: [n(.eighth), n(.eighth)], requires: [.eighths]),
            RhythmCell(items: [r(.eighth), n(.eighth)], requires: [.eighths, .rests]),
            RhythmCell(items: [n(.eighth), r(.eighth)], requires: [.eighths, .rests]),
            RhythmCell(items: [n(.sixteenth), n(.sixteenth), n(.sixteenth), n(.sixteenth)], requires: [.sixteenths]),
            RhythmCell(items: [n(.eighth), n(.sixteenth), n(.sixteenth)], requires: [.eighths, .sixteenths]),
            RhythmCell(items: [n(.sixteenth), n(.sixteenth), n(.eighth)], requires: [.eighths, .sixteenths]),
            RhythmCell(items: [n(.eighth, dot: true), n(.sixteenth)], requires: [.saltillo]),
            RhythmCell(items: [n(.eighth, tri: true), n(.eighth, tri: true), n(.eighth, tri: true)], requires: [.triplets]),
            RhythmCell(items: [n(.eighth, tri: true), r(.eighth, tri: true), n(.eighth, tri: true)], requires: [.triplets, .rests]),
            RhythmCell(items: [r(.sixteenth), n(.sixteenth), n(.sixteenth), n(.sixteenth)], requires: [.sixteenths, .rests]),
            RhythmCell(items: [n(.half)], requires: [.long]),
            RhythmCell(items: [n(.quarter, dot: true), n(.eighth)], requires: [.dotted]),
            RhythmCell(items: [n(.eighth), n(.quarter), n(.eighth)], requires: [.syncopation]),
            RhythmCell(items: [n(.quarter, tri: true), n(.quarter, tri: true), n(.quarter, tri: true)], requires: [.triplets, .long]),
        ]
        // Silencio de blanca solo donde marca media parte del compás (nunca en 3/4).
        if meter.measureTicks % 96 == 0 {
            cells.append(RhythmCell(items: [r(.half)], requires: [.long, .rests]))
        }
        if meter.measureTicks >= 144 {
            // Blanca con puntillo: llega con las corcheas (R3) o con el puntillo.
            cells.append(RhythmCell(items: [n(.half, dot: true)], requires: [.long, .eighths]))
            cells.append(RhythmCell(items: [n(.half, dot: true)], requires: [.long, .dotted]))
        }
        if meter.measureTicks >= 192 {
            cells.append(RhythmCell(items: [n(.whole)], requires: [.long]))
        }
        if meter.measureTicks == 192 {
            cells.append(RhythmCell(items: [r(.whole)], requires: [.long, .rests]))
        }
        return cells
    }
}


struct RhythmEvent {
    /// Inicio en ticks desde el comienzo del ejercicio.
    let tick: Int
    let item: CellItem
    let measure: Int
    let cellStart: Bool
    /// Una nota, o 2–3 si es intervalo/tríada (de grave a agudo). Vacío en silencios.
    var notes: [Note] = []
    var beamGroup: Int?
    var tupletGroup: Int?
    var tiedToNext = false
    var tiedFromPrevious = false

    var isRest: Bool { item.rest }
    var note: Note? { notes.first }
}

/// Lo que toca una mano en un pentagrama.
struct Voice {
    let clef: Clef
    let events: [RhythmEvent]
    /// Rangos de índices de eventos bajo una ligadura de expresión.
    let slurs: [ClosedRange<Int>]

    /// Signos a escribir por evento (alineados con `notes`). La alteración dura hasta la barra;
    /// la nota ligada no repite el signo.
    func displayedAccidentals(key: KeySignature, measures: Int) -> [Int: [Accidental?]] {
        var shown: [Int: [Accidental?]] = [:]
        for measure in 0..<measures {
            var state: [Int: Accidental] = [:]
            for i in events.indices where events[i].measure == measure && !events[i].notes.isEmpty {
                var signs: [Accidental?] = []
                for note in events[i].notes {
                    let current = state[note.diatonic] ?? key.accidental(for: note.letter)
                    state[note.diatonic] = note.accidental
                    signs.append(!events[i].tiedFromPrevious && note.accidental != current ? note.accidental : nil)
                }
                if signs.contains(where: { $0 != nil }) { shown[i] = signs }
            }
        }
        return shown
    }

    func label(_ style: NamingStyle) -> String {
        events.filter { !$0.isRest && !$0.tiedFromPrevious }
            .map { $0.notes.map { $0.name(style, octave: false) }.joined(separator: "-") }
            .joined(separator: " ")
    }
}

struct RhythmExercise: Identifiable {
    let id = UUID()
    let key: KeySignature
    let meter: Meter
    let measures: Int
    /// Una voz (una mano) o dos: mano derecha en clave de sol arriba, izquierda en fa abajo.
    let voices: [Voice]

    var totalTicks: Int { meter.measureTicks * measures }
    var clefLabel: String { voices.map(\.clef.label).joined(separator: "+") }

    func label(_ style: NamingStyle) -> String {
        voices.map { $0.label(style) }.joined(separator: " | ")
    }
}

struct RhythmGenerator {
    let settings: PracticeSettings

    func make() -> RhythmExercise {
        for _ in 0..<20 {
            let exercise = build()
            let onsets = exercise.voices.reduce(0) { total, voice in
                total + voice.events.filter { !$0.isRest && !$0.tiedFromPrevious }.count
            }
            if onsets >= 2 { return exercise }
        }
        return build()
    }

    /// Altura de las figuras en el modo de solo ritmo: la línea del medio (B4).
    static let rhythmNote = Note(diatonic: 34)

    private func build() -> RhythmExercise {
        if settings.rhythmOnly { return buildRhythm() }
        let key = settings.pickKey()
        let measures = min(max(settings.rhythmMeasures, 1), 8)
        let features = settings.rhythmFeatures
        let plan = HarmonyPlan.make(meter: settings.meter, measures: measures)
        let voices: [Voice]
        if settings.clef == .both && settings.handsAlternate {
            return RhythmExercise(key: key, meter: settings.meter, measures: measures,
                                  voices: alternateHands(features: features, key: key, measures: measures, plan: plan))
        }
        switch settings.clef {
        case .treble:
            voices = [voice(.treble, features: features, key: key, measures: measures, plan: plan)]
        case .bass:
            // Izquierda sola: en clave de sol alrededor del do central (Czerny Nos. 1–31) o en clave de fa.
            voices = settings.leftHandTreble
                ? [voice(.treble, features: features, key: key, measures: measures, plan: plan, range: Self.leftTrebleRange)]
                : [voice(.bass, features: features, key: key, measures: measures, plan: plan)]
        case .both:
            // Como en Czerny: la derecha lleva la melodía y la izquierda la acompaña con la misma armonía.
            // Solapamiento de claves: a veces la melodía va en la zona central (G3–F4, con líneas adicionales abajo).
            let overlap = settings.clefOverlap && Double.random(in: 0..<1) < 0.35
            voices = [
                voice(.treble, features: features, key: key, measures: measures, plan: plan, range: overlap ? 25...31 : nil),
                accompaniment(key: key, plan: plan, meter: settings.meter, measures: measures, features: features),
            ]
        }
        return RhythmExercise(key: key, meter: settings.meter, measures: measures, voices: voices)
    }

    /// Solo ritmo: una voz en una línea, todas las figuras a la misma altura y sin ligaduras de expresión.
    private func buildRhythm() -> RhythmExercise {
        let key = KeySignature(fifths: 0)
        let measures = min(max(settings.rhythmMeasures, 1), 8)
        let features = settings.rhythmFeatures.subtracting([.slurs])
        let plan = HarmonyPlan.make(meter: settings.meter, measures: measures)
        let melody = voice(.treble, features: features, key: key, measures: measures, plan: plan)
        let events = melody.events.map { event -> RhythmEvent in
            var copy = event
            copy.notes = event.isRest ? [] : [Self.rhythmNote]
            return copy
        }
        return RhythmExercise(key: key, meter: settings.meter, measures: measures,
                              voices: [Voice(clef: .treble, events: events, slurs: [])])
    }

    private func voice(_ clef: Clef, features: Set<RhythmFeature>, key: KeySignature,
                       measures: Int, plan: HarmonyPlan, range: ClosedRange<Int>? = nil) -> Voice {
        let meter = settings.meter
        let library = RhythmCell.library(for: meter).filter { $0.requires.isSubset(of: features) }
        let beat = meter.beatTicks

        var events: [RhythmEvent] = []
        var groupId = 0

        for measure in 0..<measures {
            var pos = 0
            // Irregulares: los límites de los grupos (3+2, 2+2+3) no se cruzan.
            let groupEnds: [Int] = meter.groups.map { groups in
                groups.indices.map { groups[0...$0].reduce(0, +) }
            } ?? [meter.measureTicks]
            while pos < meter.measureTicks {
                let limit = groupEnds.first { $0 > pos } ?? meter.measureTicks
                let fits = library.filter { cell in
                    guard pos + cell.ticks <= limit else { return false }
                    if meter.isIrregular { return pos + cell.ticks == limit || cell.ticks == 48 }
                    if meter.measureTicks % 96 == 0 && cell.ticks == 2 * beat { return pos % (2 * beat) == 0 }
                    return true
                }
                let pool = fits.flatMap { Array(repeating: $0, count: $0.hasRest ? 1 : 2) }
                let filler = limit - pos >= 48 ? CellItem(value: .quarter) : CellItem(value: limit - pos >= 24 ? .eighth : .sixteenth)
                let cell = pool.randomElement() ?? RhythmCell(items: [filler], requires: [])

                var run: [Int] = []
                func flushBeams() {
                    if run.count >= 2 {
                        for i in run { events[i].beamGroup = groupId }
                        groupId += 1
                    }
                    run = []
                }
                let tuplet: Int? = cell.items.first?.triplet == true ? groupId : nil
                if tuplet != nil { groupId += 1 }

                var tick = pos
                for (k, item) in cell.items.enumerated() {
                    events.append(RhythmEvent(tick: measure * meter.measureTicks + tick, item: item,
                                              measure: measure, cellStart: k == 0, tupletGroup: tuplet))
                    if !item.rest && item.value.beams > 0 {
                        run.append(events.count - 1)
                    } else {
                        flushBeams()
                    }
                    tick += item.ticks
                }
                flushBeams()
                pos += cell.ticks
            }
        }

        // Silencios bien escritos: compás vacío = redonda; sin silencio de blanca en 3/4 ni en los tiempos 2–3.
        events = Self.normalizeRests(events, meter: meter)

        // Alturas: notas del acorde en los tiempos, pasos entre ellos, dentro de la posición de la mano,
        // y cierre en la tónica.
        assignMelody(&events, clef: clef, key: key, plan: plan, meter: meter, range: range)

        // Ligaduras de prolongación: solo donde una figura sola no sirve (cruzando la barra o la mitad del 4/4).
        if features.contains(.ties) {
            var count = 0
            for i in events.indices.dropLast() where count < 2 {
                let a = events[i], b = events[i + 1]
                let center = meter.measureTicks % 96 == 0 && b.tick % meter.measureTicks == meter.measureTicks / 2
                guard a.notes.count == 1, b.notes.count == 1, b.cellStart, !a.tiedFromPrevious,
                      a.measure != b.measure || center,
                      Double.random(in: 0..<1) < 0.5 else { continue }
                events[i].tiedToNext = true
                events[i + 1].tiedFromPrevious = true
                events[i + 1].notes = a.notes
                count += 1
            }
        }

        // Ligaduras de expresión: 2–4 notas sueltas seguidas, sin silencios ni ligaduras de prolongación.
        var slurs: [ClosedRange<Int>] = []
        if features.contains(.slurs) {
            for measure in 0..<measures {
                let indices = events.indices.filter { events[$0].measure == measure }
                guard let first = indices.first, let last = indices.last else { continue }
                for _ in 0..<20 {
                    let length = Int.random(in: 2...4)
                    let start = Int.random(in: first...last)
                    let end = start + length - 1
                    guard end <= last else { continue }
                    let ok = (start...end).allSatisfy {
                        events[$0].notes.count == 1 && !events[$0].tiedToNext && !events[$0].tiedFromPrevious
                    }
                    if ok { slurs.append(start...end); break }
                }
            }
        }

        return Voice(clef: clef, events: events, slurs: slurs)
    }

    /// Manos alternadas: el mismo ritmo, y cada célula (1 o 2 seguidas) la toca una sola mano;
    /// la otra calla con silencios bien escritos.
    private func alternateHands(features: Set<RhythmFeature>, key: KeySignature, measures: Int,
                                plan: HarmonyPlan) -> [Voice] {
        let meter = settings.meter
        let melody = voice(.treble, features: features.subtracting([.slurs, .ties]), key: key,
                           measures: measures, plan: plan)
        var low = melody.events
        assignMelody(&low, clef: .bass, key: key, plan: plan, meter: meter, range: nil)

        var cells: [[Int]] = []
        for i in melody.events.indices {
            if melody.events[i].cellStart || cells.isEmpty { cells.append([i]) } else { cells[cells.count - 1].append(i) }
        }
        var hands: [Bool] = [] // true = derecha
        var right = Bool.random()
        while hands.count < cells.count {
            hands += Array(repeating: right, count: min(Int.random(in: 1...2), cells.count - hands.count))
            right.toggle()
        }
        if hands.count > 1 && Set(hands).count == 1 { hands[hands.count - 1].toggle() }

        var rh: [RhythmEvent] = []
        var lh: [RhythmEvent] = []
        for (c, members) in cells.enumerated() {
            for i in members {
                let up = melody.events[i]
                let silent = RhythmEvent(tick: up.tick,
                                         item: CellItem(value: up.item.value, dotted: up.item.dotted,
                                                        triplet: up.item.triplet, rest: true),
                                         measure: up.measure, cellStart: up.cellStart, tupletGroup: up.tupletGroup)
                rh.append(hands[c] ? up : silent)
                lh.append(hands[c] ? silent : low[i])
            }
        }
        return [Voice(clef: .treble, events: Self.normalizeRests(rh, meter: meter), slurs: []),
                Voice(clef: .bass, events: Self.normalizeRests(lh, meter: meter), slurs: [])]
    }

    /// Junta silencios seguidos y los escribe según las reglas de grabado (ABRSM):
    /// compás vacío = silencio de redonda; silencio de blanca solo en la mitad de 4/4, 2/2 o 3/2 (nunca en 3/4
    /// ni sobre los tiempos 2–3); en compases simples, sin silencios con puntillo; en compuestos, ♩. por pulso.
    static func normalizeRests(_ events: [RhythmEvent], meter: Meter) -> [RhythmEvent] {
        let m = meter.measureTicks
        var result: [RhythmEvent] = []
        var span: (start: Int, end: Int)?
        func flush() {
            guard let s = span else { return }
            span = nil
            result += restEvents(from: s.start, to: s.end, meter: meter)
        }
        for e in events {
            guard e.isRest && !e.item.triplet else {
                flush()
                result.append(e)
                continue
            }
            let length = e.item.value == .whole ? m - e.tick % m : e.item.ticks
            if let s = span, s.end == e.tick, s.start / m == e.tick / m {
                span = (s.start, e.tick + length)
            } else {
                flush()
                span = (e.tick, e.tick + length)
            }
        }
        flush()
        return result
    }

    private static func restEvents(from start: Int, to end: Int, meter: Meter) -> [RhythmEvent] {
        let m = meter.measureTicks
        let measure = start / m
        if start % m == 0 && end - start >= m {
            return [RhythmEvent(tick: start, item: CellItem(value: .whole, rest: true), measure: measure, cellStart: true)]
        }
        var out: [RhythmEvent] = []
        var t = start
        while t < end {
            let p = t % m
            let left = end - t
            let item: CellItem
            if meter.isCompound && p % 72 == 0 && left >= 72 {
                item = CellItem(value: .quarter, dotted: true, rest: true)
            } else if !meter.isCompound && !meter.isIrregular && m % 96 == 0 && p % 96 == 0 && left >= 96 {
                item = CellItem(value: .half, rest: true)
            } else if p % 48 == 0 && left >= 48 && (!meter.isCompound || p % 72 + 48 <= 72) {
                item = CellItem(value: .quarter, rest: true)
            } else if p % 24 == 0 && left >= 24 {
                item = CellItem(value: .eighth, rest: true)
            } else {
                item = CellItem(value: .sixteenth, rest: true)
            }
            out.append(RhythmEvent(tick: t, item: item, measure: measure, cellStart: true))
            t += item.ticks
        }
        return out
    }
}
