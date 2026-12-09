import SwiftUI

struct PracticeView: View {
    @Environment(MIDIManager.self) private var midi
    @Environment(SettingsStore.self) private var store
    @Environment(ProgressStore.self) private var progress
    @State private var session: PracticeSession
    @State private var metronome = Metronome()
    @State private var showTempo = false
    @AppStorage("showKeyboard") private var showKeyboard = true
    /// Nivel que se está jugando (nil = práctica libre).
    private let level: Int?
    @State private var levelOutcome: LevelOutcome?
    /// Se bajó el tempo o se apagó el metrónomo en un nivel que lo pide.
    @State private var eased = false
    /// Demostración en curso (para cortarla si se vuelve a tocar Escuchar).
    @State private var demoToken: UUID?

    /// Obra del examen (nil = práctica).
    private let piece: Piece?
    /// Texto de cada paso (llave tonal).
    private let captions: [String]
    /// Parte de un examen: al terminar se entrega la nota (0…1) en vez de guardar estrellas.
    private let onFinish: ((Double) -> Void)?
    @AppStorage(SettingsStore.latencyKey) private var latencyMs = 0.0

    init(settings: PracticeSettings, level: Int? = nil, piece: Piece? = nil, steps: [KeyLessons.Step]? = nil,
         onFinish: ((Double) -> Void)? = nil) {
        self.level = level
        self.piece = piece
        self.onFinish = onFinish
        captions = steps?.map(\.caption) ?? []
        // La obra entera en un solo ejercicio: se toca de corrido mientras la partitura avanza.
        let script = piece.map { $0.exercises(hands: settings.clef, chunk: 1_000, leftInBass: !settings.leftHandTreble) }
            ?? steps?.map(\.exercise)
        _session = State(initialValue: PracticeSession(settings: settings, script: script))
    }

    private var isKeyLesson: Bool { !captions.isEmpty }

    private var s: PracticeSettings { session.settings }

    var body: some View {
        Group {
            if session.isFinished && onFinish != nil {
                ProgressView()
            } else if session.isFinished {
                ResultsView(session: session, level: level, outcome: levelOutcome, piece: piece)
            } else {
                practice
            }
        }
        .navigationTitle(session.isFinished ? "Resultados" : (piece.map { "No. \($0.number)" } ?? level.map { Level.label($0) } ?? "Práctica"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !session.isFinished && !s.rhythmOnly && !isKeyLesson && onFinish == nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        if session.isDemoPlaying { endDemo() }
                        session.setMetronome(!session.metronomeOn)
                        if !session.metronomeOn, Level.number(level ?? 0)?.usesMetronome == true { eased = true }
                        if session.metronomeOn { startMetronome() } else { metronome.stop() }
                    } label: {
                        Image(systemName: session.metronomeOn ? "metronome.fill" : "metronome")
                    }
                    .accessibilityLabel(session.metronomeOn ? "Apagar metrónomo" : "Encender metrónomo")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showKeyboard.toggle() } label: {
                        Image(systemName: showKeyboard ? "pianokeys.inverse" : "pianokeys")
                    }
                }
            }
            if !session.isFinished {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Terminar") { session.finish() }
                }
            }
        }
        .sensoryFeedback(.error, trigger: session.totalErrors)
        .sensoryFeedback(.success, trigger: session.results.count)
        .onAppear {
            let session = session
            // Latencia calibrada (Bluetooth MIDI): la nota se tocó antes de que llegara.
            let latency = latencyMs / 1000
            midi.onNoteOn = { note, time in session.noteOn(note, at: time - latency) }
            midi.onNoteOff = { note, time in session.noteOff(note, at: time - latency) }
            metronome.onBeat = { _, time in session.beat(at: time) }
            startMetronome()
        }
        .onDisappear {
            midi.onNoteOn = nil
            midi.onNoteOff = nil
            metronome.stop()
            SoundEngine.shared.stopAll()
        }
        .onChange(of: session.isFinished) { _, finished in
            if finished {
                metronome.stop()
                demoToken = nil
                SoundEngine.shared.stopAll()
                saveLevelResult()
            } else {
                levelOutcome = nil
                eased = !session.metronomeOn && Level.number(level ?? 0)?.usesMetronome == true
                startMetronome()
            }
        }
        .onChange(of: session.bpm) {
            // Ejercicio con otro tempo (otro término italiano): el metrónomo vuelve a empezar con su cuenta.
            guard session.metronomeOn, !session.isFinished, !session.isDemoPlaying else { return }
            session.restartCount()
            startMetronome()
        }
        .onChange(of: s.meter) {
            // Ejercicio en otro compás (nivel con varios compases): el metrónomo vuelve a empezar con su cuenta.
            guard session.metronomeOn, !session.isFinished else { return }
            session.restartCount()
            startMetronome()
        }
        .sheet(isPresented: $showTempo) {
            TempoSheet(bpm: session.bpm, meter: s.meter) { value, meter in
                let before = session.bpm
                session.setTempo(value)
                session.setMeter(meter) // compás distinto = ejercicio nuevo
                if let info = Level.number(level ?? 0) {
                    // En un nivel el cambio vale solo para esta vez; más lento que el nivel = sin estrellas.
                    if value < min(info.bpm ?? info.bpmRange?.lowerBound ?? 0, before) { eased = true }
                } else {
                    store.settings.bpm = value
                    store.settings.meter = meter
                    if !store.settings.meters.contains(meter) { store.settings.meters = [meter] }
                }
                startMetronome() // vuelve a empezar con la cuenta
            }
        }
    }

    /// Al terminar un nivel: estrellas si se completó la sesión sin facilitarlo.
    private func saveLevelResult() {
        if let onFinish {
            onFinish(!session.completed ? 0 : piece != nil ? session.noteAccuracy : session.pointsRatio)
            return
        }
        guard let level else { return }
        if isKeyLesson {
            guard session.completed else {
                levelOutcome = LevelOutcome(stars: nil, unlocked: nil, note: "Toca todos los pasos para completar la llave.")
                return
            }
            let opened = progress.record(level: level, stars: 3)
            levelOutcome = LevelOutcome(stars: nil, unlocked: opened ? "Abriste \(Level.next(after: level)?.label ?? "la siguiente")" : nil,
                                        note: "✔ Llave tonal completada")
            return
        }
        guard session.completed else {
            levelOutcome = LevelOutcome(stars: nil, unlocked: nil,
                                        note: piece != nil ? "Toca la obra hasta el final para aprobar." : "Termina la sesión completa para ganar estrellas.")
            return
        }
        if eased {
            levelOutcome = LevelOutcome(stars: nil, unlocked: nil, note: "Sin estrellas: bajaste el tempo o apagaste el metrónomo.")
            return
        }
        let stars = ProgressStore.stars(ratio: session.pointsRatio)
        let opened = progress.record(level: level, stars: stars)
        let text: String? = opened ? "Abriste \(Level.next(after: level)?.label ?? "la siguiente")" : nil
        levelOutcome = LevelOutcome(stars: stars, unlocked: text,
                                    note: "\(Int((session.pointsRatio * 100).rounded()))% de los puntos. " + (stars == 0 ? ProgressStore.passText : ""))
    }

    private func startMetronome() {
        guard session.metronomeOn else { return }
        metronome.start(bpm: session.bpm, meter: s.meter, click: s.metronomeClick)
    }

    /// Escuchar: se para el metrónomo, suena el ejercicio una vez con la línea avanzando y al terminar
    /// se vuelve a empezar el intento. Tocar otra vez mientras suena lo detiene (no se encadena).
    private func playHint() {
        if session.isDemoPlaying {
            endDemo()
            return
        }
        metronome.stop()
        let lead = 0.4
        session.startDemo(at: PracticeSession.now() + lead)
        SoundEngine.shared.play(timed: session.hintNotes, after: lead)
        let token = UUID()
        demoToken = token
        DispatchQueue.main.asyncAfter(deadline: .now() + lead + session.demoDuration + 0.3) {
            guard demoToken == token else { return }
            endDemo()
        }
    }

    private func endDemo() {
        demoToken = nil
        SoundEngine.shared.stopAll()
        session.stopDemo()
        startMetronome()
    }

    /// Teclas presionadas, escritas en la tonalidad, en su pentagrama.
    /// Con octava exacta van donde suenan (dos manos: desde C4 arriba en sol, abajo en fa);
    /// sin ella, junto a la nota pedida con el mismo nombre (o la más cercana).
    private var ghosts: [(voice: Int, note: Note)] {
        if s.rhythmOnly { return [] }
        let ex = session.exercise
        let targets = session.currentNotes
        return midi.pressed.sorted().map { m in
            let note = ex.key.spell(midi: m)
            if s.exactOctave {
                if let exact = targets.first(where: { $0.note.midi == m }) { return (voice: exact.voice, note: note) }
                guard ex.voices.count > 1 else { return (voice: 0, note: note) }
                if ex.voices[1].clef == .bass { return (voice: m < 60 ? 1 : 0, note: note) }
                // Las dos manos en clave de sol (primeros ejercicios): al pentagrama de la nota pedida más cercana.
                let nearest = targets.min { abs($0.note.midi - m) < abs($1.note.midi - m) }
                return (voice: nearest?.voice ?? (m < 60 ? 1 : 0), note: note)
            }
            if let same = targets.first(where: { ($0.note.midi - m) % 12 == 0 }) {
                return (voice: same.voice, note: note.folded(near: same.note.diatonic))
            }
            let target = targets.first ?? (voice: 0, note: Note(diatonic: ex.voices[0].clef.bottomLine + 4))
            return (voice: target.voice, note: note.folded(near: target.note.diatonic))
        }
    }

    private var playedName: String? {
        if s.rhythmOnly { return nil }
        let held = midi.pressed.sorted()
        let notes = held.isEmpty ? (midi.lastNote.map { [$0] } ?? []) : held
        guard !notes.isEmpty else { return nil }
        return notes.map { session.exercise.key.spell(midi: $0).name(s.naming, octave: true) }.joined(separator: " ")
    }

    // MARK: - Vistas

    private var practice: some View {
        VStack(spacing: 12) {
            scoreBar
            infoBar
            if isKeyLesson {
                Text(captions[min(max(session.scriptIndex, 0), captions.count - 1)])
                    .font(.headline)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            TimelineView(.animation(paused: !session.metronomeOn && !session.isDemoPlaying)) { _ in
                let now = PracticeSession.now()
                VStack(spacing: 8) {
                    if s.display != .name || s.rhythmOnly {
                        RhythmStaffView(
                            exercise: session.exercise,
                            colors: session.exercise.voices.indices.map { v in
                                session.exercise.voices[v].events.indices.map { session.color(voice: v, index: $0) }
                            },
                            playhead: session.playheadTick(now: now),
                            ghosts: ghosts,
                            naming: s.display == .both || session.results.count < s.namesFirst ? s.naming : nil,
                            follow: piece != nil,
                            percussion: s.rhythmOnly,
                            tempo: s.rhythmOnly || s.variableTempo
                                ? (mark: session.tempoMark.name, bpm: "\(s.meter.clickSymbol) = \(session.bpm)") : nil
                        )
                    }
                    if s.display == .name && !s.rhythmOnly {
                        NoteNamesView(session: session)

                    }
                    HStack {
                        Group {
                            if session.isDemoPlaying {
                                Text("Escuchando…")
                            } else if let left = session.scanRemaining(now: now) {
                                Text("Lee la partitura: \(left) s").foregroundStyle(.blue)
                            } else if !session.metronomeOn {
                                Text("A tu ritmo")
                            } else if !session.hasStarted {
                                Text("Escucha el metrónomo…")
                            } else if let beat = session.countInBeat(now: now) {
                                Text("Cuenta: \(beat)")
                            } else {
                                Text("¡Toca!")
                            }
                        }
                        Spacer()
                        if let played = playedName {
                            Text("Tocaste: \(played)").foregroundStyle(.blue)
                        }
                    }
                    .font(.headline)
                    .foregroundStyle(.secondary)
                }
            }

            Text(session.message ?? " ")
                .font(.title3.weight(.semibold))
                .foregroundStyle(session.messageColor)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(height: 30)

            HStack {
                Text(session.metronomeOn
                     ? "Verde a tiempo · naranja adelantado/atrasado · rojo fallo"
                     : "Verde a la primera · naranja tras fallar · rojo fallo")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Spacer()
                Button(action: playHint) {
                    if session.isDemoPlaying {
                        Label("Detener", systemImage: "stop.fill")
                    } else {
                        Label(session.hintUsed ? "Escuchar otra vez" : "Escuchar (½ pts)", systemImage: "speaker.wave.2.fill")
                    }
                }
                .buttonStyle(.bordered)
                .font(.subheadline)
            }

            Spacer(minLength: 0)

            if s.rhythmOnly {
                TapPad { down, time in
                    // Primero se juzga (con la hora exacta del toque) y después suena.
                    if down {
                        session.noteOn(RhythmGenerator.rhythmNote.midi, at: time)
                        SoundEngine.shared.noteOn(RhythmGenerator.rhythmNote.midi)
                    } else {
                        session.noteOff(RhythmGenerator.rhythmNote.midi, at: time)
                        SoundEngine.shared.noteOff(RhythmGenerator.rhythmNote.midi)

                    }
                }
            } else if showKeyboard {
                PianoKeyboardView(
                    naming: s.naming,
                    follow: s.exactOctave ? session.currentOnset?.midis.first : nil,
                    highlighted: midi.pressed,
                    onPress: { note in
                        let time = PracticeSession.now()
                        midi.flash(note)
                        SoundEngine.shared.play([note], duration: 0.4)
                        session.noteOn(note, at: time)
                    }
                )
            }
        }
        .padding()
    }

    private var scoreBar: some View {
        HStack {
            Label("\(session.score)", systemImage: "star.fill")
                .foregroundStyle(.yellow)
                .contentTransition(.numericText())
            Spacer()
            HStack(spacing: 6) {
                Image(systemName: "flame.fill")
                    .foregroundStyle(session.streak > 0 ? .orange : .gray)
                Text("\(session.streak)")
                if session.multiplier > 1 {
                    Text("×\(session.multiplier)")
                        .font(.subheadline.weight(.bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(.orange.opacity(0.2)))
                }
            }
        }
        .font(.title2.weight(.bold))
        .monospacedDigit()
        .animation(.default, value: session.score)
    }

    private var infoBar: some View {
        HStack(spacing: 8) {
            if session.metronomeOn {
                ForEach(0..<s.meter.beats, id: \.self) { i in
                    let accent = s.meter.accents.contains(i)
                    Circle()
                        .fill(metronome.beat == i ? (accent ? Color.orange : Color.accentColor) : Color.gray.opacity(0.25))
                        .frame(width: accent ? 16 : 12, height: accent ? 16 : 12)
                }
            }
            Button { showTempo = true } label: {
                Label("\(session.tempoMark.name) · \(s.meter.clickSymbol) = \(session.bpm) · \(s.meter.rawValue)", systemImage: "metronome")
                    .font(.caption.weight(.semibold))
            }
            .buttonStyle(.bordered)
            .controlSize(.mini)
            if !s.rhythmOnly {
                Text(session.exercise.key.shortName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if session.attempt > 1 {
                Text("Intento \(session.attempt)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.orange)
            }
            if s.sessionLength > 0 {
                Text("\(min(session.results.count + 1, s.sessionLength))/\(s.sessionLength)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
    }
}

/// Botón grande para el modo ritmo: se pulsa y se mantiene como una tecla (también vale el piano).
struct TapPad: View {
    /// true al pulsar, false al soltar; con la hora del toque (systemUptime).
    let onChange: (Bool, TimeInterval) -> Void
    @State private var down = false

    var body: some View {
        RoundedRectangle(cornerRadius: 24)
            .fill(down ? Color.accentColor : Color.accentColor.opacity(0.15))
            .overlay {
                VStack(spacing: 6) {
                    Image(systemName: "hand.tap.fill").font(.system(size: 40))
                    Text("Toca aquí o cualquier tecla del piano")
                        .font(.subheadline.weight(.semibold))
                    Text("Toque corto en negras y corcheas; mantén blancas y redondas")
                        .font(.caption)
                        .opacity(0.8)
                }
                .foregroundStyle(down ? Color.white : Color.accentColor)
            }
            .frame(height: 170)
            // Toques de UIKit: responden al instante (un gesto de SwiftUI espera a ver si es arrastre).
            .overlay {
                TouchSurface { isDown, time in
                    down = isDown
                    onChange(isDown, time)
                }
            }
            .accessibilityLabel("Tocar el ritmo")
    }
}

/// Superficie que avisa al tocar y al soltar con la hora exacta del toque.
struct TouchSurface: UIViewRepresentable {
    let onChange: (Bool, TimeInterval) -> Void

    func makeUIView(context: Context) -> TouchView {
        let view = TouchView()
        view.backgroundColor = .clear
        view.isMultipleTouchEnabled = false
        view.onChange = onChange
        return view
    }

    func updateUIView(_ view: TouchView, context: Context) {
        view.onChange = onChange
    }

    final class TouchView: UIView {
        var onChange: ((Bool, TimeInterval) -> Void)?
        private var isDown = false

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            guard !isDown, let touch = touches.first else { return }
            isDown = true
            onChange?(true, touch.timestamp)
        }

        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
            release(touches.first?.timestamp)
        }

        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
            release(touches.first?.timestamp)
        }

        private func release(_ time: TimeInterval?) {
            guard isDown else { return }
            isDown = false
            onChange?(false, time ?? ProcessInfo.processInfo.systemUptime)
        }
    }
}


/// Modo "Nombre": G  D  C-E-G  B… con el color de cada nota; la actual subrayada.

struct NoteNamesView: View {
    let session: PracticeSession

    var body: some View {
        let s = session.settings
        let voices = session.exercise.voices
        let current = session.currentIndex
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 14) {
                // Cada momento: sus notas (de las dos manos) de aguda a grave, p. ej. "E-C".
                ForEach(session.onsets.indices, id: \.self) { i in
                    let refs = session.onsets[i].refs
                    let notes = refs.flatMap { voices[$0.voice].events[$0.index].notes }.sorted { $0.midi > $1.midi }
                    Text(notes.map { $0.name(s.naming, octave: s.exactOctave) }.joined(separator: "-"))
                        .foregroundStyle(refs.first.flatMap { session.color(voice: $0.voice, index: $0.index) } ?? .primary)
                        .underline(i == current)
                }
            }
            .font(.system(size: 34, weight: .bold, design: .rounded))
            .padding(.horizontal, 4)
        }
        .frame(height: 50)
    }
}

/// Resultado de una sesión de nivel. stars = nil: no cuenta (sesión incompleta o facilitada).
struct LevelOutcome: Equatable {
    let stars: Int?
    /// Lo que se abrió con este resultado.
    let unlocked: String?
    let note: String?
}

struct ResultsView: View {
    let session: PracticeSession
    var level: Int? = nil
    var outcome: LevelOutcome? = nil
    var piece: Piece? = nil
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let results = session.results
        let timed = results.filter(\.timed)
        let all = timed.flatMap(\.judgments)
        let onTime = all.filter(\.isClean).count
        let free = results.compactMap(\.secondsPerNote)
        let clean = results.filter(\.clean).count
        let failures = results.reduce(0) { total, result in
            total + result.errors + result.judgments.filter { [.wrongNote, .miss, .retried].contains($0) }.count
        }

        List {
            if let level, let outcome {
                Section {
                    VStack(spacing: 8) {
                        Text(Level.label(level)).font(.headline)
                        if let stars = outcome.stars {
                            StarsView(count: stars, size: 34)
                            Text(stars > 0 ? "¡Lección superada!" : "Aún no")
                                .font(.title3.bold())
                        }
                        if let unlocked = outcome.unlocked {
                            Label(unlocked, systemImage: "lock.open.fill")
                                .foregroundStyle(.green)
                        }
                        if let note = outcome.note {
                            Text(note).font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                }
            }

            Section {
                LabeledContent("Puntaje", value: "\(session.score)")
                LabeledContent("Mejor racha", value: "\(session.bestStreak)")
                LabeledContent("Ejercicios perfectos", value: "\(clean)/\(results.count)")
                LabeledContent("Fallos", value: "\(failures)")
                if !free.isEmpty {
                    LabeledContent("Tiempo por nota", value: String(format: "%.1f s", free.reduce(0, +) / Double(free.count)))
                }
                if !all.isEmpty {
                    LabeledContent("Notas a tiempo", value: "\(onTime * 100 / all.count)%")
                    LabeledContent("Adelantadas / atrasadas", value: "\(all.filter { $0 == .early }.count) / \(all.filter { $0 == .late }.count)")
                    LabeledContent("Soltadas antes (½)", value: "\(all.filter { $0 == .short }.count)")
                }
            }
            .monospacedDigit()

            if !results.isEmpty {
                Section("Ejercicios") {
                    ForEach(results) { result in
                        HStack(spacing: 8) {
                            Text(session.settings.rhythmOnly ? "♩" : result.exercise.clefLabel)

                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .frame(width: 28, alignment: .leading)
                            Text(session.settings.rhythmOnly ? "Ritmo en \(result.exercise.meter.rawValue)"
                                 : result.exercise.label(session.settings.naming))
                                .lineLimit(1)
                            if result.usedHint {
                                Image(systemName: "speaker.wave.2.fill").font(.caption).foregroundStyle(.secondary)
                            }
                            if result.timed {
                                Image(systemName: "metronome").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if result.timed {
                                Text("\(result.onTime)/\(result.judgments.count)")
                                    .foregroundStyle(result.clean ? .green : .orange)
                            } else if result.errors > 0 {
                                Text("\(result.errors) ✕").foregroundStyle(.red)
                            }
                            Text("+\(result.points)").foregroundStyle(.yellow)
                        }
                        .monospacedDigit()
                    }
                }
            }

            Section {
                Button { session.restart() } label: {
                    Label(piece != nil ? "Tocar la obra otra vez" : "Practicar otra vez", systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity)
                }
                if level != nil {
                    Button { dismiss() } label: {
                        Label("Volver al camino", systemImage: "map")
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
    }
}
