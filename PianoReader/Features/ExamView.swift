import SwiftUI

/// Examen de grado en tres partes: teoría rápida (15%), primera vista (35%) y obra (50%).
struct ExamView: View {
    @Environment(SettingsStore.self) private var store
    @Environment(ProgressStore.self) private var progress
    @Environment(\.dismiss) private var dismiss
    let level: Level

    private enum Stage: Int { case intro, quiz, sight, piece, done }
    @State private var stage: Stage = .intro
    @State private var quiz = 0.0
    @State private var sight = 0.0
    @State private var piece = 0.0
    @State private var stars: Int?
    @State private var opened = false
    @State private var attempt = UUID()

    private var score: Double { quiz * 0.15 + sight * 0.35 + piece * 0.5 }

    var body: some View {
        Group {
            switch stage {
            case .intro: intro
            case .quiz:
                QuizView(grade: level.grade, count: 3) { ratio in
                    quiz = ratio
                    stage = .sight
                }
                .id(attempt)
            case .sight:
                PracticeView(settings: Level.sightReading(grade: level.grade, from: store.settings)) { ratio in
                    sight = ratio
                    stage = .piece
                }
                .id(attempt)
            case .piece:
                PracticeView(settings: pieceSettings, piece: level.pieceData) { ratio in
                    piece = ratio
                    finish()
                }
                .id(attempt)
            case .done: results
            }
        }
        .navigationTitle(level.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// La obra se toca con el tempo y las ayudas de la última lectura del grado.
    private var pieceSettings: PracticeSettings {
        let last = Level.nodes(.reading, grade: level.grade).last
        var settings = last?.settings(from: store.settings) ?? store.settings
        settings.level = 0
        settings.clef = .both
        settings.exactOctave = true
        settings.scanSeconds = 0
        settings.namesFirst = 0
        settings.bpmRange = nil
        settings.compoundBpmRange = nil
        settings.metronome = true
        settings.bpm = last?.bpm ?? last?.bpmRange?.lowerBound ?? 60
        return settings
    }

    private func finish() {
        let earned = ProgressStore.examStars(score: score)
        stars = earned
        opened = progress.record(level: level.number, stars: earned)
        stage = .done
    }

    private var intro: some View {
        List {
            Section {
                ForEach(level.details, id: \.self) { Text($0) }
            }
            Section {
                Button {
                    attempt = UUID()
                    stage = .quiz
                } label: {
                    Label("Empezar el examen", systemImage: "graduationcap.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
            }
        }
    }

    private var results: some View {
        List {
            Section {
                VStack(spacing: 8) {
                    Text("\(Int((score * 100).rounded()))%").font(.largeTitle.bold())
                    StarsView(count: stars ?? 0, size: 34)
                    Text((stars ?? 0) > 0 ? "¡Grado \(level.grade) aprobado!" : "Aún no").font(.title3.bold())
                    if opened, let next = Level.next(after: level.number) {
                        Label("Abriste \(next.label)", systemImage: "lock.open.fill").foregroundStyle(.green)
                    }
                    if (stars ?? 0) == 0 {
                        Text(ProgressStore.examPassText).font(.footnote).foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
            }
            Section {
                LabeledContent("Teoría (15%)", value: percent(quiz))
                LabeledContent("Primera vista (35%)", value: percent(sight))
                LabeledContent("Obra (50%)", value: percent(piece))
            }
            .monospacedDigit()
            Section {
                Button {
                    attempt = UUID()
                    stage = .quiz
                } label: {
                    Label("Repetir el examen", systemImage: "arrow.counterclockwise").frame(maxWidth: .infinity)
                }
                Button { dismiss() } label: {
                    Label("Volver al camino", systemImage: "map").frame(maxWidth: .infinity)
                }
            }
        }
    }

    private func percent(_ value: Double) -> String { "\(Int((value * 100).rounded()))%" }
}
