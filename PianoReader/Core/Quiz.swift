import Foundation

/// Una tarjeta de teoría (estilo ABRSM *Discovering Music Theory* / *Music in Context*).
struct QuizQuestion: Identifiable {
    let id = UUID()
    let prompt: String
    /// Partitura que acompaña la pregunta (nil = solo texto).
    var staff: RhythmExercise? = nil
    let options: [String]
    let answer: Int
    var explanation: String = ""
}

/// Banco de preguntas por grado. Cada sesión mezcla las del grado (la mitad) con las de grados anteriores.
enum QuizBank {
    static func questions(grade: Int, count: Int, naming: NamingStyle) -> [QuizQuestion] {
        var list: [QuizQuestion] = []
        var attempts = 0
        while list.count < count && attempts < count * 20 {
            attempts += 1
            let g = Double.random(in: 0..<1) < 0.5 ? grade : Int.random(in: 1...max(grade, 1))
            guard let q = make(grade: g, naming: naming), !list.contains(where: { $0.prompt == q.prompt && $0.staff == nil }) else { continue }
            list.append(q)
        }
        return list
    }

    private static func make(grade: Int, naming: NamingStyle) -> QuizQuestion? {
        let generators: [(NamingStyle) -> QuizQuestion?] = switch grade {
        case 1: [noteName(clef: .treble, ledger: false), noteName(clef: .bass, ledger: false), toneOrSemitone,
                 accidentalRule, tieOrSlur, terms(Self.termsG1)]
        case 2: [keySignature(range: -1...1, minor: false), scaleDegree(range: -1...1), intervalNumber,
                 tonicTriad(range: -1...1), beatsInMeter]
        case 3: [noteName(clef: .treble, ledger: true), noteName(clef: .bass, ledger: true), sharedPitch]
        case 4: [relativeMinor, raisedSeventh, keySignature(range: -3...3, minor: true), terms(Self.termsG2)]
        case 5: [meterQuestion, rewriteMeter]
        case 6: [intervalQuality, degreeName, melodicMinor, keySignature(range: -4...4, minor: true)]
        case 7: [enharmonic, ornament, primaryChord, keySignature(range: -6...6, minor: true)]
        default: [inversion, cadence, keySignature(range: -7...7, minor: true)]
        }
        return generators.randomElement()?(naming)
    }

    // MARK: - Ayudas

    private static func shuffled(_ correct: String, _ wrong: [String], count: Int = 4) -> (options: [String], answer: Int) {
        var options = Array(Set(wrong.filter { $0 != correct })).shuffled().prefix(count - 1).map { $0 }
        options.append(correct)
        options.shuffle()
        return (options, options.firstIndex(of: correct) ?? 0)
    }

    private static func question(_ prompt: String, staff: RhythmExercise? = nil, correct: String, wrong: [String],
                                 explanation: String = "") -> QuizQuestion {
        let (options, answer) = shuffled(correct, wrong)
        return QuizQuestion(prompt: prompt, staff: staff, options: options, answer: answer, explanation: explanation)
    }

    /// Partitura de una nota, dos (intervalo) o un acorde, en redondas.
    static func staff(_ clef: Clef, key: KeySignature = KeySignature(fifths: 0), notes: [[Note]]) -> RhythmExercise {
        let events: [RhythmEvent] = notes.isEmpty
            ? [RhythmEvent(tick: 0, item: CellItem(value: .whole, rest: true), measure: 0, cellStart: true)]
            : notes.enumerated().map { i, chord in
                var e = RhythmEvent(tick: i * 192, item: CellItem(value: .whole), measure: i, cellStart: true)
                e.notes = chord
                return e
            }
        return RhythmExercise(key: key, meter: .fourFour, measures: max(notes.count, 1),
                              voices: [Voice(clef: clef, events: events, slurs: [])])
    }

    private static func name(_ note: Note, _ naming: NamingStyle, octave: Bool = false) -> String {
        note.name(naming, octave: octave)
    }

    // MARK: - Grado 1

    private static func noteName(clef: Clef, ledger: Bool) -> (NamingStyle) -> QuizQuestion? {
        { naming in
            let range = ledger ? clef.range(ledgerLines: true) : (clef == .treble ? 28...39 : 17...29)
            let note = Note(diatonic: Int.random(in: range))
            let correct = name(note, naming, octave: ledger)
            let wrong = (1...6).map { name(Note(diatonic: note.diatonic + [-2, -1, 1, 2, 7, -7][$0 - 1]), naming, octave: ledger) }
            return question("¿Qué nota es?", staff: staff(clef, notes: [[note]]), correct: correct, wrong: wrong,
                            explanation: "Clave de \(clef == .treble ? "sol" : "fa"): \(correct).")
        }
    }

    private static func toneOrSemitone(_ naming: NamingStyle) -> QuizQuestion? {
        let pairs: [(Int, Accidental, Int, Accidental, Bool)] = [
            (0, .natural, 1, .natural, false), (1, .natural, 2, .natural, false), (2, .natural, 3, .natural, true),
            (3, .natural, 4, .natural, false), (4, .natural, 5, .natural, false), (5, .natural, 6, .natural, false),
            (6, .natural, 7, .natural, true), (0, .natural, 0, .sharp, true), (3, .natural, 3, .sharp, true),
        ]
        let p = pairs.randomElement()!
        let a = Note(diatonic: 28 + p.0, accidental: p.1), b = Note(diatonic: 28 + p.2, accidental: p.3)
        return QuizQuestion(prompt: "¿\(name(a, naming)) – \(name(b, naming)) es un tono o un semitono?",
                            staff: staff(.treble, notes: [[a], [b]]), options: ["Tono", "Semitono"], answer: p.4 ? 1 : 0,
                            explanation: "Escala mayor: T-T-S-T-T-T-S. Mi–Fa y Si–Do son semitonos.")
    }

    private static func accidentalRule(_ naming: NamingStyle) -> QuizQuestion? {
        [
            question("Una alteración accidental (♯ ♭ ♮) dura…", correct: "Hasta la barra de compás",
                     wrong: ["Solo esa nota", "Toda la obra", "Hasta el final de la línea"],
                     explanation: "Afecta a esa línea o espacio hasta la barra."),
            question("Un ♯ en Fa4, ¿afecta al Fa5 del mismo compás?", correct: "No, solo a esa línea o espacio",
                     wrong: ["Sí, a todos los Fa", "Sí, hasta el final de la obra"],
                     explanation: "La alteración no pasa a otra octava."),
        ].randomElement()
    }

    private static func tieOrSlur(_ naming: NamingStyle) -> QuizQuestion? {
        [
            question("Una ligadura que une dos notas de la misma altura es de…", correct: "Prolongación (se suman)",
                     wrong: ["Expresión (legato)", "Articulación (staccato)"],
                     explanation: "La segunda nota no se vuelve a tocar."),
            question("Una ligadura sobre notas distintas indica…", correct: "Tocarlas ligadas (legato)",
                     wrong: ["Sumar sus duraciones", "Tocarlas cortas"],
                     explanation: "Es una ligadura de expresión."),
        ].randomElement()
    }

    static let termsG1: [(String, String)] = [
        ("p", "Suave (piano)"), ("f", "Fuerte (forte)"), ("mf", "Medio fuerte"), ("mp", "Medio suave"),
        ("cresc.", "Aumentando el volumen"), ("dim.", "Disminuyendo el volumen"), ("legato", "Ligado"),
        ("staccato", "Corto, separado"), ("andante", "Al paso"), ("allegro", "Rápido y alegre"),
    ]
    static let termsG2: [(String, String)] = [
        ("fp", "Fuerte y en seguida suave"), ("> (acento)", "Con acento"), ("– (tenuto)", "Mantenida todo su valor"),
        ("staccatissimo", "Muy corto"), ("8va", "Una octava más aguda"), ("ritenuto", "Retenido, más lento de golpe"),
        ("vivace", "Vivo"), ("lento", "Lento"), ("grave", "Muy lento y solemne"), ("alla marcia", "Como una marcha"),
        ("ma non troppo", "Pero no demasiado"), ("con moto", "Con movimiento"), ("molto", "Mucho"),
    ]

    private static func terms(_ list: [(String, String)]) -> (NamingStyle) -> QuizQuestion? {
        { _ in
            let pick = list.randomElement()!
            return question("¿Qué significa «\(pick.0)»?", correct: pick.1, wrong: list.map(\.1))
        }
    }

    // MARK: - Grado 2

    private static func keySignature(range: ClosedRange<Int>, minor: Bool) -> (NamingStyle) -> QuizQuestion? {
        { _ in
            let fifths = Int.random(in: range)
            let isMinor = minor && Bool.random() && KeySignature.minorFifths.contains(fifths)
            let key = KeySignature(fifths: fifths, minor: isMinor)
            let wrong = range.flatMap { f -> [String] in
                let major = KeySignature(fifths: f).name
                return minor && KeySignature.minorFifths.contains(f) ? [major, KeySignature(fifths: f, minor: true).name] : [major]
            }
            // Para la menor se muestra la sensible (♯ o ♮) en la tónica para distinguirla de la relativa mayor.
            let notes: [[Note]] = isMinor ? [[key.note(28 + key.tonicLetter)], [key.note(28 + key.tonicLetter - 1)]] : []
            return question(isMinor ? "Armadura y sensible: ¿qué tonalidad es?" : "¿Qué tonalidad mayor tiene esta armadura?",
                            staff: staff(.treble, key: key, notes: notes), correct: key.name,
                            wrong: wrong + (isMinor ? [KeySignature(fifths: fifths).name] : []),
                            explanation: "\(key.signLabel.capitalized): \(KeySignature(fifths: fifths).name) o \(KeySignature(fifths: fifths, minor: true).name).")
        }
    }

    private static func scaleDegree(range: ClosedRange<Int>) -> (NamingStyle) -> QuizQuestion? {
        { naming in
            let key = KeySignature(fifths: Int.random(in: range))
            let degree = Int.random(in: 2...8)
            let note = key.note(28 + key.tonicLetter + degree - 1)
            let wrong = (0..<7).map { name(key.note(28 + $0), naming) }
            return question("En \(key.name), ¿cuál es el \(degree).º grado?", correct: name(note, naming), wrong: wrong)
        }
    }

    private static let intervalNames = ["Unísono", "2.ª", "3.ª", "4.ª", "5.ª", "6.ª", "7.ª", "8.ª"]

    private static func intervalNumber(_ naming: NamingStyle) -> QuizQuestion? {
        let key = KeySignature(fifths: Int.random(in: -1...1))
        let tonic = 28 + key.tonicLetter
        let size = Int.random(in: 1...7)
        return question("¿Qué intervalo hay sobre la tónica?",
                        staff: staff(.treble, key: key, notes: [[key.note(tonic)], [key.note(tonic + size)]]),
                        correct: intervalNames[size], wrong: Array(intervalNames[1...]),
                        explanation: "Se cuentan las dos notas: de la tónica a la otra son \(size + 1) notas.")
    }

    private static func tonicTriad(range: ClosedRange<Int>) -> (NamingStyle) -> QuizQuestion? {
        { naming in
            let key = KeySignature(fifths: Int.random(in: range))
            let t = 28 + key.tonicLetter
            func triad(_ root: Int) -> String { [0, 2, 4].map { name(key.note(root + $0), naming) }.joined(separator: "–") }
            return question("¿Cuál es la tríada de tónica de \(key.name)?", correct: triad(t),
                            wrong: [triad(t + 1), triad(t + 3), triad(t + 4), triad(t - 1)])
        }
    }

    private static func beatsInMeter(_ naming: NamingStyle) -> QuizQuestion? {
        let meter = [Meter.twoFour, .threeFour, .fourFour].randomElement()!
        return question("¿Cuántas negras caben en un compás de \(meter.rawValue)?", correct: meter.numerator,
                        wrong: ["1", "2", "3", "4", "6"])
    }

    // MARK: - Grado 3

    private static func sharedPitch(_ naming: NamingStyle) -> QuizQuestion? {
        // Zona compartida G3–F4: la misma altura escrita en las dos claves.
        let note = Note(diatonic: Int.random(in: 25...31))
        let clef: Clef = Bool.random() ? .treble : .bass
        let wrong = [-7, 7, -1, 1, 2].map { name(Note(diatonic: note.diatonic + $0), naming, octave: true) }
        return question("Zona central (G3–F4): ¿qué nota es, con su octava?", staff: staff(clef, notes: [[note]]),
                        correct: name(note, naming, octave: true), wrong: wrong,
                        explanation: "C4 es el Do central: línea adicional de abajo en sol y de arriba en fa.")
    }

    // MARK: - Grado 4

    private static func relativeMinor(_ naming: NamingStyle) -> QuizQuestion? {
        let fifths = Int.random(in: -3...3)
        let major = KeySignature(fifths: fifths), minor = KeySignature(fifths: fifths, minor: true)
        let wrong = (-3...3).map { KeySignature(fifths: $0, minor: true).name }
        return question("¿Cuál es la relativa menor de \(major.name)?", correct: minor.name, wrong: wrong,
                        explanation: "Está en el 6.º grado (3 semitonos abajo) y comparte armadura.")
    }

    private static func raisedSeventh(_ naming: NamingStyle) -> QuizQuestion? {
        let key = KeySignature(fifths: [0, 1, -1].randomElement()!, minor: true)
        let leading = key.note(28 + key.tonicLetter + 6)
        let wrong = (0..<7).map { name(key.note(28 + $0), naming) } + [name(Note(diatonic: leading.diatonic), naming)]
        return question("En \(key.name) armónica, ¿qué nota se eleva (sensible)?", correct: name(leading, naming),
                        wrong: wrong, explanation: "Se eleva el 7.º grado un semitono.")
    }

    // MARK: - Grado 5

    private static func meterQuestion(_ naming: NamingStyle) -> QuizQuestion? {
        [
            question("¿Cuál es un compás compuesto?", correct: "6/8", wrong: ["3/4", "2/2", "3/8", "4/4"],
                     explanation: "6/8: dos pulsos de negra con puntillo."),
            question("En 2/2 (¢), ¿qué figura vale un pulso?", correct: "Blanca", wrong: ["Negra", "Corchea", "Redonda"]),
            question("¿Cuántas corcheas hay en un compás de 6/8?", correct: "6", wrong: ["3", "4", "8", "12"]),
            question("¿Qué silencio llena un compás vacío de 3/4?", correct: "Silencio de redonda",
                     wrong: ["Silencio de blanca con puntillo", "Tres silencios de negra", "Silencio de blanca"],
                     explanation: "Un compás entero en silencio se escribe con silencio de redonda."),
            question("Un tresillo de corcheas dura lo mismo que…", correct: "Una negra",
                     wrong: ["Una corchea", "Una blanca", "Tres negras"]),
            question("En 3/4, dos tiempos de silencio se escriben…", correct: "Con dos silencios de negra",
                     wrong: ["Con un silencio de blanca", "Con un silencio de negra con puntillo"]),
            question("En 3/2, ¿cuántas blancas caben en un compás?", correct: "3", wrong: ["2", "4", "6"]),
        ].randomElement()
    }

    private static func rewriteMeter(_ naming: NamingStyle) -> QuizQuestion? {
        [
            question("Si duplicas todas las figuras de un ritmo en 3/8, ¿en qué compás queda?", correct: "3/4",
                     wrong: ["6/8", "3/2", "6/4"]),
            question("Si reduces a la mitad todas las figuras de un ritmo en 2/2, ¿en qué compás queda?", correct: "2/4",
                     wrong: ["4/4", "2/8", "4/8"]),
            question("¿Qué compás equivale a 4/4 con el pulso de blanca?", correct: "2/2", wrong: ["4/2", "2/4", "3/2"]),
        ].randomElement()
    }

    // MARK: - Grado 6

    private static func intervalQuality(_ naming: NamingStyle) -> QuizQuestion? {
        let qualities: [(Int, Int, String)] = [
            (1, 1, "2.ª menor"), (1, 2, "2.ª mayor"), (2, 3, "3.ª menor"), (2, 4, "3.ª mayor"), (3, 5, "4.ª justa"),
            (4, 7, "5.ª justa"), (5, 8, "6.ª menor"), (5, 9, "6.ª mayor"), (6, 10, "7.ª menor"), (6, 11, "7.ª mayor"),
            (7, 12, "8.ª justa"),
        ]
        let base = Note(diatonic: 28 + Int.random(in: 0...6))
        let options = qualities.filter { q in
            let target = base.midi + q.1
            let d = base.diatonic + q.0
            let natural = Note(diatonic: d).midi
            return abs(target - natural) <= 1
        }
        guard let pick = options.randomElement() else { return nil }
        let d = base.diatonic + pick.0
        let acc = Accidental(rawValue: base.midi + pick.1 - Note(diatonic: d).midi) ?? .natural
        let top = Note(diatonic: d, accidental: acc)
        return question("¿Qué intervalo es (número y especie)?", staff: staff(.treble, notes: [[base], [top]]),
                        correct: pick.2, wrong: qualities.map(\.2),
                        explanation: "\(pick.1) semitonos.")
    }

    private static func degreeName(_ naming: NamingStyle) -> QuizQuestion? {
        let names = ["Tónica", "Supertónica", "Mediante", "Subdominante", "Dominante", "Submediante", "Sensible"]
        let i = Int.random(in: 0..<7)
        return question("¿Cómo se llama el \(i + 1).º grado de la escala?", correct: names[i], wrong: names)
    }

    private static func melodicMinor(_ naming: NamingStyle) -> QuizQuestion? {
        let key = KeySignature(fifths: [0, 1, -1].randomElement()!, minor: true)
        let t = 28 + key.tonicLetter
        func raised(_ d: Int) -> String {
            let letter = Letter(rawValue: d % 7)!
            let acc = Accidental(rawValue: min(key.accidental(for: letter).rawValue + 1, 1)) ?? .natural
            return name(Note(diatonic: d, accidental: acc), naming)
        }
        let correct = "\(raised(t + 5)) y \(raised(t + 6))"
        return question("En \(key.name) melódica ascendente, ¿qué notas se elevan?", correct: correct,
                        wrong: ["Solo \(raised(t + 6))", "\(raised(t + 2)) y \(raised(t + 6))", "Ninguna"],
                        explanation: "Sube con el 6.º y 7.º elevados y baja como la menor natural.")
    }

    // MARK: - Grado 7

    private static func enharmonic(_ naming: NamingStyle) -> QuizQuestion? {
        let pairs: [(Note, Note)] = [
            (Note(diatonic: 31, accidental: .sharp), Note(diatonic: 32, accidental: .flat)),
            (Note(diatonic: 28, accidental: .sharp), Note(diatonic: 29, accidental: .flat)),
            (Note(diatonic: 32, accidental: .sharp), Note(diatonic: 33, accidental: .flat)),
            (Note(diatonic: 29, accidental: .sharp), Note(diatonic: 30, accidental: .flat)),
            (Note(diatonic: 33, accidental: .sharp), Note(diatonic: 34, accidental: .flat)),
            (Note(diatonic: 30), Note(diatonic: 31, accidental: .flat)),
            (Note(diatonic: 34), Note(diatonic: 35, accidental: .flat)),
        ]
        let p = pairs.randomElement()!
        let wrong = pairs.map { name($0.1, naming) } + [name(Note(diatonic: p.0.diatonic + 2), naming)]
        return question("¿Cuál es el equivalente enarmónico de \(name(p.0, naming))?", correct: name(p.1, naming),
                        wrong: wrong, explanation: "Suenan igual (la misma tecla) y se escriben distinto.")
    }

    private static func ornament(_ naming: NamingStyle) -> QuizQuestion? {
        let list = [("tr", "Trino"), ("𝆗 (mordente)", "Mordente"), ("~ (grupeto)", "Grupeto"),
                    ("nota pequeña sin tachar", "Apoyatura"), ("nota pequeña tachada", "Acciaccatura"),
                    ("𝄪", "Doble sostenido"), ("𝄫", "Doble bemol")]
        let pick = list.randomElement()!
        return question("¿Qué es «\(pick.0)»?", correct: pick.1, wrong: list.map(\.1))
    }

    private static func primaryChord(_ naming: NamingStyle) -> QuizQuestion? {
        let key = KeySignature(fifths: Int.random(in: -5...5))
        let degrees = [(0, "I"), (3, "IV"), (4, "V")]
        let pick = degrees.randomElement()!
        let t = 28 + key.tonicLetter
        func triad(_ root: Int) -> String { [0, 2, 4].map { name(key.note(root + $0), naming) }.joined(separator: "–") }
        return question("¿Cuál es el acorde \(pick.1) de \(key.name)?", correct: triad(t + pick.0),
                        wrong: degrees.map { triad(t + $0.0) } + [triad(t + 1), triad(t + 5)])
    }

    // MARK: - Grado 8

    private static func inversion(_ naming: NamingStyle) -> QuizQuestion? {
        let key = KeySignature(fifths: Int.random(in: -3...3))
        let t = 28 + key.tonicLetter
        let shapes = [([0, 2, 4], "Estado fundamental (a)"), ([2, 4, 7], "1.ª inversión (b)"), ([4, 7, 9], "2.ª inversión (c)")]
        let pick = shapes.randomElement()!
        return question("Acorde de tónica de \(key.name): ¿en qué estado está?",
                        staff: staff(.treble, key: key, notes: [pick.0.map { key.note(t + $0) }]),
                        correct: pick.1, wrong: shapes.map(\.1),
                        explanation: "Mira qué nota queda en el bajo: fundamental, tercera o quinta.")
    }

    private static func cadence(_ naming: NamingStyle) -> QuizQuestion? {
        let list = [("V – I", "Perfecta"), ("IV – I", "Plagal"), ("I – V (termina en la dominante)", "Imperfecta")]
        let pick = list.randomElement()!
        return question("La cadencia \(pick.0) se llama…", correct: pick.1, wrong: list.map(\.1) + ["Rota"])
    }
}
