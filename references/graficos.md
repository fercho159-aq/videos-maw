# Gráficos: una metáfora por video

## La regla

Cada video tiene **un objeto o mecanismo dibujado** que está en todo el video y cambia de estado cuando se dice cada palabra: una palanca que sube un diente por función, fichas de dominó, un resorte que se comprime. Son varias vistas del mismo objeto, no siete gráficos sueltos.

Un catálogo de componentes con textos cambiados no sirve: ya se probó y todos los episodios salieron iguales. Por eso la plantilla no trae gráficos.

Antes de animar, llena esta fila en `conceptos.md`, en la raíz de la serie. Nada de una fila se repite en otra:

| Pieza | Metáfora | Acción del título | Cómo entra el texto | Transición | Matiz en rojo | Golpe mayor | Sonido propio |
|---|---|---|---|---|---|---|---|
| ejemplo | Palanca de freno de mano y testigos | Frenazo con marcas | Derrapa y se detiene | Frenada de cámara | Pantalla del tablero | La palanca cae | trinquete, derrape |

Funciona mejor un objeto plano, grande, en los colores de la marca, detrás de la cabeza y unido al título. Los objetos 3D realistas puestos a un lado se ven raros.

## Los momentos

- De 0 a 2.8 s, el título. En el cuadro 0 ya está completo y legible, porque es la portada; la animación es un movimiento sobre el título ya puesto.
- Después, 4 a 6 escenas de 3 a 8 s, una idea por escena, con 2 a 4 respiros de solo cámara. El nombre de la persona (`lt`) va en el primer respiro.
- Un solo golpe mayor por video.
- El matiz (el «pero» que evita una afirmación falsa o injusta) va en pantalla una vez, con una palabra en rojo. Mientras dure, sin color de acento: pon la ventana en `SIN_AMBAR`.
- La pregunta final entra al empezar la última frase y dura al menos 3 s.

Haz primero una tabla con ancla, ventana, qué pasa, capa y sonido. Luego escribe una función por momento.

## Espacio (lienzo de 1080×1920)

- La sala real se ve siempre. Sin fondos oscuros, velos ni viñeta.
- Texto dentro de x 60–940, y 220–1300. Las formas pueden llegar a x 30–1050. Entre y 1300 y 1460 van los subtítulos.
- La cara nunca se tapa. La cabeza puede tapar hasta un tercio de una palabra, nunca la palabra clave ni texto pequeño.
- Mide en un cuadro de `camara.mp4` y pon en `:root`: `--ojos`, `--cara-x` y `--cabeza` (donde empieza el pelo). La zona alta termina en `--cabeza` − 40.
- Si la persona está sentada y la cabeza queda baja, baja el objeto y revisa que la tarjeta final no toque la cara.

## Que se lea sobre pared clara

- Títulos en Anton de 100 px o más, tinta con halo claro. Etiquetas en Plex Mono de 52 px o más; a 40 px no se leen en el teléfono.
- El color de acento no se usa como color de texto sobre la pared: va como bloque con texto tinta (`.hl`) o en trazos con contorno tinta por debajo.
- Texto claro, solo dentro de placas.

## Funciones de la plantilla

| Función | Qué hace |
|---|---|
| `w("palabra", n)` | Segundo en que se dice la n-ésima aparición, desde 0 |
| `capa(a, b)` | Entre a y b, `#atras` pasa por detrás de la cabeza |
| `esc(sel, a, b)` | Muestra un bloque `.esc` entre a y b |
| `aparece`, `sale`, `dibuja` | Entrada, salida y trazo de SVG (el trazo necesita `pathLength="1000"`) |
| `camA(t, escala)`, `camD(a, b, escala)` | Corte seco y acercamiento lento; máximo 1.15 |
| `sacude(t, k)` | Golpe de 5 cuadros; solo con escala de 1.04 o más |
| `chip(sel, t, fin)`, `lt(t)`, `pregunta(t)` | Etiqueta, nombre y pregunta final |

Sin `Math.random()` ni repeticiones infinitas. En los comentarios no escribas la función de anclas en mayúscula con comillas, porque `build.py` la valida.

## Sonido

`proyecto/sfx.txt`, una línea por sonido: `nombre tiempo volumen`, con el tiempo en segundos o `w:palabra[:n]`. Cada movimiento suena, más o menos uno por segundo de video.

`succion` 0.30 justo antes de entrar, `whoosh` 0.24 al salir, `tic` 0.30 por palabra, `impacto` 0.10–0.22 en golpes, `hit` 0.5 solo en afirmaciones fuertes.

El sonido propio se sintetiza y se guarda en `sfx/`:

```bash
# clic seco
ffmpeg -f lavfi -i "anoisesrc=d=0.06:c=white:a=0.8" -af "highpass=f=1800,lowpass=f=6000,afade=t=out:st=0.005:d=0.05,volume=-6dB" sfx/clic.wav
# golpe sordo
ffmpeg -f lavfi -i "sine=f=110:d=0.14" -af "afade=t=out:st=0.01:d=0.13,volume=-4dB" sfx/paso.wav
# roce
ffmpeg -f lavfi -i "anoisesrc=d=0.4:c=pink:a=0.9" -af "bandpass=f=3200:w=2500,tremolo=f=28:d=0.7,afade=t=in:d=0.03,afade=t=out:st=0.25:d=0.15,volume=-7dB" sfx/roce.wav
```
