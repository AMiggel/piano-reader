# Lectura Piano: Especificación Pedagógica, Teórica y Funcional Completa (v2.0)

Documento maestro de arquitectura pedagógica, reglas de grabado musical y lógica de evaluación de la app. Integra tres pilares:

1. **Progresión Tonal y Motriz (Estilo Bastien):** Avance por grupos de tonalidades, escalas (*pentascales* a octava completa) y enlaces armónicos (`I – IV – V7 – I`).
2. **Estándar de Lectura a Primera Vista (ABRSM Piano Sight-Reading, Grados 1–8):** Cuenta atrás de escaneo visual, continuidad de pulso y solapamiento de claves.
3. **Currículo Oficial de Teoría y Grabado Musical (ABRSM *Discovering Music Theory*, Grados 1–5):** Reglas estrictas de agrupación de barras/silencios y micro-retos interactivos de *Teoría en Contexto* jugables sin piano conectado.



---

## 1. Qué es la app y sus 5 tipos de lecciones

* **Plataforma y entrada:** App iOS/iPadOS conectada al piano por **MIDI** (USB o Bluetooth). Incluye **modo táctil sin piano** para lecciones de ritmo y teoría visual (ideal para practicar fuera de casa).
* **Qué evalúa al piano:** Altura exacta (nota y octava), precisión rítmica con metrónomo, duración mantenida (figuras largas, *legato*, *staccato*, *tenuto*) y dinámica básica (*velocity* MIDI).
* **Los 5 tipos de nodos del Camino:**
1. **Ritmo (`R` — Jugable con o sin piano):** Una sola línea rítmica sin alturas. Cualquier tecla MIDI o toque en el botón de pantalla es válido. Presenta figuras y compases antes de llevarlos al pentagrama.
2. **Llave Tonal (`T` — Estilo Bastien, al piano):** Micro-lección fija al estrenar tonalidad. El alumno toca la escala y sus acordes primarios (`I – IV – V7 – I`) para mapear las teclas blancas y negras en los dedos.
3. **Teoría en Contexto (`Q` — Jugable sin piano, estilo ABRSM):** Reto visual rápido de 5 preguntas interactivas sobre una partitura en pantalla (identificar tonalidad/armadura, grados de escala, intervalos, signos dinámicos/tempo o notas equivalentes en otra clave).


4. **Lectura Guiada (`L` — Al piano):** Ejercicios generados algorítmicamente (1, 2 o 4 compases) con reglas armónicas y de grabado musical ABRSM.
5. **Examen de Grado (`E` — Al piano):** Cierra cada grado en tres partes breves: 3 preguntas rápidas de escaneo teórico (`Music in Context`), una prueba de Primera Vista pura (4–8 compases inéditos tras 15 s de escaneo silencioso) y una obra real de repertorio tocada de corrido.





---

## 2. Arquitectura de Pantallas

1. **Camino Principal (8 Grados, 60 Nodos):** Recorrido lineal con botón **Continuar**. Si la app detecta que **no hay piano MIDI conectado**, ofrece un filtro rápido *"Practicar sin piano"* que permite adelantar o repasar nodos `R` (Ritmo) y `Q` (Teoría) desde el iPhone en cualquier lugar.
2. **Entrenamiento (Práctica Libre unificada):**
* *Lectura por Grado:* Bolsa mixta ponderada con todas las unidades `L` del grado elegido (20 ejercicios, sin estrellas).
* *Ritmo por Grado:* Bolsa mixta de los nodos `R` del grado elegido.
* *Quiz Visual (Teoría ABRSM):* Flashcards y preguntas de *Music in Context* por grado (armaduras, intervalos, términos italianos, líneas adicionales y agrupación rítmica).


* *Práctica Personalizada:* Acceso directo a todos los interruptores manuales del generador.


3. **Biblioteca de Repertorio:** Colección de obras reales desbloqueadas en los exámenes (`E`) para rejugarlas buscando las 3 estrellas o subiendo el tempo.
4. **Configuración (⚙︎):** Conexión MIDI, calibración de latencia Bluetooth (ms), nomenclatura de notas (`Do Re Mi` / `C D E`) y de figuras (*Negra/Corchea* vs *Crotchet/Quaver* vs *Quarter/8th*), volumen del metrónomo y gestión de progreso.



---

## 3. El Camino Completo: 8 Grados (60 Nodos)

*Importante distinción pedagógica aplicada:* En los libros de ABRSM, la **Teoría escrita** introduce conceptos (como semicorcheas en Grado 1 o tresillos y `3/2` en Grado 2) antes de que los dedos de un principiante puedan leerlos a dos manos a primera vista. Por ello, los nodos `Q` enseñan a **reconocerlos visualmente** siguiendo el temario teórico oficial, mientras que los nodos `L` los exigen **al teclado** en el grado motriz adecuado.

### Resumen del recorrido por Grado

| Grado | Nivel práctico | Tonalidades activas al teclado | Secuencia exacta de nodos |
| --- | --- | --- | --- |
| **Grado 1** | Principiante absoluto | Do Mayor | `R1 → T1 → L1 → L2 → Q1 → R2 → L3 → E1` |
| **Grado 2** | Principiante | Sol M, Fa M, La m | `L4 → R3 → T2 → L5 → T3 → L6 → Q2 → E2` |
| **Grado 3** | Principiante avanzado | Re m, Mi m (+ solapamiento claves) | `R4 → T4 → L7 → L8 → T5 → L9 → Q3 → E3` |
| **Grado 4** | Intermedio I | Re M, Sib M, La M | `R5 → T6 → L10 → R6 → T7 → L11 → L12 → Q4 → E4` |
| **Grado 5** | Intermedio II | Mi M, Mib M, Sol m, Do m | `R7 → T8 → L13 → T9 → L14 → L15 → Q5 → E5` |
| **Grado 6** | Intermedio avanzado | Lab M, Fa m, Fa# m, Do# m | `R8 → T10 → L16 → R9 → L17 → L18 → Q6 → E6` |
| **Grado 7** | Avanzado I | Si M, Reb M y relativas | `R10 → T11 → L19 → L20 → L21 → Q7 → E7` |
| **Grado 8** | Avanzado II (Primera vista) | Todas (7♭ a 7♯) + cromático | `R11 → T12 → L22 → R12 → L23 → L24 → Q8 → E8` |

---

### 3.1 Nodos de Ritmo (`R1` – `R12`)

*Reglas comunes:* 2 compases por ejercicio · 12 ejercicios por sesión · Metrónomo activo · Compás y tempo fijos por sesión. `R1–R5` repiten compás si fallas; `R6–R12` continúan sin detenerse.

| Nodo | Grado | Título | Figuras y silencios activos | Compases | Pulso de referencia |
| --- | --- | --- | --- | --- | --- |
| **R1** | G1 | Pulso de negra | Negra, blanca, redonda | 4/4 (`C`) | `♩ = 60–72` (*Adagio*) |
| **R2** | G1 | Silencios y 3/4 | + Silencios de negra, blanca y compás completo | 4/4, 3/4 | `♩ = 66–80` (*Adagio/Andante*) |
| **R3** | G2 | Subdivisión binaria | + Corcheas por parejas y blanca con puntillo | 2/4, 3/4, 4/4 | `♩ = 70–88` (*Andante*) |
| **R4** | G3 | Puntillo y ligaduras | + Negra con puntillo + corchea (`♩. ♪`), ligaduras | 2/4, 3/4, 4/4 | `♩ = 72–92` (*Andante*) |
| **R5** | G4 | Semicorcheas | + 4 semicorcheas (`♬♬`), silencios de corchea/semicorchea | 2/4, 3/4, 4/4 | `♩ = 56–72` *(reducido por subdivisión)* |
| **R6** | G4 | Pulso de corchea y compuesto | Células de `3/8` y `6/8`, silencios con puntillo (`𝄽.`, `𝄾.`) | 3/8, 6/8 | `♪ = 108` en 3/8 · **`♩. = 48–63`** en 6/8 |
| **R7** | G5 | Células mixtas y saltillo | + `♪♬`, `♬♪`, saltillo (`♪. ♬`) y síncopa (`♪ ♩ ♪`) | 2/4, 3/4, 4/4, 6/8 | `♩ = 72–88` / `♩. = 52–66` |
| **R8** | G6 | Tresillos | + Tresillos de corchea y de negra (incl. silencios dentro del tresillo) | 2/4, 3/4, 4/4 | `♩ = 76–96` (*Andante/Moderato*) |
| **R9** | G6 | Pulso de blanca y compuestos | Pulso de blanca (`2/2` o `¢`, `3/2`) y compuestos (`9/8`, `12/8`) | 2/2, 3/2, 9/8, 12/8 | `𝅗𝅥 = 56–72` / `♩. = 56–72` |
| **R10** | G7 | Doble puntillo y dosillos | + Doble puntillo, dosillos en 6/8 y síncopas entre compases | Todos los anteriores | `♩ = 88–108` (*Moderato*) |
| **R11** | G8 | Tempos vivos y fusas | + Fusas simples en tempos lentos o células ágiles en rápidos | 2/4, 3/4, 4/4, 2/2, 6/8 | `♩ = 116–148` (*Allegro/Vivace*) |
| **R12** | G8 | Compases irregulares | Todas las figuras y divisiones irregulares | 5/4, 7/4, 5/8, 7/8 | `♩ = 84–112`

 |

---

### 3.2 Nodos de Llave Tonal (`T1` – `T12`)

*Reglas comunes:* Ejercicios guiados de mapeo físico en el teclado (4–6 pasos fijos, sin penalización de estrellas).

| Nodo | Grado | Tonalidades desbloqueadas | Qué toca el alumno en el teclado |
| --- | --- | --- | --- |
| **T1** | G1 | **Do Mayor** | Pentascale (Do–Sol) MD y MI + tríada de tónica (`1-3-5`) en estado fundamental. |
| **T2** | G2 | **Sol Mayor (1♯)** | Identificar `Fa♯` en armadura · Pentascale Sol–Re + tríada de tónica y enlace `I – V7 – I`. |
| **T3** | G2 | **Fa Mayor (1♭) y La menor** | Identificar `Si♭` y **7º grado elevado (`Sol♯`)** en La menor armónica · Pentascales y tríadas. |
| **T4** | G3 | **Escalas de 1 octava (Do, Sol, Fa)** | Paso del pulgar (1 octava ascendente y descendente) + cadencia `I – IV – V7 – I`. |
| **T5** | G3 | **Re m (1♭) y Mi m (1♯) armónicas** | Escalas menores armónicas de 1 octava (`Do♯` en Re m, `Re♯` en Mi m) + tríadas menores. |
| **T6** | G4 | **Re M (2♯) y Sib M (2♭)** | Escalas de 1 octava, arpegios cortos y primeras **inversiones** de la tríada. |
| **T7** | G4 | **La Mayor (3♯)** | Escala de 1 octava (`Fa♯, Do♯, Sol♯`) + enlaces armónicos cercanos. |
| **T8** | G5 | **Mi M (4♯) y Fa# m (arm./mel.)** | Escala mayor y comparación entre menor armónica y **menor melódica**. |
| **T9** | G5 | **Mib M (3♭), Do m y Sol m** | Escalas de 1 octava (armónica y melódica) + dominante con séptima completa. |
| **T10** | G6 | **Lab M (4♭), Fa m, Do# m + Cromática** | Escalas de 4 alteraciones + **escala cromática** de 1 octava. |
| **T11** | G7 | **Si M (5♯), Reb M (5♭) y relativas** | Escalas de 5 alteraciones + tríadas primarias `I, IV, V` e inversiones (`a, b, c`). |
| **T12** | G8 | **Fa# M (6♯) / Solb M (6♭)** | Equivalencia enarmónica en el teclado y reconocimiento de cadencias (perfecta, plagal, imperfecta).

 |

---

### 3.3 Nodos de Teoría en Contexto (`Q1` – `Q8` — Modo Visual sin Piano)

Basados directamente en los ejercicios y exámenes de *Discovering Music Theory* (ABRSM Grados 1 a 5). Son sesiones rápidas de **8 tarjetas interactivas** (tocar la pantalla, seleccionar compás o marcar notas en el pentagrama):

| Nodo | Grado | Qué evalúa visualmente (Inspirado en ABRSM Theory) |
| --- | --- | --- |
| **Q1** | G1 | **Fundamentos G1:** Semitonos y tonos en teclado gráfico (`T-T-S-T-T-T-S`), regla de alteraciones que duran todo el compás (y solo en esa misma línea/espacio), diferencia visual entre ligadura de prolongación (*tie*) y de expresión (*slur*), y términos básicos (`p, f, mf, mp, cresc., dim., legato, staccato, andante, allegro`). |
| **Q2** | G2 | **Armaduras e Intervalos G1:** Posición correcta de sostenidos/bemoles en armadura (Do, Sol, Fa), grados de la escala (`1º–8º`), contar intervalos sobre la tónica (`2ª` a `8ve`), identificar tríadas de tónica y detectar barras bien o mal agrupadas en `2/4, 3/4, 4/4`. |
| **Q3** | G3 | **Líneas adicionales y Solapamiento de Claves (ABRSM G2 Cap. 1):** Identificar notas con hasta 2 líneas adicionales y reconocer **la misma altura exacta escrita en Clave de Sol vs. Clave de Fa** (rango compartido `Sol3–Fa4`). |
| **Q4** | G4 | **Escalas Menores Armónicas y Términos G2:** Relativas mayores/menores (6º grado o 3 semitonos abajo), encontrar el 7º grado elevado en La m, Mi m y Re m, armaduras en zig-zag hasta `3♯/3♭` (Re, La, Sib, Mib) y signos nuevos (`fp`, acento fuerte `^`, *tenuto* `-`, *staccatissimo*, `8va`, *ritenuto, vivace, lento, grave, alla marcia*). |
| **Q5** | G5 | **Reescritura Métrica y Agrupación G2–G3:** Equivalencias en compases de blanca (`2/2, 3/2, 4/2`), de corchea (`3/8`) y compuestos (`6/8`), reescribir un ritmo al doble o mitad de valor, silencios correctos por compás y tresillos. |
| **Q6** | G6 | **Intervalos Cualitativos y Menor Melódica (ABRSM G3–G4):** Clasificar intervalos (Mayor, menor, Justo), diferencia entre menor armónica y melódica hasta `4♯/4♭`, y nombres técnicos de los grados (*tónica, supertónica, mediante, subdominante, dominante, submediante, sensible*). |
| **Q7** | G7 | **Enarmonía, Adornos y Acordes Primarios (ABRSM G4):** Doble sostenido (`𝄪`) y doble bemol (`𝄫`), equivalentes enarmónicos, identificar símbolos de adornos (trino, mordente, grupeto, apoyatura, *acciaccatura*) y acordes `I, IV, V`. |
| **Q8** | G8 | **Inversiones, Cadencias y Música en Contexto Avanzada (ABRSM G5):** Identificar acordes en estado fundamental (`a`), 1ª inversión (`b`) y 2ª inversión (`c`), reconocer cadencias (perfecta, plagal, imperfecta) y análisis integral de un pasaje de 8 compases.

 |

---

### 3.4 Unidades de Lectura al Piano (`L1` – `L24`)

*Reglas globales:*

* **Octava exacta:** **ON desde `L1**` (ancla la lectura a la geografía real del piano).
* **Nombre dentro de la nota:** **ON solo en los primeros 5 ejercicios de `L1` y `L2**`, luego **OFF permanente**.
* **Excepción Do Central y Re4 (Regla ABRSM G1):** `L1–L6` tienen *Líneas adicionales OFF*, pero permiten explícitamente el **Do central (`C4`)** en ambas claves y el **`Re4`** sobre el pentagrama en Clave de Fa.



| Unidad | Grado | Título | Mano | Rango / Mov. | Comp. x ej. | Tonalidades | Notas / Acordes | Figuras y Signos | Compases | BPM | Repite fallo | Escaneo previo |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **L1** | G1 | Mano derecha en Do | Der (Sol) | 5 dedos (Do4–Sol4) | 1 | Do M | Nota suelta | Negra, blanca, redonda | 4/4 | OFF | Sí | No |
| **L2** | G1 | Mano izquierda en Do | Izq (Fa) | 5 dedos (Do3–Sol3) | 1 | Do M | Nota suelta | Negra, blanca, redonda | 4/4 | OFF | Sí | No |
| **L3** | G1 | Manos alternadas | **Ambas (alt.)** | 5 dedos | 1 | Do M | Nota suelta | + Silencios | 4/4, 3/4 | **56** | Sí | No |
| **L4** | G2 | Dos manos simultáneas | **Ambas (sim.)** | 5 dedos | 1 | Do M | Nota + Intervalo (2ª/3ª) | Blancas/redondas MI + negras MD | 4/4, 3/4 | **58** | Sí | No |
| **L5** | G2 | Sol Mayor y corcheas | Ambas | 5 dedos | 1 | Sol M, Do M | + Tríada de tónica | + Corcheas y *legato* (*slur*) | 2/4, 3/4, 4/4 | **60** | Sí | No |
| **L6** | G2 | Fa Mayor y La menor | Ambas | 5 dedos | 1 | Fa M, La m | Nota, interv., tríada | + `Sol♯` sensible en La m | 2/4, 3/4, 4/4 | **62** | Sí | No |
| **L7** | G3 | Escala de octava y puntillo | Ambas | **1 Octava** | **2** | Do, Sol, Fa | + Intervalos hasta 6ª/8ve | + Puntillo (`♩. ♪`) y ligaduras (*ties*) | 2/4, 3/4, 4/4 | **64** | **No** | **5 s** |
| **L8** | G3 | Líneas adicionales y cruce central | Ambas | **2 lín. adic. (`Sol3–Fa4` compartido)** | 2 | Do, Sol, Fa, La m | Igual | + *Staccato* (`.`) y *Tenuto* (`-`) | 2/4, 3/4, 4/4 | **66** | No | 5 s |
| **L9** | G3 | Re menor y Mi menor | Ambas | 1 Octava + 2 lín. adic. | 2 | Re m, Mi m | Igual | + `Do♯` y `Re♯` accidentales | 2/4, 3/4, 4/4 | **68** | No | 5 s |
| **L10** | G4 | Re M, Sib M y semicorcheas | Ambas | Octava | 2 | Re M, Sib M | + Inversiones básicas | + **Semicorcheas (`♬♬`)** | 2/4, 4/4 | **56** | No | 5 s |
| **L11** | G4 | Pulso de corchea y 6/8 | Ambas | Libre (hasta 2 lín. adic.) | 2 | Do, Sol, Fa, Re, Sib | Igual | Células de **3/8 y 6/8** | **3/8, 6/8** | **`♩.=52`** | No | 5 s |
| **L12** | G4 | La Mayor, patrones y `8va` | Ambas | Libre + signo **`8va`** ocasional | 2 | La M (+ grupo 2) | Igual | Bajo de vals y Bajo Alberti | 3/4, 4/4, 6/8 | **70** | No | 5 s |
| **L13** | G5 | Mi Mayor y saltillo | Ambas | Libre | 2 | Mi M, Fa# m | + Acordes `I, IV, V7` | + `♪♬`, `♬♪`, **saltillo (`♪. ♬`)** | 2/4, 3/4, 4/4 | **72** | No | 6 s |
| **L14** | G5 | Mib M, Do m y Sol m | Ambas | Libre | 2 | Mib M, Do m, Sol m | Igual | + Síncopas básicas | 2/4, 4/4, 6/8 | **74** | No | 6 s |
| **L15** | G5 | Independencia y dinámicas | Ambas | Libre | 2 | Hasta 4♯ / 3♭ | Melodía puede pasar a MI | + Dinámicas **`p`, `f`, `fp`, acento (`>`)** | Todos | **76** | No | 6 s |
| **L16** | G6 | Lab Mayor y tresillos | Ambas | Libre (>2 lín. adic.) | 2 | Lab M, Fa m, Do# m | Igual | + **Tresillos** | 2/4, 3/4, 4/4 | **78** | No | 8 s |
| **L17** | G6 | Compases de blanca y cromatismo | Ambas | Libre | 2 | Hasta 4♯ / 4♭ | + Bordaduras cromáticas (25%) | + **`2/2 (¢)`, `3/2`, `9/8`, `12/8**` | 2/2, 3/2, 9/8, 12/8 | **80** | No | 8 s |
| **L18** | G6 | Iniciación polifónica | Ambas | Libre | 2 | Hasta 4♯ / 4♭ | **2 voces en 1 mano** (nota tenida) | Igual | Todos | **76** | No | 8 s |
| **L19** | G7 | 5 alteraciones y adornos simples | Ambas | Libre | 2 | Si M, Reb M y menores | + Acordes de 7ª y mordente/apoyatura | Contratiempos y ligaduras cruzadas | Todos | **82** | No | 10 s |
| **L20** | G7 | Textura coral e inversiones | Ambas | Libre | **4** | Hasta 5♯ / 5♭ | Acordes `Ia, Ib, Ic` y saltos de bajo | Igual | Todos | **84** | No | 10 s |
| **L21** | G7 | Modulaciones breves | Ambas | Libre | 4 | Modula a V o relativo | Igual | Cambios de dinámica/carácter | Todos | **88** | No | 10 s |
| **L22** | G8 | Agilidad y 6–7 alteraciones | Ambas | Libre | 4 | Todas (7♭ a 7♯) | Todas | Velocidad (*Allegro / Vivace*) | 2/4, 4/4, 2/2, 6/8 | **104** | No | 12 s |
| **L23** | G8 | Polirritmia y 5/4 | Ambas | Libre | 4 | Hasta 5♯ / 5♭ | Tresillos MD vs corcheas MI | + Compases **5/4 y 7/8** | Todos + irreg. | **84** | No | 12 s |
| **L24** | G8 | Primera vista total | Ambas | Libre (+ cambio clave ocasional) | 4 | Todas + cromatismo | Polifonía y armonía extendida | Todo el vocabulario | Todos | **92–116** | No | **15 s** |

---

### 3.5 Exámenes de Grado (`E1` – `E8`)

Cada examen integra teoría y práctica al estilo ABRSM:

* **Parte 1 — Escaneo Visual (15%):** 3 preguntas táctiles rápidas sobre la partitura de la obra antes de tocarla (*"¿En qué tonalidad está?", "¿Qué compás contiene una alteración accidental?", "¿Cómo debe tocarse el compás 4?"*).


* **Parte 2 — Prueba de Primera Vista (35%):** 4 compases inéditos (6–8 en G7–G8), **15 segundos de cuenta atrás silenciosa** y ejecución única sin parar.
* **Parte 3 — Obra de Repertorio (50%):** Ejecución continua de una obra real (reutilizando tus 12 transcripciones de Czerny Op. 599 más piezas clásicas de dominio público):
* **E1:** Czerny Op. 599 *No. 1 / No. 2* (o Bartók, *Mikrokosmos Vol. 1*).
* **E2:** Czerny *No. 10 / No. 12* (o L. Mozart, *Minueto*).
* **E3:** Czerny *No. 21 / No. 28* (o Schumann, *Melodía Op. 68 No. 1*).
* **E4:** Czerny *No. 18 / No. 39* (o Petzold/Bach, *Minueto en Sol BWV Anh. 114*).
* **E5:** Czerny *No. 32 / No. 36* (o Burgmüller, *Arabesque Op. 100 No. 2*).
* **E6:** Czerny *No. 47* (o J. S. Bach, *Preludio en Do BWV 939*).
* **E7:** Czerny *No. 61 o No. 65* —reemplazo limpio de la No. 58— (o Chopin, *Vals en La menor B. 150*).
* **E8:** Czerny *No. 94* (o Chopin, *Preludio Op. 28 No. 7 / 20*).



---

## 4. Reglas del Motor de Generación y Grabado Musical (ABRSM Engraving)

Además de tus reglas actuales de armonía (`I – IV/ii/vi – V7 – I`) y melodía, el renderizador de partitura de la app debe cumplir estas **7 leyes de grabado musical de ABRSM** extraídas de los cuadernos de teoría para garantizar legibilidad profesional:

1. **Regla de la barrera central en `4/4` y `4/2`:** Las corcheas pueden unirse en grupos de hasta 4 en los tiempos `1–2` o en los tiempos `3–4`, pero **jamás se unen con barra cruzando del tiempo 2 al tiempo 3** (la mitad del compás siempre debe verse despejada).


2. **Agrupación de barras (*Beaming*) por compás:**
* En `2/4` y `3/4`: se permite unir hasta 4 o 6 corcheas de todo el compás, pero cualquier grupo que contenga **semicorcheas** o **saltillo (`♪. ♬`)** debe agruparse estrictamente **de pulso en pulso (por negra)**.


* En `3/8`: todas las corcheas y semicorcheas del compás se unen bajo una barra continua de compás completo.


* En `6/8`, `9/8` y `12/8`: siempre agrupadas en bloques de **negra con puntillo** (3 corcheas por pulso).
* En `2/2` (`¢`) y `3/2`: las corcheas pueden agruparse de 4 en 4 para mostrar el pulso de blanca.




3. **Gramática estricta de silencios:**
* **Compás vacío:** Siempre lleva un **silencio de redonda** (colgando de la 4ª línea) en cualquier compás (`2/4, 3/4, 4/4, 3/8, 6/8`), con la única excepción de `4/2`.


* **Mitad de compás en `4/4` o `4/2`:** Usa un único silencio (de blanca en `4/4`) solo si callan los tiempos `1–2` o `3–4`. Si callan los tiempos `2–3`, deben escribirse **dos silencios de negra separados**.


* **Prohibido el silencio de blanca en `3/4`:** Dos tiempos de silencio en `3/4` siempre se escriben como **dos silencios de negra individuales**, nunca como silencio de blanca.


* **Prohibido el silencio con puntillo en compases simples (`2/4, 3/4, 4/4`):** Para `1½` tiempos de silencio en `2/4` o `4/4`, escribe silencio de corchea + silencio de negra (completes primero el pulso débil, luego el nuevo pulso). Reserva el silencio de negra con puntillo (`𝄽.`) para compases compuestos (`6/8, 9/8, 12/8`).




4. **Prohibición de ligaduras redundantes:** No generar dos notas ligadas dentro del mismo compás cuando una sola figura simple o con puntillo pueda representarlas (salvo al cruzar la barrera central entre los tiempos 2 y 3 de un `4/4`).


5. **Geometría de plicas (*stems*), puntillos y ligaduras:**
* Notas por debajo de la 3ª línea: plica hacia arriba a la derecha; por encima de la 3ª línea: plica hacia abajo a la izquierda. En grupos unidos con barra, manda la dirección de la mayoría de notas del grupo.


* Si una nota está sobre una línea, su puntillo se dibuja siempre en el **espacio inmediatamente superior**.


* Las ligaduras de prolongación (*ties*) se curvan en el lado de las cabezas (opuestas a las plicas).




6. **Alcance y cancelación de alteraciones accidentales:**
* Una alteración accidental (`♯, ♭, ♮`) afecta a todas las notas de **esa misma línea o espacio exacto** hasta el final del compás, pero **NO afecta a la misma nota en otra octava** (si el generador escribe `Fa♯4` y luego `Fa5` en el mismo compás, debe añadir `♯` explícito al `Fa5` o `♮` de cortesía).


* Si en el compás siguiente reaparece esa misma nota ya naturalizada por la barra de compás, pintar un **becuadro de cortesía entre paréntesis `(♮)**` en los Grados 2 a 4 para reforzar la lectura.




7. **Generación de Solapamiento de Claves (`L8`):** En la unidad `L8`, un 35% de los ejercicios colocan la melodía en la región central compartida **`Sol3 – Fa4`**, alternando si ese motivo lo lee la mano izquierda con líneas adicionales superiores en Clave de Fa o la mano derecha con líneas adicionales inferiores en Clave de Sol.



---

## 5. Evaluación MIDI, Expresión y Estrellas

### 5.1 Tolerancia temporal (Ajustada a Bluetooth MIDI y nivel)

| Calificación | Grados 1 y 2 | Grados 3 a 8 | Puntos |
| --- | --- | --- | --- |
| **Perfecto** | `±75 ms` | `±60 ms` | **10 pts** |
| **Bien** | `±150 ms` | `±125 ms` | **7 pts** |
| **Adelantado / Atrasado** | `≤ 280 ms` | `≤ 240 ms` | **4 pts** |
| **Fallo / Omitida** | — | — | **0 pts** (nota extra resta 3 pts) |

### 5.2 Evaluación de Duración, Articulación, Signos y Dinámicas

* **Figuras de `≤ 1` pulso (sin signo):** Mantener al menos el **50%** de su duración.
* **Figuras largas (`≥ 2` pulsos: blancas, blancas con puntillo, redondas):** Mantener al menos el **75%** de su duración.
* **Legato (*slur*):** Mantener hasta `0,12 s` antes del siguiente ataque (o ligero solapamiento `< 60 ms`).
* **Tenuto (`-`, desde `L8`):** Mantener entre el **85% y el 100%** del valor completo de la figura.


* **Staccato (`.`, desde `L8`):** Soltar la tecla antes del **35%** de su duración (y `< 20%` si es *staccatissimo*).


* **Signo `8va` (desde `L12`):** El validador MIDI suma `+12` semitonos a las notas bajo la línea punteada `8va----`.


* **Dinámicas MIDI (desde `L15`, auto-desactivadas si el teclado envía *velocity* fija):**
* `p` / `pp`: *velocity* `< 72`.
* `f` / `ff` / acento (`>` o `^`): *velocity* `> 80` (y para `fp`, primer ataque `> 82` seguido de notas `< 70`).





### 5.3 Metrónomo y Términos de Tempo Oficiales (ABRSM G1–G2)

* En compases simples de negra (`2/4, 3/4, 4/4, 5/4`): el clic y la indicación muestran **`♩ = BPM`**.


* En compases simples de blanca (`2/2` o `¢`, `3/2`, `4/2`): el clic principal y la indicación muestran **`𝅗𝅥 = BPM`**.


* En `3/8`: muestra **`♪ = BPM`** (o `♩. = BPM` en tempos rápidos).


* En compases compuestos (`6/8, 9/8, 12/8`): muestra siempre **`♩. = BPM`** (pulso ternario real), con opción de clic secundario suave en las corcheas durante el Grado 4.
* **Jerarquía de términos italianos mostrada sobre la partitura:** *Grave* (`40`) < *Largo / Lento* (`50`) < *Adagio* (`66`) < *Andante* (`84`) < *Moderato* (`104`) < *Allegretto* (`116`) < *Allegro* (`132`) < *Vivace / Vivo* (`160`) < *Presto* (`184`). Se pueden combinar con los modificadores de Grado 2 (*ma non troppo*, *con moto*, *molto*).



### 5.4 Sistema de Estrellas y Progresión

Las estrellas se calculan sobre el **% de puntos totales obtenidos en la sesión** (no sobre ejercicios 100% inmaculados):

* **Nodos `R`, `Q` y `L`:** ★ **75%** (aprueba y abre el siguiente nodo) · ★★ **88%** · ★★★ **96%**.
* **Nodos `T` (Llave Tonal):** Se completan con un ✔ dorado al ejecutar correctamente la escala y los acordes.
* **Exámenes `E`:** Media ponderada (15% Quiz en Contexto + 35% Primera Vista + 50% Obra). Aprueba el Grado con ★ **80%**, ★★ **90%**, ★★★ **97%**.

¿Quieres que te entregue ahora el **esquema de datos en JSON / Swift (`struct`)** para representar estos 5 tipos de nodos (`R, T, Q, L, E`) y las reglas de agrupación de barras para tu programador o tu código en Xcode?