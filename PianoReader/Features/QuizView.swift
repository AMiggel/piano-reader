import SwiftUI

/// Tarjetas de teoría: una pregunta por pantalla, se responde tocando una opción. Sin piano.
struct QuizView: View {
    @Environment(SettingsStore.self) private var store
    @Environment(ProgressStore.self) private var progress
    @Environment(\.dismiss) private var dismiss
    let grade: Int
    /// Lección del camino (nil = entrenamiento, sin estrellas).
    var level: Int? = nil
    var count = 8
    /// Parte de un examen: entrega el % de aciertos en vez de guardar estrellas.
    var onFinish: ((Double) -> Void)? = nil

    @State private var questions: [QuizQuestion] = []
    @State private var index = 0
    @State private var chosen: Int?
    @State private var correct = 0
    @State private var outcome: LevelOutcome?
    @State private var finished = false

    var body: some View {
        Group {
            if finished && onFinish == nil {
                results
            } else if let q = questions.indices.contains(index) ? questions[index] : nil {
                card(q)
            } else {
                ProgressView()
            }
        }
        .navigationTitle(level.map { Level.label($0) } ?? "Teoría · Grado \(grade)")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { if questions.isEmpty { start() } }
    }

    private func start() {
        questions = QuizBank.questions(grade: grade, count: count, naming: store.settings.naming)
        index = 0
        chosen = nil
        correct = 0
        outcome = nil
        finished = false
    }

    private func card(_ q: QuizQuestion) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ProgressView(value: Double(index), total: Double(questions.count))
                Text("Pregunta \(index + 1) de \(questions.count)")
                    .font(.caption).foregroundStyle(.secondary)
                if let staff = q.staff {
                    RhythmStaffView(exercise: staff, colors: [], playhead: nil, hideMeter: true)
                        .frame(height: 160)
                        .clipped()
                        .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
                }
                Text(q.prompt).font(.title3.bold())
                ForEach(q.options.indices, id: \.self) { i in
                    Button { answer(i, q) } label: {
                        HStack {
                            Text(q.options[i]).multilineTextAlignment(.leading)
                            Spacer()
                            if let chosen, i == q.answer {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                            } else if chosen == i {
                                Image(systemName: "xmark.circle.fill").foregroundStyle(.red)
                            }
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(background(i, q), in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .disabled(chosen != nil)
                }
                if chosen != nil {
                    if !q.explanation.isEmpty {
                        Text(q.explanation).font(.callout).foregroundStyle(.secondary)
                    }
                    Button(action: next) {
                        Text(index + 1 < questions.count ? "Siguiente" : "Terminar")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding()
        }
        .sensoryFeedback(.success, trigger: correct)
    }

    private func background(_ i: Int, _ q: QuizQuestion) -> Color {
        guard let chosen else { return Color.accentColor.opacity(0.1) }
        if i == q.answer { return .green.opacity(0.2) }
        return i == chosen ? .red.opacity(0.2) : Color.gray.opacity(0.08)
    }

    private func answer(_ i: Int, _ q: QuizQuestion) {
        chosen = i
        if i == q.answer { correct += 1 }
    }

    private func next() {
        chosen = nil
        if index + 1 < questions.count {
            index += 1
            return
        }
        let ratio = Double(correct) / Double(max(questions.count, 1))
        finished = true
        if let onFinish { onFinish(ratio); return }
        guard let level else { return }
        let stars = ProgressStore.stars(ratio: ratio)
        let opened = progress.record(level: level, stars: stars)
        outcome = LevelOutcome(stars: stars, unlocked: opened ? "Abriste \(Level.next(after: level)?.label ?? "la siguiente")" : nil,
                               note: stars == 0 ? ProgressStore.passText : nil)
    }

    private var results: some View {
        List {
            Section {
                VStack(spacing: 8) {
                    Text("\(correct) de \(questions.count) bien").font(.title2.bold())
                    if let stars = outcome?.stars { StarsView(count: stars, size: 30) }
                    if let unlocked = outcome?.unlocked {
                        Label(unlocked, systemImage: "lock.open.fill").foregroundStyle(.green)
                    }
                    if let note = outcome?.note {
                        Text(note).font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            }
            Section {
                Button { start() } label: {
                    Label("Otra ronda", systemImage: "arrow.counterclockwise").frame(maxWidth: .infinity)
                }
                Button { dismiss() } label: {
                    Label("Volver", systemImage: "map").frame(maxWidth: .infinity)
                }
            }
        }
    }
}
