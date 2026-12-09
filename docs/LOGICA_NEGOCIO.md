# Lógica de negocio (v2 implementada)

La especificación vigente es `docs/LOGICA_NEGOCIO - Copy.md` (v2.0: 8 grados, 60 lecciones, métodos Bastien / ABRSM / Faber). Este archivo resume cómo está implementada en el código y qué falta.

## Dónde está cada cosa

| Parte | Archivo |
|---|---|
| Catálogo de grados y lecciones (R, T, Q, L, E) | `PianoReader/Core/Levels.swift` |
| Progreso, estrellas y desbloqueo | `PianoReader/Core/Progress.swift` |
| Llaves tonales (escalas, tríadas, cadencias) | `PianoReader/Core/KeyLessons.swift` |
| Banco de preguntas de teoría por grado | `PianoReader/Core/Quiz.swift` |
| Generador de ritmo y lectura | `PianoReader/Core/Rhythm.swift`, `Composer.swift` |
| Evaluación (tolerancias, mantener, puntos) | `PianoReader/Core/PracticeSession.swift` |
| Examen de grado (15/35/50) | `PianoReader/Features/ExamView.swift` |

Números internos: L n = n, R n = 100+n, T n = 200+n, Q n = 300+n, E n = 400+n. El progreso se guarda en `gradePathStars` (el del camino Czerny anterior no se migra).

## Reglas

- Aprobar = 1 estrella: 75% de los puntos (88% ★★, 96% ★★★). Teoría: % de aciertos. Llaves tonales: ✔ al tocar todos los pasos.
- Examen: 0.15·teoría + 0.35·primera vista + 0.50·obra (% de notas bien); 80/90/97%.
- Tolerancias: G1–2 ±75/±150 ms (ventana 280 ms); G3+ ±60/±125 ms (240 ms). Latencia MIDI configurable.
- Mantener: ≤ 1 pulso 50%; ≥ 2 pulsos 75%; legato hasta 0.12 s antes de la siguiente. Nota de más −3.
- Tempo y compás fijos por sesión; con rango (bpmRange / compoundBpmRange) se sortea al empezar.
- Tiempo de lectura (scan) antes de cada ejercicio nuevo; nombres en la nota los primeros N ejercicios.
- Entrenamiento por grado: lección del grado al azar (las últimas pesan más), sin estrellas.

## Pendiente

Staccato/tenuto, dinámicas por velocidad, 8va, polifonía en una mano, séptimas y adornos al teclado, modulación, doble puntillo, dosillos, fusas, alteraciones de cortesía, obras nuevas de repertorio (Bartók, etc.; hoy son Czerny Op. 599). Cada lección muestra lo suyo en "Próximamente".
