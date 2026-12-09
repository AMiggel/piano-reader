import Foundation
import Observation

/// Progreso del camino: estrellas (0–3) por lección. Una lección se aprueba con 1 estrella
/// (las llaves tonales, con ✔ al completarlas) y eso abre la siguiente.
@Observable
final class ProgressStore {
    /// Clave nueva para el camino de 8 grados: el progreso del camino anterior (Czerny) no aplica.
    private static let key = "gradePathStars"

    private(set) var stars: [Int: Int] {
        didSet { Self.save(stars, Self.key) }
    }

    init() {
        stars = Self.load(Self.key)
    }

    private static func save(_ value: [Int: Int], _ key: String) {
        if let data = try? JSONEncoder().encode(value) { UserDefaults.standard.set(data, forKey: key) }
    }

    private static func load(_ key: String) -> [Int: Int] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let saved = try? JSONDecoder().decode([Int: Int].self, from: data) else { return [:] }
        return saved
    }

    /// Estrellas de ritmo, teoría y lectura según el % de puntos de la sesión.
    static func stars(ratio: Double) -> Int {
        switch ratio {
        case 0.96...: 3
        case 0.875...: 2
        case 0.75...: 1
        default: 0
        }
    }

    /// Estrellas del examen de grado según la nota ponderada (15% teoría, 35% primera vista, 50% obra).
    static func examStars(score: Double) -> Int {
        switch score {
        case 0.97...: 3
        case 0.9...: 2
        case 0.8...: 1
        default: 0
        }
    }

    static let passText = "Para pasar: 75% de los puntos (★), 88% (★★), 96% (★★★)."
    static let examPassText = "Para aprobar el grado: 80% (★), 90% (★★), 97% (★★★)."

    func stars(for level: Int) -> Int { stars[level] ?? 0 }

    func isPassed(_ level: Int) -> Bool { stars(for: level) > 0 }

    func isUnlocked(_ level: Int) -> Bool {
        if isPassed(level) { return true }
        guard let previous = Level.previous(before: level) else { return true } // la primera está abierta
        return isPassed(previous.number)
    }

    /// La lección que toca: la primera abierta sin terminar (o la última).
    var currentLevel: Int {
        Level.ordered.first { isUnlocked($0.number) && !isPassed($0.number) }?.number
            ?? Level.ordered.last?.number ?? 1
    }

    var currentGrade: Int { Level.number(currentLevel)?.grade ?? 1 }

    /// Las llaves tonales no dan estrellas (✔).
    var totalStars: Int {
        stars.filter { Level.number($0.key)?.kind != .key }.values.reduce(0, +)
    }
    var maxStars: Int { Level.ordered.filter { $0.kind != .key }.count * 3 }

    /// Guarda el mejor resultado. Devuelve true si con esto se abrió la lección siguiente.
    @discardableResult
    func record(level: Int, stars earned: Int) -> Bool {
        let next = Level.next(after: level)?.number
        let before = next.map(isUnlocked) ?? true
        if earned > stars(for: level) { stars[level] = earned }
        let after = next.map(isUnlocked) ?? true
        return !before && after
    }

    func reset() {
        stars = [:]
    }
}
