import Foundation

/// Tipos de lección del camino.
enum NodeKind: String, Codable {
    /// Ritmo: una línea sin alturas; cualquier tecla (o el botón de la pantalla) vale.
    case rhythm
    /// Llave tonal (estilo Bastien): escala y acordes de una tonalidad nueva, guiado y sin prisa.
    case key
    /// Teoría en contexto (estilo ABRSM): tarjetas de preguntas, sin piano.
    case quiz
    /// Lectura guiada al piano: ejercicios generados.
    case reading
    /// Examen de grado: teoría rápida + primera vista + obra.
    case exam

    var letter: String {
        switch self {
        case .rhythm: "R"
        case .key: "T"
        case .quiz: "Q"
        case .reading: "L"
        case .exam: "E"
        }
    }

    var name: String {
        switch self {
        case .rhythm: "Ritmo"
        case .key: "Llave tonal"
        case .quiz: "Teoría"
        case .reading: "Lectura"
        case .exam: "Examen"
        }
    }

    var icon: String {
        switch self {
        case .rhythm: "metronome"
        case .key: "key.fill"
        case .quiz: "questionmark.circle"
        case .reading: "music.note"
        case .exam: "graduationcap.fill"
        }
    }

    /// Base del número interno: L1 = 1, R1 = 101, T1 = 201, Q1 = 301, E1 = 401.
    var base: Int {
        switch self {
        case .reading: 0
        case .rhythm: 100
        case .key: 200
        case .quiz: 300
        case .exam: 400
        }
    }

    /// Se puede hacer sin piano (botón de la pantalla o tocar la pantalla).
    var worksWithoutPiano: Bool { self == .rhythm || self == .quiz }
}

/// Grado del camino (1–8).
struct Grade: Identifiable {
    let number: Int
    let name: String
    /// Tonalidades activas al teclado.
    let keys: String
    /// Lecciones en orden.
    let nodes: [Int]
    var id: Int { number }
    var title: String { "Grado \(number) · \(name)" }
}

/// Contenido de una llave tonal: qué escalas y acordes se tocan.
enum KeyDrill: Hashable {
    case pentascale, octaveScale, harmonicMinor, melodicMinor, tonicTriad, cadence, dominantSeventh,
         arpeggio, inversions, primaryChords, chromatic, cadenceTypes
}

/// Una lección (nodo) del camino. El número interno identifica el tipo: ver `NodeKind.base`.
struct Level: Identifiable {
    let number: Int
    let kind: NodeKind
    let grade: Int
    let title: String

    // Lectura y ritmo
    var clef: ClefChoice = .treble
    var handsAlternate = false
    var simpleAccompaniment = false
    var motion: HandMotion = .fixed
    var measures = 1
    var majors: Set<Int> = [0]
    var minors: Set<Int> = []
    var kinds: Set<ExerciseKind> = [.single]
    var features: Set<RhythmFeature> = [.long]
    var meters: Set<Meter> = [.fourFour]
    var ledgerLines = false
    var accidentals = false
    /// nil (y sin rango) = sin metrónomo, a tu ritmo.
    var bpm: Int? = nil
    var bpmRange: ClosedRange<Int>? = nil
    var compoundBpmRange: ClosedRange<Int>? = nil
    var repeatOnFail = true
    /// Segundos para mirar cada ejercicio nuevo antes de tocar.
    var scan = 0
    var clefOverlap = false
    /// Nombre dentro de la nota en los primeros N ejercicios.
    var namesFirst = 0
    /// Lo del documento que la app todavía no evalúa ni muestra (se avisa en la lección).
    var pending: [String] = []

    // Llave tonal
    var tonalities: [KeySignature] = []
    var drills: [KeyDrill] = []

    // Examen: obra de repertorio
    var piece: Int? = nil

    init(_ kind: NodeKind, _ n: Int, grade: Int, _ title: String, _ setup: (inout Level) -> Void = { _ in }) {
        self.kind = kind
        number = kind.base + n
        self.grade = grade
        self.title = title
        setup(&self)
    }

    var id: Int { number }
    /// "L3", "R1", "T2"…
    var code: String { "\(kind.letter)\(number - kind.base)" }
    var rhythmOnly: Bool { kind == .rhythm }
    var usesMetronome: Bool { bpm != nil || bpmRange != nil }
    var pieceData: Piece? { piece.flatMap(Piece.number) }
    var exactOctave: Bool { kind != .rhythm }
    var sessionLength: Int {
        switch kind {
        case .rhythm: 12
        case .reading: measures == 1 ? 10 : (measures >= 4 ? 8 : 12)
        default: 0
        }
    }
    var label: String { "\(code) · \(kind.name)" }
    var gradeInfo: Grade? { Self.grades.first { $0.number == grade } }
    var position: Int { (Self.ordered.firstIndex { $0.number == number } ?? 0) + 1 }

    static func label(_ number: Int) -> String { Self.number(number)?.label ?? "" }

    // MARK: - Ajustes

    func apply(to settings: inout PracticeSettings) {
        settings.level = number
        settings.grade = grade
        settings.clef = rhythmOnly ? .treble : clef
        settings.handsAlternate = handsAlternate
        settings.simpleAccompaniment = simpleAccompaniment
        settings.motion = motion
        settings.leftHandTreble = false
        settings.rhythmMeasures = measures
        settings.keyFifths = majors
        settings.minorKeys = minors
        settings.kinds = kinds
        settings.rhythmFeatures = features
        settings.meters = meters
        settings.meter = Meter.allCases.first { meters.contains($0) } ?? .fourFour
        settings.ledgerLines = ledgerLines
        settings.accidentals = accidentals
        settings.exactOctave = exactOctave
        settings.display = kind == .key ? .both : .staff
        settings.namesFirst = namesFirst
        settings.metronome = usesMetronome
        settings.bpm = bpm ?? bpmRange?.lowerBound ?? 60
        settings.bpmRange = bpmRange
        settings.compoundBpmRange = compoundBpmRange
        settings.tempoMarks = []
        settings.repeatOnFail = repeatOnFail
        settings.sessionLength = sessionLength
        settings.rhythmOnly = rhythmOnly
        settings.scanSeconds = scan
        settings.clefOverlap = clefOverlap
    }

    /// Si los ajustes siguen siendo los de la lección (el compás y el tempo salen al azar, no cuentan).
    func matches(_ settings: PracticeSettings) -> Bool {
        var copy = settings
        apply(to: &copy)
        copy.meter = settings.meter
        copy.bpm = settings.bpm
        return copy == settings
    }

    /// Ajustes para jugar la lección: los suyos sobre tus preferencias (nombres, clic).
    func settings(from base: PracticeSettings) -> PracticeSettings {
        var copy = base
        apply(to: &copy)
        return copy
    }

    // MARK: - Textos

    private var keysText: String {
        let all = majors.sorted().map { KeySignature(fifths: $0) } + minors.sorted().map { KeySignature(fifths: $0, minor: true) }
        if all.count >= 20 { return "Todas las tonalidades" }
        return all.map(\.shortName).joined(separator: ", ")
    }

    private var metersText: String {
        Meter.allCases.filter { meters.contains($0) }.map(\.rawValue).joined(separator: ", ")
    }

    private var tempoText: String {
        var parts: [String] = []
        if let bpm { parts.append("♩ = \(bpm)") }
        if let bpmRange { parts.append("\(bpmRange.lowerBound)–\(bpmRange.upperBound) BPM") }
        if let compoundBpmRange { parts.append("♩. = \(compoundBpmRange.lowerBound)–\(compoundBpmRange.upperBound)") }
        return parts.isEmpty ? "A tu ritmo (sin metrónomo)" : parts.joined(separator: " · ")
    }

    var summary: String {
        switch kind {
        case .reading: [keysText, metersText, tempoText].joined(separator: " · ")
        case .rhythm: [metersText, tempoText].joined(separator: " · ")
        case .key: tonalities.map(\.name).joined(separator: ", ")
        case .quiz: "8 tarjetas · sin piano"
        case .exam: "Teoría · primera vista · \(pieceData?.title ?? "obra")"
        }
    }

    var details: [String] {
        var lines: [String]
        switch kind {
        case .reading:
            let hands: String = switch clef {
            case .treble: "Mano derecha (clave de sol)"
            case .bass: "Mano izquierda (clave de fa)"
            case .both: handsAlternate ? "Manos alternadas (nunca a la vez)" : "Las dos manos a la vez"
            }
            let figures = ([FigureNaming.current.plural(.quarter)] + RhythmFeature.allCases.filter { features.contains($0) }.map(\.label))
                .joined(separator: ", ")
            lines = [hands, motion.detail, keysText,
                     ExerciseKind.selectable.filter { kinds.contains($0) }.map(\.label).joined(separator: ", "),
                     figures, "Compases: \(metersText)", tempoText,
                     measures == 1 ? "1 compás por ejercicio" : "\(measures) compases por ejercicio"]
            lines.append(ledgerLines ? "Con líneas adicionales" : "Sin líneas adicionales (Do central incluido)")
            if accidentals { lines.append("Alteraciones accidentales") }
            if clefOverlap { lines.append("Zona central compartida por las dos claves (G3–F4)") }
            if namesFirst > 0 { lines.append("Nombre en la nota en los primeros \(namesFirst) ejercicios") }
            if scan > 0 { lines.append("\(scan) s para mirar cada ejercicio antes de tocar") }
            lines.append(usesMetronome ? (repeatOnFail ? "Repite el compás si fallas" : "Sigue aunque falles") : "Si fallas, repites la nota")
        case .rhythm:
            let figures = ([FigureNaming.current.plural(.quarter)] + RhythmFeature.allCases.filter { features.contains($0) && $0 != .slurs }.map(\.label))
                .joined(separator: ", ")
            lines = ["Solo ritmo: cualquier tecla del piano o el botón de la pantalla",
                     figures, "Compases: \(metersText)", tempoText,
                     "Compás y tempo fijos toda la sesión",
                     repeatOnFail ? "Repite el compás si fallas" : "Sigue aunque falles"]
        case .key:
            lines = tonalities.map { "\($0.name) (\($0.signLabel))" }
            lines.append("Escalas y acordes paso a paso, con el nombre en cada nota")
            lines.append("Se completa al tocarlo todo (✔)")
        case .quiz:
            lines = ["Preguntas de teoría sobre la partitura en pantalla", "No necesita piano"]
        case .exam:
            lines = ["1. Teoría rápida: 3 preguntas (15%)",
                     "2. Primera vista: \(grade >= 7 ? 6 : 4) compases nuevos, 15 s para mirar y una sola vez (35%)",
                     "3. Obra: \(pieceData?.title ?? "—") de corrido (50%)",
                     ProgressStore.examPassText]
        }
        if kind == .reading || kind == .rhythm {
            lines.append("\(sessionLength) ejercicios · \(ProgressStore.passText)")
        }
        if !pending.isEmpty { lines.append("Próximamente: " + pending.joined(separator: ", ")) }
        return lines
    }

    // MARK: - Camino

    static let grades: [Grade] = [
        Grade(number: 1, name: "Principiante absoluto", keys: "Do M",
              nodes: [R(1), T(1), L(1), L(2), Q(1), R(2), L(3), E(1)]),
        Grade(number: 2, name: "Principiante", keys: "Sol M, Fa M, La m",
              nodes: [L(4), R(3), T(2), L(5), T(3), L(6), Q(2), E(2)]),
        Grade(number: 3, name: "Principiante avanzado", keys: "Re m, Mi m",
              nodes: [R(4), T(4), L(7), L(8), T(5), L(9), Q(3), E(3)]),
        Grade(number: 4, name: "Intermedio I", keys: "Re M, Si♭ M, La M",
              nodes: [R(5), T(6), L(10), R(6), T(7), L(11), L(12), Q(4), E(4)]),
        Grade(number: 5, name: "Intermedio II", keys: "Mi M, Mi♭ M, Sol m, Do m",
              nodes: [R(7), T(8), L(13), T(9), L(14), L(15), Q(5), E(5)]),
        Grade(number: 6, name: "Intermedio avanzado", keys: "La♭ M, Fa m, Fa♯ m, Do♯ m",
              nodes: [R(8), T(10), L(16), R(9), L(17), L(18), Q(6), E(6)]),
        Grade(number: 7, name: "Avanzado I", keys: "Si M, Re♭ M y relativas",
              nodes: [R(10), T(11), L(19), L(20), L(21), Q(7), E(7)]),
        Grade(number: 8, name: "Avanzado II", keys: "Todas (7♭ a 7♯)",
              nodes: [R(11), T(12), L(22), R(12), L(23), L(24), Q(8), E(8)]),
    ]

    private static func L(_ n: Int) -> Int { n }
    private static func R(_ n: Int) -> Int { 100 + n }
    private static func T(_ n: Int) -> Int { 200 + n }
    private static func Q(_ n: Int) -> Int { 300 + n }
    private static func E(_ n: Int) -> Int { 400 + n }

    static let all: [Level] = reading + rhythm + keys + quizzes + exams
    static let ordered: [Level] = grades.flatMap { $0.nodes.compactMap { number($0) } }

    static func number(_ n: Int) -> Level? { all.first { $0.number == n } }

    static func next(after number: Int) -> Level? {
        guard let i = ordered.firstIndex(where: { $0.number == number }), i + 1 < ordered.count else { return nil }
        return ordered[i + 1]
    }

    static func previous(before number: Int) -> Level? {
        guard let i = ordered.firstIndex(where: { $0.number == number }), i > 0 else { return nil }
        return ordered[i - 1]
    }

    /// Lecciones de un tipo dentro de un grado.
    static func nodes(_ kind: NodeKind, grade: Int) -> [Level] {
        ordered.filter { $0.kind == kind && $0.grade == grade }
    }

    // MARK: - Lectura guiada (L1–L24)

    private static let reading: [Level] = {
        let f1: Set<RhythmFeature> = [.long]
        let f3 = f1.union([.rests])
        let f5 = f3.union([.eighths, .slurs])
        let f7 = f5.union([.dotted, .ties])
        let f10 = f7.union([.sixteenths])
        let f13 = f10.union([.saltillo])
        let f14 = f13.union([.syncopation])
        let f16 = f14.union([.triplets])
        let simple = Meter.common
        let everyday: Set<Meter> = [.twoFour, .threeFour, .fourFour, .threeEight, .sixEight]
        let allKinds: Set<ExerciseKind> = [.single, .interval, .triad]

        return [
            Level(.reading, 1, grade: 1, "Mano derecha en Do") {
                $0.clef = .treble; $0.namesFirst = 5
            },
            Level(.reading, 2, grade: 1, "Mano izquierda en Do") {
                $0.clef = .bass; $0.namesFirst = 5
            },
            Level(.reading, 3, grade: 1, "Manos alternadas") {
                $0.clef = .both; $0.handsAlternate = true; $0.features = f3
                $0.meters = [.fourFour, .threeFour]; $0.bpm = 56
            },
            Level(.reading, 4, grade: 2, "Dos manos simultáneas") {
                $0.clef = .both; $0.simpleAccompaniment = true; $0.features = f3
                $0.kinds = [.single, .interval]; $0.meters = [.fourFour, .threeFour]; $0.bpm = 58
            },
            Level(.reading, 5, grade: 2, "Sol mayor y corcheas") {
                $0.clef = .both; $0.simpleAccompaniment = true; $0.majors = [1, 0]
                $0.kinds = allKinds; $0.features = f5; $0.meters = simple; $0.bpm = 60
            },
            Level(.reading, 6, grade: 2, "Fa mayor y La menor") {
                $0.clef = .both; $0.simpleAccompaniment = true; $0.majors = [-1]; $0.minors = [0]
                $0.kinds = allKinds; $0.features = f5; $0.meters = simple; $0.bpm = 62
            },
            Level(.reading, 7, grade: 3, "Escala de octava y puntillo") {
                $0.clef = .both; $0.simpleAccompaniment = true; $0.motion = .octave; $0.measures = 2
                $0.majors = [0, 1, -1]; $0.kinds = allKinds; $0.features = f7; $0.meters = simple
                $0.bpm = 64; $0.repeatOnFail = false; $0.scan = 5
            },
            Level(.reading, 8, grade: 3, "Líneas adicionales y cruce central") {
                $0.clef = .both; $0.simpleAccompaniment = true; $0.motion = .octave; $0.measures = 2
                $0.majors = [0, 1, -1]; $0.minors = [0]; $0.kinds = allKinds; $0.features = f7
                $0.meters = simple; $0.ledgerLines = true; $0.clefOverlap = true
                $0.bpm = 66; $0.repeatOnFail = false; $0.scan = 5
                $0.pending = ["staccato y tenuto"]
            },
            Level(.reading, 9, grade: 3, "Re menor y Mi menor") {
                $0.clef = .both; $0.simpleAccompaniment = true; $0.motion = .octave; $0.measures = 2
                $0.majors = []; $0.minors = [-1, 1]; $0.kinds = allKinds; $0.features = f7
                $0.meters = simple; $0.ledgerLines = true; $0.bpm = 68; $0.repeatOnFail = false; $0.scan = 5
            },
            Level(.reading, 10, grade: 4, "Re M, Si♭ M y semicorcheas") {
                $0.clef = .both; $0.simpleAccompaniment = true; $0.motion = .octave; $0.measures = 2
                $0.majors = [2, -2]; $0.kinds = allKinds; $0.features = f10
                $0.meters = [.twoFour, .fourFour]; $0.ledgerLines = true; $0.bpm = 56; $0.repeatOnFail = false; $0.scan = 5
            },
            Level(.reading, 11, grade: 4, "Pulso de corchea y 6/8") {
                $0.clef = .both; $0.simpleAccompaniment = true; $0.motion = .free; $0.measures = 2
                $0.majors = [0, 1, -1, 2, -2]; $0.kinds = allKinds; $0.features = f10
                $0.meters = [.threeEight, .sixEight]; $0.ledgerLines = true
                $0.bpmRange = 100...108; $0.compoundBpmRange = 52...52; $0.repeatOnFail = false; $0.scan = 5
            },
            Level(.reading, 12, grade: 4, "La mayor, vals y Alberti") {
                $0.clef = .both; $0.motion = .free; $0.measures = 2
                $0.majors = [3, 2, -2]; $0.kinds = allKinds; $0.features = f10
                $0.meters = [.threeFour, .fourFour, .sixEight]; $0.ledgerLines = true
                $0.bpm = 70; $0.compoundBpmRange = 52...58; $0.repeatOnFail = false; $0.scan = 5
                $0.pending = ["signo 8va"]
            },
            Level(.reading, 13, grade: 5, "Mi mayor y saltillo") {
                $0.clef = .both; $0.motion = .free; $0.measures = 2
                $0.majors = [4]; $0.minors = [3]; $0.kinds = allKinds; $0.features = f13
                $0.meters = simple; $0.ledgerLines = true; $0.bpm = 72; $0.repeatOnFail = false; $0.scan = 6
            },
            Level(.reading, 14, grade: 5, "Mi♭ M, Do m y Sol m") {
                $0.clef = .both; $0.motion = .free; $0.measures = 2
                $0.majors = [-3]; $0.minors = [-3, -2]; $0.kinds = allKinds; $0.features = f14
                $0.meters = [.twoFour, .fourFour, .sixEight]; $0.ledgerLines = true
                $0.bpm = 74; $0.compoundBpmRange = 52...60; $0.repeatOnFail = false; $0.scan = 6
            },
            Level(.reading, 15, grade: 5, "Independencia y dinámicas") {
                $0.clef = .both; $0.motion = .free; $0.measures = 2
                $0.majors = Set(-3...4); $0.minors = Set(-3...4); $0.kinds = allKinds; $0.features = f14
                $0.meters = everyday; $0.ledgerLines = true
                $0.bpm = 76; $0.compoundBpmRange = 54...62; $0.repeatOnFail = false; $0.scan = 6
                $0.pending = ["dinámicas p, f, fp y acentos", "melodía en la mano izquierda"]
            },
            Level(.reading, 16, grade: 6, "La♭ mayor y tresillos") {
                $0.clef = .both; $0.motion = .free; $0.measures = 2
                $0.majors = [-4]; $0.minors = [-4, 4]; $0.kinds = allKinds; $0.features = f16
                $0.meters = simple; $0.ledgerLines = true; $0.bpm = 78; $0.repeatOnFail = false; $0.scan = 8
            },
            Level(.reading, 17, grade: 6, "Compases de blanca y cromatismo") {
                $0.clef = .both; $0.motion = .free; $0.measures = 2
                $0.majors = Set(-4...4); $0.minors = Set(-4...4); $0.kinds = allKinds; $0.features = f16
                $0.meters = [.twoTwo, .threeTwo, .nineEight, .twelveEight]; $0.ledgerLines = true; $0.accidentals = true
                $0.bpmRange = 60...66; $0.compoundBpmRange = 54...60; $0.repeatOnFail = false; $0.scan = 8
            },
            Level(.reading, 18, grade: 6, "Iniciación polifónica") {
                $0.clef = .both; $0.motion = .free; $0.measures = 2
                $0.majors = Set(-4...4); $0.minors = Set(-4...4); $0.kinds = allKinds; $0.features = f16
                $0.meters = everyday.union([.twoTwo]); $0.ledgerLines = true; $0.accidentals = true
                $0.bpm = 76; $0.compoundBpmRange = 54...60; $0.repeatOnFail = false; $0.scan = 8
                $0.pending = ["dos voces en una mano"]
            },
            Level(.reading, 19, grade: 7, "Cinco alteraciones") {
                $0.clef = .both; $0.motion = .free; $0.measures = 2
                $0.majors = [5, -5]; $0.minors = [-5]; $0.kinds = allKinds; $0.features = f16
                $0.meters = everyday; $0.ledgerLines = true; $0.accidentals = true
                $0.bpm = 82; $0.compoundBpmRange = 56...62; $0.repeatOnFail = false; $0.scan = 10
                $0.pending = ["acordes de séptima", "mordente y apoyatura"]
            },
            Level(.reading, 20, grade: 7, "Textura coral e inversiones") {
                $0.clef = .both; $0.motion = .free; $0.measures = 4
                $0.majors = Set(-5...5); $0.minors = Set(-5...4); $0.kinds = allKinds; $0.features = f16
                $0.meters = everyday; $0.ledgerLines = true; $0.accidentals = true
                $0.bpm = 84; $0.compoundBpmRange = 56...62; $0.repeatOnFail = false; $0.scan = 10
            },
            Level(.reading, 21, grade: 7, "Modulaciones breves") {
                $0.clef = .both; $0.motion = .free; $0.measures = 4
                $0.majors = Set(-5...5); $0.minors = Set(-5...4); $0.kinds = allKinds; $0.features = f16
                $0.meters = everyday; $0.ledgerLines = true; $0.accidentals = true
                $0.bpm = 88; $0.compoundBpmRange = 58...64; $0.repeatOnFail = false; $0.scan = 10
                $0.pending = ["modulación a la dominante o a la relativa", "cambios de dinámica"]
            },
            Level(.reading, 22, grade: 8, "Agilidad y 6–7 alteraciones") {
                $0.clef = .both; $0.motion = .free; $0.measures = 4
                $0.majors = Set(-7...7); $0.minors = Set(KeySignature.minorFifths); $0.kinds = allKinds; $0.features = f16
                $0.meters = [.twoFour, .fourFour, .twoTwo, .sixEight]; $0.ledgerLines = true; $0.accidentals = true
                $0.bpm = 104; $0.compoundBpmRange = 66...72; $0.repeatOnFail = false; $0.scan = 12
            },
            Level(.reading, 23, grade: 8, "Polirritmia, 5/4 y 7/8") {
                $0.clef = .both; $0.motion = .free; $0.measures = 4
                $0.majors = Set(-5...5); $0.minors = Set(-5...4); $0.kinds = allKinds; $0.features = f16
                $0.meters = everyday.union([.fiveFour, .sevenEight]); $0.ledgerLines = true; $0.accidentals = true
                $0.bpm = 84; $0.compoundBpmRange = 56...62; $0.repeatOnFail = false; $0.scan = 12
            },
            Level(.reading, 24, grade: 8, "Primera vista total") {
                $0.clef = .both; $0.motion = .free; $0.measures = 4
                $0.majors = Set(-7...7); $0.minors = Set(KeySignature.minorFifths); $0.kinds = allKinds
                $0.features = Set(RhythmFeature.allCases); $0.meters = Set(Meter.allCases)
                $0.ledgerLines = true; $0.accidentals = true
                $0.bpmRange = 92...116; $0.compoundBpmRange = 60...76; $0.repeatOnFail = false; $0.scan = 15
                $0.pending = ["polifonía y cambio de clave"]
            },
        ]
    }()

    // MARK: - Ritmo (R1–R12)

    private static let rhythm: [Level] = {
        let r1: Set<RhythmFeature> = [.long]
        let r2 = r1.union([.rests])
        let r3 = r2.union([.eighths])
        let r4 = r3.union([.dotted, .ties])
        let r5 = r4.union([.sixteenths])
        let r7 = r5.union([.saltillo, .syncopation])
        let r8 = r7.union([.triplets])
        let simple = Meter.common

        return [
            Level(.rhythm, 1, grade: 1, "Pulso de negra") { $0.features = r1; $0.bpmRange = 60...72 },
            Level(.rhythm, 2, grade: 1, "Silencios y 3/4") {
                $0.features = r2; $0.meters = [.fourFour, .threeFour]; $0.bpmRange = 66...80
            },
            Level(.rhythm, 3, grade: 2, "Subdivisión binaria") {
                $0.features = r3; $0.meters = simple; $0.bpmRange = 70...88
            },
            Level(.rhythm, 4, grade: 3, "Puntillo y ligaduras") {
                $0.features = r4; $0.meters = simple; $0.bpmRange = 72...92
            },
            Level(.rhythm, 5, grade: 4, "Semicorcheas") {
                $0.features = r5; $0.meters = simple; $0.bpmRange = 56...72
            },
            Level(.rhythm, 6, grade: 4, "Pulso de corchea y compuesto") {
                $0.features = r4; $0.meters = [.threeEight, .sixEight]
                $0.bpmRange = 108...108; $0.compoundBpmRange = 48...63; $0.repeatOnFail = false
            },
            Level(.rhythm, 7, grade: 5, "Células mixtas y saltillo") {
                $0.features = r7; $0.meters = simple.union([.sixEight])
                $0.bpmRange = 72...88; $0.compoundBpmRange = 52...66; $0.repeatOnFail = false
            },
            Level(.rhythm, 8, grade: 6, "Tresillos") {
                $0.features = r8; $0.meters = simple; $0.bpmRange = 76...96; $0.repeatOnFail = false
            },
            Level(.rhythm, 9, grade: 6, "Pulso de blanca y compuestos") {
                $0.features = r8; $0.meters = [.twoTwo, .threeTwo, .nineEight, .twelveEight]
                $0.bpmRange = 56...72; $0.compoundBpmRange = 56...72; $0.repeatOnFail = false
            },
            Level(.rhythm, 10, grade: 7, "Síncopas entre compases") {
                $0.features = r8; $0.meters = simple.union([.twoTwo, .threeTwo, .threeEight, .sixEight, .nineEight, .twelveEight])
                $0.bpmRange = 88...108; $0.compoundBpmRange = 60...72; $0.repeatOnFail = false
                $0.pending = ["doble puntillo", "dosillos en 6/8"]
            },
            Level(.rhythm, 11, grade: 8, "Tempos vivos") {
                $0.features = r8; $0.meters = simple.union([.twoTwo, .sixEight])
                $0.bpmRange = 116...148; $0.compoundBpmRange = 76...92; $0.repeatOnFail = false
                $0.pending = ["fusas"]
            },
            Level(.rhythm, 12, grade: 8, "Compases irregulares") {
                $0.features = r8; $0.meters = [.fiveFour, .sevenFour, .fiveEight, .sevenEight]
                $0.bpmRange = 84...112; $0.repeatOnFail = false
            },
        ]
    }()

    // MARK: - Llaves tonales (T1–T12)

    private static let keys: [Level] = {
        func major(_ f: Int) -> KeySignature { KeySignature(fifths: f) }
        func minor(_ f: Int) -> KeySignature { KeySignature(fifths: f, minor: true) }
        return [
            Level(.key, 1, grade: 1, "Do mayor") { $0.tonalities = [major(0)]; $0.drills = [.pentascale, .tonicTriad] },
            Level(.key, 2, grade: 2, "Sol mayor (1♯)") {
                $0.tonalities = [major(1)]; $0.drills = [.pentascale, .tonicTriad, .dominantSeventh]
            },
            Level(.key, 3, grade: 2, "Fa mayor (1♭) y La menor") {
                $0.tonalities = [major(-1), minor(0)]; $0.drills = [.pentascale, .tonicTriad, .harmonicMinor]
            },
            Level(.key, 4, grade: 3, "Escalas de una octava: Do, Sol, Fa") {
                $0.tonalities = [major(0), major(1), major(-1)]; $0.drills = [.octaveScale, .cadence]
            },
            Level(.key, 5, grade: 3, "Re menor y Mi menor armónicas") {
                $0.tonalities = [minor(-1), minor(1)]; $0.drills = [.harmonicMinor, .tonicTriad]
            },
            Level(.key, 6, grade: 4, "Re mayor (2♯) y Si♭ mayor (2♭)") {
                $0.tonalities = [major(2), major(-2)]; $0.drills = [.octaveScale, .arpeggio, .inversions]
            },
            Level(.key, 7, grade: 4, "La mayor (3♯)") {
                $0.tonalities = [major(3)]; $0.drills = [.octaveScale, .cadence]
            },
            Level(.key, 8, grade: 5, "Mi mayor (4♯) y Fa♯ menor") {
                $0.tonalities = [major(4), minor(3)]; $0.drills = [.octaveScale, .harmonicMinor, .melodicMinor]
            },
            Level(.key, 9, grade: 5, "Mi♭ mayor, Do menor y Sol menor") {
                $0.tonalities = [major(-3), minor(-3), minor(-2)]
                $0.drills = [.octaveScale, .harmonicMinor, .melodicMinor, .dominantSeventh]
            },
            Level(.key, 10, grade: 6, "La♭ mayor, Fa menor, Do♯ menor y cromática") {
                $0.tonalities = [major(-4), minor(-4), minor(4)]; $0.drills = [.octaveScale, .harmonicMinor, .chromatic]
            },
            Level(.key, 11, grade: 7, "Si mayor (5♯), Re♭ mayor (5♭) y relativas") {
                $0.tonalities = [major(5), major(-5), minor(-5)]; $0.drills = [.octaveScale, .harmonicMinor, .primaryChords]
            },
            Level(.key, 12, grade: 8, "Fa♯ mayor / Sol♭ mayor") {
                $0.tonalities = [major(6), major(-6)]; $0.drills = [.octaveScale, .cadenceTypes]
            },
        ]
    }()

    // MARK: - Teoría en contexto (Q1–Q8) y exámenes (E1–E8)

    private static let quizzes: [Level] = [
        Level(.quiz, 1, grade: 1, "Fundamentos"),
        Level(.quiz, 2, grade: 2, "Armaduras e intervalos"),
        Level(.quiz, 3, grade: 3, "Líneas adicionales y las dos claves"),
        Level(.quiz, 4, grade: 4, "Menores armónicas y términos"),
        Level(.quiz, 5, grade: 5, "Compases y agrupación"),
        Level(.quiz, 6, grade: 6, "Intervalos y menor melódica"),
        Level(.quiz, 7, grade: 7, "Enarmonía, adornos y acordes"),
        Level(.quiz, 8, grade: 8, "Inversiones y cadencias"),
    ]

    private static let exams: [Level] = [
        Level(.exam, 1, grade: 1, "Examen de Grado 1") { $0.piece = 1 },
        Level(.exam, 2, grade: 2, "Examen de Grado 2") { $0.piece = 10 },
        Level(.exam, 3, grade: 3, "Examen de Grado 3") { $0.piece = 21 },
        Level(.exam, 4, grade: 4, "Examen de Grado 4") { $0.piece = 39 },
        Level(.exam, 5, grade: 5, "Examen de Grado 5") { $0.piece = 32 },
        Level(.exam, 6, grade: 6, "Examen de Grado 6") { $0.piece = 36 },
        Level(.exam, 7, grade: 7, "Examen de Grado 7") { $0.piece = 47 },
        Level(.exam, 8, grade: 8, "Examen de Grado 8") { $0.piece = 94 },
    ]

    /// Primera vista del examen: lo de la última lectura del grado, 4 compases (6 en Grados 7–8),
    /// 15 s para mirar y una sola vez.
    static func sightReading(grade: Int, from base: PracticeSettings) -> PracticeSettings {
        let last = nodes(.reading, grade: grade).last ?? reading[0]
        var settings = last.settings(from: base)
        settings.level = 0
        settings.rhythmMeasures = grade >= 7 ? 6 : 4
        settings.sessionLength = 1
        settings.repeatOnFail = false
        settings.scanSeconds = 15
        if !settings.metronome {
            settings.metronome = true
            settings.bpm = 56
        }
        return settings
    }

    /// Entrenamiento: una lección del grado al azar (las últimas salen más), sin estrellas.
    static func training(_ kind: NodeKind, grade: Int) -> Level? {
        let list = nodes(kind, grade: grade)
        let weighted = list.enumerated().flatMap { Array(repeating: $0.element, count: $0.offset + 1) }
        return weighted.randomElement()
    }
}
