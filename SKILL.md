---
name: videos-maw
description: Convierte la grabación de una persona hablando a cámara en un reel vertical con el estilo de MAW, con motion graphics que pasan por detrás de la cabeza, subtítulos palabra por palabra, voz limpia, sonidos y tarjeta final. Usar cuando el usuario pida un reel, episodio o serie de una persona a cámara, «videos MAW», «edita esta toma con motion graphics», o corregir una pieza de una serie hecha así (carpetas piezas/epNN-tema con proyecto/index.tpl). No es para tutoriales de sistemas ni videos sin persona a cámara.
---

# Videos MAW

De una toma a cámara a un reel de 1080×1920, de 35 a 60 s. La persona y su sala se ven siempre; los gráficos viven dentro de la sala, detrás de su cabeza.

Todo se corre **desde la raíz de la serie**, con `S=~/.claude/skills/videos-maw/scripts`.

## 1. Serie y pieza

Si la serie ya existe, úsala y lee sus documentos: lo que el cliente ya decidió manda sobre esta skill. Si su `plantilla-serie/` trae un catálogo de gráficos viejo, crea la pieza con la plantilla limpia: segundo argumento de `nuevo.sh`, `$S/../base/plantilla-serie`, y ajusta en la pieza el nombre, la especialidad y la serie.

```bash
$S/serie.sh <carpeta> "Nombre de la serie" "Persona" "Especialidad" "#F5B301" abc   # solo si es nueva
cd <carpeta>
$S/nuevo.sh piezas/ep01-tema
```

La especialidad se lee como título profesional: usa la real y la misma en toda la serie. Si no la sabes, pregúntala.

## 2. Elegir qué se queda de la toma

```bash
ffmpeg -hide_banner -nostats -i toma.mov -af silencedetect=noise=-32dB:d=0.3 -f null - 2>&1 | grep silence_
```

Transcribe la toma, elige el mejor intento y escribe los tramos `a-b` con 0.10 s de margen, cortando en los silencios. Whisper sirve para saber qué se dice; el punto de corte lo da el silencio. Quita la bienvenida y arranca en la frase que engancha. **No quites los «puede» ni «en algunos casos»**: cambian lo que la persona afirma.

```bash
$S/cortar.sh toma.mov "6.53-10.26 13.86-15.43" 9    # la ganancia deja la voz cerca de −18 LUFS
$S/voz.sh trabajo/toma_corte.mp4 piezas/ep01-tema
$S/recortar_presentador.sh piezas/ep01-tema          # tarda; nunca a la vez que un render
```

El color de `cortar.sh` está hecho para sala cálida con pared clara. En otra sala, compara un cuadro y usa `COLOR=null` si no ayuda.

## 3. Subtítulos y errores dichos

`guion_pantalla.txt`: corrige ortografía y nombres, nunca palabras dichas, y separa bloques con ` / ` de hasta 4 palabras y 22 caracteres. Después:

```bash
python3 $S/build.py piezas/ep01-tema/proyecto
python3.14 $S/revisar.py piezas/ep01-tema            # compara lo dicho con lo escrito
```

El subtítulo corregido esconde los tropiezos. Lee `qa/revision.md` y decide cada diferencia. Para cortar un tropiezo: `python3.14 $S/quitar.py piezas/ep01-tema "a-b"`, y repite el recorte del presentador. Si la persona dijo algo falso o al revés, avísale al usuario; no lo tapes con texto.

## 4. Gráficos

Lee [references/graficos.md](references/graficos.md) y define la metáfora antes de escribir código. Mira `ejemplo/index.tpl` y `ejemplo/sfx.txt` para ver una pieza terminada; no copies su palanca. Trabaja en lo marcado `FICHA` de `proyecto/index.tpl` y en `proyecto/sfx.txt`. Luego:

```bash
python3 $S/build.py piezas/ep01-tema/proyecto && python3 $S/sfx.py piezas/ep01-tema/proyecto && python3 $S/build.py piezas/ep01-tema/proyecto
(cd piezas/ep01-tema/proyecto && npx --yes hyperframes@0.8.229 check && npx --yes hyperframes@0.8.229 snapshot --at 0,5,12,20,30)
```

El aviso `text_box_overflow` del bloque `.hl` de la pregunta es normal; corrige los demás o ten claro por qué se quedan.

Mira los cuadros, sobre todo el 0, el centro de cada escena y la tarjeta final.

## 5. Render y entrega

```bash
$S/render.sh piezas/ep01-tema
```

Un render a la vez en una Mac de 8 GB. Mira `qa/hoja.jpg` y comprueba: título y cara en el cuadro 0; algo cambia cada 3 a 5 s; la cara nunca tapada, tampoco por la tarjeta final; pregunta final de 3 s o más; matiz completo; entre −15 y −14 LUFS. Pon la hoja junto a la de otra pieza: si un cuadro se confunde, cambia ese gráfico.

Entrega la ruta de `finales/` y di qué no pudiste comprobar: el audio hay que oírlo.

## Requisitos

macOS con `ffmpeg` (con libvpx), Node y Python 3. `revisar.py` usa `whisper-cli` y el modelo `~/.cache/whisper-cpp/ggml-large-v3-turbo-q5_0.bin`; `quitar.py` usa numpy y scipy (aquí están en `python3.14`). La limpieza de voz usa ClearerVoice en `~/.venvs/clearvoice` (Python 3.11, `pip install clearvoice soundfile`); sin eso, `LIMPIAR=0`.

HyperFrames va fijo en 0.8.229 para que las piezas de una serie se vean iguales.
