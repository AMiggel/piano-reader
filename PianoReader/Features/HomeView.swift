import SwiftUI

/// Camino de 8 grados: ritmo (R), llaves tonales (T), teoría (Q), lectura (L) y examen de grado (E).
/// Cada lección aprobada abre la siguiente. Debajo del encabezado: entrenamiento libre por grado y repertorio.
struct HomeView: View {
    @Environment(MIDIManager.self) private var midi
    @Environment(SettingsStore.self) private var store
    @Environment(ProgressStore.self) private var progress
    @State private var selected: Level?
    @State private var showConfig = false
    /// Lo que se abre cuando se cierra la hoja.
    @State private var pending: Start?
    @State private var started: Start?
    /// Sin piano: solo ritmo y teoría (hasta el grado actual).
    @State private var withoutPiano = false
    @State private var trainingGrade: Int?
    /// Entrenamiento de lectura: mano elegida y nombres en las notas.
    @AppStorage("trainingHand") private var trainingHand = ClefChoice.treble.rawValue
    @AppStorage("trainingNames") private var trainingNames = false

    private var levels: [Level] { Level.ordered }
    private var currentNumber: Int { progress.currentLevel }
    private var grade: Int { trainingGrade ?? progress.currentGrade }

    struct Start: Identifiable, Hashable {
        enum Kind: Hashable {
            case node(Int)
            case training(NodeKind, Int)
            case custom
            case piece(Int)
        }
        let id = UUID()
        let kind: Kind
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        header
                            .padding(.bottom, 24)
                        ForEach(Array(visible.enumerated()), id: \.element.id) { index, level in
                            if index > 0 { connector(from: index - 1, to: index) }
                            if index == 0 || visible[index - 1].grade != level.grade {
                                gradeHeader(level.grade)
                            }
                            node(level, index: index)
                                .id(level.number)
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 24)
                }
                .onAppear { proxy.scrollTo(currentNumber, anchor: .center) }
            }
            .navigationTitle("Lectura de piano")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Image(systemName: "pianokeys")
                        .foregroundStyle(midi.sources.isEmpty ? Color.secondary : Color.green)
                        .accessibilityLabel(midi.sources.isEmpty ? "Sin piano conectado" : "Piano conectado")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showConfig = true } label: {
                        Image(systemName: "gearshape.fill")
                    }
                    .accessibilityLabel("Configuración")
                }
            }
            .navigationDestination(item: $started) { start in
                destination(start).id(start.id)
            }
            .sheet(item: $selected, onDismiss: launchPending) { level in
                LevelSheet(level: level, open: isOpen(level)) {
                    pending = Start(kind: .node(level.number))
                    selected = nil
                }
                .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $showConfig, onDismiss: launchPending) {
                ConfigView {
                    pending = Start(kind: .custom)
                    showConfig = false
                }
            }
        }
    }

    /// Lecciones del camino (o solo ritmo y teoría hasta el grado actual, sin piano).
    private var visible: [Level] {
        guard withoutPiano else { return levels }
        return levels.filter { $0.kind.worksWithoutPiano && $0.grade <= progress.currentGrade }
    }

    /// Sin piano, el ritmo y la teoría hasta el grado actual se pueden hacer aunque falte lo de piano.
    private func isOpen(_ level: Level) -> Bool {
        progress.isUnlocked(level.number)
            || (withoutPiano && level.kind.worksWithoutPiano && level.grade <= progress.currentGrade)
    }

    @ViewBuilder
    private func destination(_ start: Start) -> some View {
        switch start.kind {
        case .node(let number):
            if let level = Level.number(number) {
                switch level.kind {
                case .reading, .rhythm:
                    PracticeView(settings: level.settings(from: store.settings), level: number)
                case .key:
                    PracticeView(settings: level.settings(from: store.settings), level: number,
                                 steps: KeyLessons.steps(for: level))
                case .quiz:
                    QuizView(grade: level.grade, level: number)
                case .exam:
                    ExamView(level: level)
                }
            }
        case .training(let kind, let grade):
            if kind == .quiz {
                QuizView(grade: grade)
            } else if let level = Level.training(kind, grade: grade) {
                PracticeView(settings: kind == .reading ? readingTraining(level) : level.settings(from: store.settings))
            }
        case .custom:
            PracticeView(settings: store.settings)
        case .piece(let number):
            if let piece = Piece.number(number) {
                PracticeView(settings: Self.pieceSettings(piece, from: store.settings), piece: piece)
            }
        }
    }

    /// Lectura del grado con la mano y los nombres que elegiste.
    private func readingTraining(_ level: Level) -> PracticeSettings {
        var settings = level.settings(from: store.settings)
        let hand = ClefChoice(rawValue: trainingHand) ?? .treble
        settings.clef = hand
        if hand != .both {
            settings.handsAlternate = false
            settings.simpleAccompaniment = false
        } else if level.clef != .both {
            // La lección era de una mano: a las dos, alternadas en el Grado 1 y con acompañamiento sencillo después.
            settings.handsAlternate = level.grade == 1
            settings.simpleAccompaniment = level.grade > 1
        }
        settings.display = trainingNames ? .both : .staff
        settings.namesFirst = 0
        return settings
    }

    /// Repertorio libre: la obra a 60, con las dos manos.
    static func pieceSettings(_ piece: Piece, from base: PracticeSettings) -> PracticeSettings {
        var settings = base
        settings.level = 0
        settings.clef = .both
        settings.exactOctave = true
        settings.metronome = true
        settings.bpm = 60
        settings.bpmRange = nil
        settings.compoundBpmRange = nil
        settings.tempoMarks = []
        settings.scanSeconds = 0
        settings.namesFirst = 0
        settings.rhythmOnly = false
        return settings
    }

    private func launchPending() {
        guard let pending else { return }
        self.pending = nil
        started = pending
    }

    private func go(_ kind: Start.Kind) {
        pending = nil
        started = Start(kind: kind)
    }

    // MARK: - Encabezado

    private var header: some View {
        let current = Level.number(currentNumber) ?? levels[0]
        return VStack(spacing: 12) {
            HStack {
                Label("\(progress.totalStars)/\(progress.maxStars)", systemImage: "star.fill")
                    .foregroundStyle(.yellow)
                    .font(.subheadline.bold().monospacedDigit())
                Spacer()
                Text(midi.sources.isEmpty ? "Teclado en pantalla" : midi.sources.joined(separator: ", "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(current.gradeInfo?.title ?? "").font(.caption.bold()).foregroundStyle(.white.opacity(0.8))
                Label("\(current.code) · \(current.title)", systemImage: current.kind.icon)
                    .font(.title3.bold()).foregroundStyle(.white)
                Text(current.summary).font(.caption).foregroundStyle(.white.opacity(0.85))
                Button { go(.node(current.number)) } label: {
                    Label("Continuar", systemImage: "play.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(.white, in: Capsule())
                        .foregroundStyle(Color.accentColor)
                }
                .padding(.top, 8)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(colors: [Color.accentColor, Color.purple], startPoint: .topLeading, endPoint: .bottomTrailing),
                in: RoundedRectangle(cornerRadius: 20)
            )

            training

            HStack(spacing: 12) {
                NavigationLink {
                    RepertoireView { number in go(.piece(number)) }
                } label: {
                    card(icon: "music.note.list", title: "Repertorio", detail: "Obras para tocar")
                }
                .buttonStyle(.plain)
                Button { showConfig = true } label: {
                    card(icon: "slider.horizontal.3", title: "Personalizada", detail: "Elige tú los ajustes")
                }
                .buttonStyle(.plain)
            }

            if midi.sources.isEmpty || withoutPiano {
                Toggle(isOn: $withoutPiano) {
                    Label("Practicar sin piano (ritmo y teoría)", systemImage: "iphone")
                        .font(.subheadline)
                }
                .padding(.horizontal, 4)
            }
        }
    }

    /// Entrenamiento: una lección del grado al azar, sin estrellas.
    private var training: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Entrenamiento").font(.headline)
                Spacer()
                Menu {
                    ForEach(Level.grades.filter { $0.number <= progress.currentGrade }) { g in
                        Button(g.title) { trainingGrade = g.number }
                    }
                } label: {
                    Label("Grado \(grade)", systemImage: "chevron.up.chevron.down").font(.subheadline)
                }
            }
            Picker("Mano", selection: $trainingHand) {
                ForEach(ClefChoice.allCases) { Text($0.label).tag($0.rawValue) }
            }
            .pickerStyle(.segmented)
            Toggle("Mostrar el nombre en las notas", isOn: $trainingNames)
                .font(.subheadline)
            HStack(spacing: 10) {
                trainingButton(.reading, "Lectura")
                trainingButton(.rhythm, "Ritmo")
                trainingButton(.quiz, "Teoría")
            }
        }
    }

    private func trainingButton(_ kind: NodeKind, _ title: String) -> some View {
        Button { go(.training(kind, grade)) } label: {
            card(icon: kind.icon, title: title, detail: nil)
        }
        .buttonStyle(.plain)
        .disabled(kind != .quiz && Level.nodes(kind, grade: grade).isEmpty)
    }

    private func card(icon: String, title: String, detail: String?) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon).font(.title2)
            Text(title).font(.subheadline.bold())
            if let detail { Text(detail).font(.caption).foregroundStyle(.secondary) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color.accentColor.opacity(0.1), in: RoundedRectangle(cornerRadius: 16))
        .foregroundStyle(Color.accentColor)
    }

    // MARK: - Camino

    private func gradeHeader(_ number: Int) -> some View {
        let info = Level.grades.first { $0.number == number }
        return VStack(spacing: 2) {
            Text("GRADO \(number) · \((info?.name ?? "").uppercased())")
                .font(.subheadline.weight(.heavy))
                .tracking(1)
            Text(info?.keys ?? "").font(.caption)
        }
        .foregroundStyle(Color.accentColor)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(Capsule().fill(Color.accentColor.opacity(0.12)))
        .padding(.vertical, 14)
    }

    /// Zigzag: centro, derecha, centro, izquierda…
    private func xOffset(_ index: Int) -> CGFloat {
        [0, 70, 0, -70][index % 4]
    }

    private func connector(from a: Int, to b: Int) -> some View {
        let unlocked = isOpen(visible[b])
        return VStack(spacing: 6) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .fill(unlocked ? Color.accentColor.opacity(0.6) : Color.gray.opacity(0.3))
                    .frame(width: 7, height: 7)
                    .offset(x: xOffset(a) + (xOffset(b) - xOffset(a)) * CGFloat(i + 1) / 4)
            }
        }
        .padding(.vertical, 6)
    }

    private func node(_ level: Level, index: Int) -> some View {
        let unlocked = isOpen(level)
        let stars = progress.stars(for: level.number)
        let current = level.number == currentNumber
        let exam = level.kind == .exam
        let size: CGFloat = current || exam ? 88 : 72

        return Button { selected = level } label: {
            VStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(fill(unlocked: unlocked, done: stars > 0, current: current, exam: exam))
                        .frame(width: size, height: size)
                        .shadow(color: .black.opacity(unlocked ? 0.2 : 0), radius: 4, y: 3)
                    if current {
                        Circle()
                            .stroke(Color.accentColor.opacity(0.35), lineWidth: 6)
                            .frame(width: size + 14, height: size + 14)
                    }
                    VStack(spacing: 2) {
                        Image(systemName: unlocked ? level.kind.icon : "lock.fill")
                            .font(.title3)
                        Text(level.code)
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(.white.opacity(unlocked ? 1 : 0.9))
                }
                if level.kind == .key {
                    Image(systemName: stars > 0 ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(stars > 0 ? Color.green : Color.gray.opacity(0.5))
                } else {
                    StarsView(count: stars, size: 14)
                        .opacity(unlocked ? 1 : 0.3)
                }
                Text(level.title)
                    .font(.caption.weight(current ? .bold : .regular))
                    .foregroundStyle(unlocked ? .primary : .secondary)
                    .multilineTextAlignment(.center)
                    .frame(width: 150)
            }
        }
        .buttonStyle(.plain)
        .offset(x: xOffset(index))
    }

    private func fill(unlocked: Bool, done: Bool, current: Bool, exam: Bool) -> LinearGradient {
        let colors: [Color] = if !unlocked {
            [Color.gray.opacity(0.45), Color.gray.opacity(0.6)]
        } else if done {
            [Color.green, Color.teal]
        } else if exam {
            [Color.orange, Color.red]
        } else {
            [Color.accentColor, Color.purple]
        }
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

extension Level: Hashable {
    static func == (a: Level, b: Level) -> Bool { a.number == b.number }
    func hash(into hasher: inout Hasher) { hasher.combine(number) }
}

struct StarsView: View {
    let count: Int
    var size: CGFloat = 16

    var body: some View {
        HStack(spacing: size * 0.2) {
            ForEach(0..<3, id: \.self) { i in
                Image(systemName: i < count ? "star.fill" : "star")
                    .font(.system(size: size))
                    .foregroundStyle(i < count ? Color.yellow : Color.gray.opacity(0.5))
            }
        }
        .accessibilityLabel("\(count) de 3 estrellas")
    }
}

/// Detalle de una lección.
struct LevelSheet: View {
    let level: Level
    let open: Bool
    let onStart: () -> Void
    @Environment(ProgressStore.self) private var progress

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 8) {
                        Label(level.kind.name, systemImage: level.kind.icon)
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                        Text(level.title).font(.title2.bold()).multilineTextAlignment(.center)
                        if level.kind == .key {
                            Image(systemName: progress.isPassed(level.number) ? "checkmark.circle.fill" : "circle")
                                .font(.title)
                                .foregroundStyle(progress.isPassed(level.number) ? Color.green : Color.gray)
                        } else {
                            StarsView(count: progress.stars(for: level.number), size: 26)
                        }
                        Text(level.summary)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                }

                Section {
                    if open {
                        Button(action: onStart) {
                            Label(level.kind == .exam ? "Ir al examen" : "Empezar", systemImage: "play.fill")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                        }
                    } else {
                        Label("Termina \(Level.previous(before: level.number)?.label ?? "la anterior") para abrirla.",
                              systemImage: "lock.fill")
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Incluye") {
                    ForEach(level.details, id: \.self) { Text($0) }
                }
            }
            .navigationTitle(level.label)
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// Biblioteca de obras: se tocan de corrido con metrónomo, sin estrellas.
struct RepertoireView: View {
    let onPlay: (Int) -> Void

    var body: some View {
        List(Piece.library, id: \.number) { piece in
            Button { onPlay(piece.number) } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(piece.title).font(.headline)
                        Text("\(piece.key.name) · \(piece.meter.rawValue)" + (examGrade(piece).map { " · Examen del Grado \($0)" } ?? ""))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "play.circle.fill").font(.title2).foregroundStyle(Color.accentColor)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .navigationTitle("Repertorio")
    }

    private func examGrade(_ piece: Piece) -> Int? {
        Level.ordered.first { $0.piece == piece.number }?.grade
    }
}
