import Foundation

/// Llave tonal (estilo Bastien): al estrenar tonalidad se tocan su escala y sus acordes, paso a paso,
/// a tu ritmo y con el nombre dentro de cada nota. Cada paso es un ejercicio fijo.
enum KeyLessons {
    struct Step {
        let caption: String
        let exercise: RhythmExercise
    }

    static func steps(for level: Level) -> [Step] {
        var steps: [Step] = []
        for (k, key) in level.tonalities.enumerated() {
            for drill in level.drills {
                // La cromática y los tipos de cadencia, una sola vez.
                if (drill == .chromatic || drill == .cadenceTypes) && k > 0 { continue }
                steps += make(drill, key)
            }
        }
        return steps
    }

    // MARK: - Pasos

    private static func make(_ drill: KeyDrill, _ key: KeySignature) -> [Step] {
        let t = key.tonicLetter
        // Mano derecha desde la tónica de la 4.ª octava; izquierda una octava abajo (o dos si queda alta).
        let rh = 28 + t
        let lh = t >= 4 ? 14 + t : 21 + t
        let name = key.name
        func notes(_ degrees: [Int], from root: Int) -> [[Note]] { degrees.map { [key.note(root + $0)] } }
        func chords(_ shapes: [[Int]], from root: Int) -> [[Note]] { shapes.map { $0.map { key.note(root + $0) } } }
        let five = [0, 1, 2, 3, 4, 3, 2, 1, 0]
        let eight = [0, 1, 2, 3, 4, 5, 6, 7, 6, 5, 4, 3, 2, 1, 0]
        let I = [0, 2, 4], IV = [0, 3, 5], V = [-1, 1, 4], V7 = [-1, 3, 4]

        switch drill {
        case .pentascale:
            return [
                Step(caption: "\(name) · cinco dedos, mano derecha",
                     exercise: exercise(key, .treble, notes(five, from: rh), .quarter)),
                Step(caption: "\(name) · cinco dedos, mano izquierda",
                     exercise: exercise(key, .bass, notes(five, from: lh), .quarter)),
            ]
        case .octaveScale, .harmonicMinor:
            guard (drill == .harmonicMinor) == key.minor else { return [] }
            let kind = key.minor ? "escala menor armónica" : "escala de una octava"
            return [
                Step(caption: "\(name) · \(kind), mano derecha (paso del pulgar)",
                     exercise: exercise(key, .treble, notes(eight, from: rh), .quarter)),
                Step(caption: "\(name) · \(kind), mano izquierda",
                     exercise: exercise(key, .bass, notes(eight, from: lh), .quarter)),
            ]
        case .melodicMinor:
            guard key.minor else { return [] }
            // Sube con el 6.º y el 7.º grados elevados; baja como la menor natural.
            let up = (0...7).map { degree -> [Note] in
                let d = rh + degree
                let letter = Letter(rawValue: d % 7)!
                let natural = key.accidental(for: letter).rawValue
                let raised = degree == 5 || degree == 6
                return [Note(diatonic: d, accidental: Accidental(rawValue: min(natural + (raised ? 1 : 0), 1)) ?? .natural)]
            }
            let down = (0...6).reversed().map { degree -> [Note] in
                let d = rh + degree
                return [Note(diatonic: d, accidental: key.accidental(for: Letter(rawValue: d % 7)!))]
            }
            return [Step(caption: "\(name) · menor melódica: sube con 6.º y 7.º elevados, baja natural",
                         exercise: exercise(key, .treble, up + down, .quarter))]
        case .tonicTriad:
            return [
                Step(caption: "\(name) · tríada de tónica: acorde y arpegio",
                     exercise: exercise(key, .treble, chords([I], from: rh) + notes([0, 2, 4, 2, 0], from: rh), .half)),
            ]
        case .arpeggio:
            return [Step(caption: "\(name) · arpegio 1-3-5-8",
                         exercise: exercise(key, .treble, notes([0, 2, 4, 7, 4, 2, 0], from: rh), .quarter))]
        case .inversions:
            return [Step(caption: "\(name) · tríada: fundamental, 1.ª y 2.ª inversión",
                         exercise: exercise(key, .treble, chords([I, [2, 4, 7], [4, 7, 9], [2, 4, 7], I], from: rh), .half))]
        case .cadence:
            return [Step(caption: "\(name) · cadencia I – IV – V7 – I",
                         exercise: exercise(key, .treble, chords([I, IV, V7, I], from: rh), .half))]
        case .dominantSeventh:
            return [Step(caption: "\(name) · enlace I – V7 – I",
                         exercise: exercise(key, .treble, chords([I, V7, I], from: rh), .half))]
        case .primaryChords:
            return [Step(caption: "\(name) · acordes primarios I – IV – V – I",
                         exercise: exercise(key, .treble, chords([I, IV, V, I], from: rh), .half))]
        case .chromatic:
            let c = KeySignature(fifths: 0)
            let upNames: [(Int, Accidental)] = [(0, .natural), (0, .sharp), (1, .natural), (1, .sharp), (2, .natural),
                                                (3, .natural), (3, .sharp), (4, .natural), (4, .sharp), (5, .natural),
                                                (5, .sharp), (6, .natural), (7, .natural)]
            let downNames: [(Int, Accidental)] = [(6, .natural), (6, .flat), (5, .natural), (5, .flat), (4, .natural),
                                                  (4, .flat), (3, .natural), (2, .natural), (2, .flat), (1, .natural),
                                                  (1, .flat), (0, .natural)]
            let list = (upNames + downNames).map { [Note(diatonic: 28 + $0.0, accidental: $0.1)] }
            return [Step(caption: "Escala cromática desde Do4: sube con sostenidos, baja con bemoles",
                         exercise: exercise(c, .treble, list, .quarter))]
        case .cadenceTypes:
            return [
                Step(caption: "\(name) · cadencia perfecta (V – I)", exercise: exercise(key, .treble, chords([V, I], from: rh), .half)),
                Step(caption: "\(name) · cadencia plagal (IV – I)", exercise: exercise(key, .treble, chords([IV, I], from: rh), .half)),
                Step(caption: "\(name) · cadencia imperfecta (I – V)", exercise: exercise(key, .treble, chords([I, V], from: rh), .half)),
            ]
        }
    }

    // MARK: - Partitura

    /// Notas (o acordes) seguidas en 4/4 con la misma figura; la última llena lo que queda del compás.
    private static func exercise(_ key: KeySignature, _ clef: Clef, _ items: [[Note]], _ value: NoteValue) -> RhythmExercise {
        let meter = Meter.fourFour
        let m = meter.measureTicks
        var events: [RhythmEvent] = []
        var tick = 0
        for (i, notes) in items.enumerated() {
            var item = CellItem(value: value)
            if i == items.count - 1 {
                let left = m - tick % m
                item = switch left {
                case 192: CellItem(value: .whole)
                case 144: CellItem(value: .half, dotted: true)
                case 96: CellItem(value: .half)
                default: CellItem(value: .quarter)
                }
            }
            var event = RhythmEvent(tick: tick, item: item, measure: tick / m, cellStart: true)
            event.notes = notes.sorted { $0.diatonic < $1.diatonic }
            events.append(event)
            tick += item.ticks
        }
        let measures = max(1, (tick + m - 1) / m)
        return RhythmExercise(key: key, meter: meter, measures: measures,
                              voices: [Voice(clef: clef, events: events, slurs: [])])
    }
}
