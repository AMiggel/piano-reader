# Lectura de piano (iOS)

App SwiftUI (iOS 17) para practicar lectura de partituras en el piano: camino de 8 grados con ritmo, llaves tonales, teoría, lectura guiada y exámenes; muestra compases con figuras, notas sueltas, intervalos o tríadas, en clave de sol o de fa, y tú los tocas en tu piano (MIDI por USB o Bluetooth) o en el teclado en pantalla.

## Generar el proyecto

```bash
brew install xcodegen
xcodegen generate
open PianoReader.xcodeproj
```

En Xcode elige tu Team en Signing. Bundle id: `com.amiguel.pianoreader`.

## Camino (8 grados, 60 lecciones)

Basado en métodos reales (ver `docs/LOGICA_NEGOCIO - Copy.md`, especificación v2.0). Cada lección aprobada abre la siguiente.

| Tipo | Qué es | Se aprueba |
|---|---|---|
| R1–R12 Ritmo | Una línea sin alturas; cualquier tecla o el botón de la pantalla | 75% de puntos |
| T1–T12 Llave tonal (Bastien) | Escalas, tríadas y cadencias de la tonalidad nueva, a tu ritmo, con nombres | ✔ al completarla |
| Q1–Q8 Teoría (ABRSM) | 8 tarjetas de preguntas sobre la partitura, sin piano | 75% de aciertos |
| L1–L24 Lectura guiada | Ejercicios generados con las tonalidades, figuras y compases del grado | 75% de puntos |
| E1–E8 Examen | Teoría (3 preguntas, 15%) + primera vista (4 compases, 6 en G7–G8, 15 s para mirar, una sola vez, 35%) + obra (50%) | 80% ponderado |

Estrellas: 75 / 88 / 96 % de los puntos (examen: 80 / 90 / 97 %).

Grados: 1 Principiante absoluto (Do M) · 2 Principiante (Sol M, Fa M, La m) · 3 Principiante avanzado (Re m, Mi m) · 4 Intermedio I (Re M, Si♭ M, La M) · 5 Intermedio II (Mi M, Mi♭ M, Sol m, Do m) · 6 Intermedio avanzado (La♭ M, Fa m, Fa♯ m, Do♯ m) · 7 Avanzado I (Si M, Re♭ M) · 8 Avanzado II (todas).

En la pantalla principal también: **Entrenamiento** (lectura, ritmo o teoría de un grado al azar, sin estrellas), **Repertorio** (obras de corrido), **Personalizada** y, sin piano conectado, **Practicar sin piano** (solo ritmo y teoría hasta tu grado).

## Reglas de evaluación

- Tolerancias: Grados 1–2 perfecta ±75 ms, bien ±150 ms; desde el Grado 3 ±60 / ±125 ms.
- Mantener: figuras de hasta un pulso, 50% de su valor; de dos pulsos o más, 75%; en legato hasta 0.12 s antes de la siguiente.
- Nota de más: −3 puntos.
- Compases compuestos (6/8, 9/8, 12/8) con pulso de negra con puntillo (♩. en el tempo); 3/8, 5/8 y 7/8 con pulso de corchea; 2/2 y 3/2 de blanca.
- Primera vista con tiempo de lectura antes de cada ejercicio nuevo (5–15 s según la lección).
- Nombre dentro de la nota en los primeros 5 ejercicios de L1–L2.

## Ajustes

- Latencia del teclado MIDI (Bluetooth): se resta a cada nota.
- Nombres de notas (C D E / Do Re Mi) y de figuras (Negra / Crotchet / Quarter).
- Volumen y sonido del metrónomo.
- Práctica personalizada: mano, tonalidades (mayores y menores), figuras, compases, tempo, líneas adicionales, alteraciones.

## Pendiente (no se evalúa todavía)

Staccato/tenuto, dinámicas (velocidad), signo 8va, polifonía de dos voces en una mano, acordes de séptima y adornos al teclado, modulación, doble puntillo, dosillos, fusas, alteraciones de cortesía y obras nuevas de repertorio (Bartók, etc.). El repertorio actual son obras de Czerny Op. 599 (los exámenes usan Nos. 1, 10, 21, 39, 32, 36, 47 y 94).

## Créditos

Sonido de piano: "Upright Piano KW" de [FreePats](https://freepats.zenvoid.org/Piano/acoustic-grand-piano.html), dominio público (CC0).
