"""Revisión de errores ANTES de render (obligatoria). Solo audio: no renderiza nada.

Uso (desde la raíz de la serie): python3.14 revisar.py piezas/epNN-slug [audio.wav]
  audio por defecto: <pieza>/proyecto/audio/f1.wav (lo que suena en el video).
Hace:
  1. whisper-cli SIN prompt (-ml 1 -sow): lo que de verdad se dice, palabra por palabra.
  2. whisper-cli CON prompt de muletillas ("Eh, este, mmm, o sea, perdón…"): saca muletillas y arranques.
  3. Compara (1) contra el texto de guion_pantalla.txt: cada diferencia es un posible error dicho
     (palabra mal pronunciada como "óvulo"→"lóbulo", repetición, palabra de más o de menos).
  4. Marca palabras de más de 0.9 s (palabra arrastrada o tropezada: p. ej. "pre… dis… posiciones")
     y pausas de más de 0.4 s (silencedetect −35 dB).
Escribe <pieza>/qa/revision.md con las tablas; quien edita añade debajo la decisión de cada punto
(cortar, tapar con gráfico, o "se queda") antes de renderizar.
"""
import difflib
import json
import re
import subprocess
import sys
import tempfile
import unicodedata
from pathlib import Path

MODELO = Path.home() / ".cache/whisper-cpp/ggml-large-v3-turbo-q5_0.bin"
PROMPT = "Eh, este, mmm, o sea, perdón, ¿cómo?, a ver, otra vez."
MULETILLAS = {"eh", "este", "mmm", "mm", "em", "ehm", "osea", "perdon", "aver", "otravez", "ah", "um"}


def norm(w):
    w = unicodedata.normalize("NFKD", w.lower())
    return re.sub(r"[^a-z0-9]", "", "".join(c for c in w if not unicodedata.combining(c)))


def trozos(wav16, largo=12.0):
    """Cortes en pausas (−30 dB, 0.2 s) para transcribir de a ≤ largo s: whisper.cpp se salta tramos en archivos completos."""
    r = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", str(wav16), "-af", "silencedetect=noise=-30dB:d=0.2",
                        "-f", "null", "-"], capture_output=True, text=True).stderr
    mid = [(float(a) + float(b)) / 2 for a, b in zip(re.findall(r"silence_start: ([\d.]+)", r), re.findall(r"silence_end: ([\d.]+)", r))]
    total = float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(wav16)]))
    cortes, ini = [0.0], 0.0
    for i, m in enumerate(mid):
        nxt = mid[i + 1] if i + 1 < len(mid) else total
        if nxt - ini > largo and m > ini + 1:
            cortes.append(m); ini = m
    return list(zip(cortes, cortes[1:] + [total]))


def whisper(wav16, prompt=None):
    w = []
    for a, b in trozos(wav16):
        t = Path(tempfile.mkdtemp()) / "t.wav"
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-ss", str(a), "-to", str(b), "-i", str(wav16), str(t)], check=True)
        w += [(x, s + a, e + a) for x, s, e in whisper1(t, prompt)]
    return w


def whisper1(wav16, prompt=None):
    out = Path(tempfile.mkdtemp()) / "w"
    cmd = ["whisper-cli", "-m", str(MODELO), "-l", "es", "-ml", "1", "-sow", "-mc", "0", "-ojf", "-of", str(out), "-f", str(wav16)]
    if prompt:
        cmd += ["--prompt", prompt]
    subprocess.run(cmd, check=True, capture_output=True)
    w = []
    for s in json.load(open(str(out) + ".json"))["transcription"]:
        t = s["text"].strip()
        if t and not t.startswith("[_"):
            w.append((t, s["offsets"]["from"] / 1000, s["offsets"]["to"] / 1000))
    return w


def pausas(wav):
    r = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", str(wav), "-af", "silencedetect=noise=-35dB:d=0.4",
                        "-f", "null", "-"], capture_output=True, text=True).stderr
    ini = [float(x) for x in re.findall(r"silence_start: ([\d.]+)", r)]
    fin = [float(x) for x in re.findall(r"silence_end: ([\d.]+)", r)]
    return list(zip(ini, fin))


def revisa(pieza, wav=None):
    D = Path(pieza)
    wav = Path(wav) if wav else D / "proyecto/audio/f1.wav"
    w16 = Path(tempfile.mkdtemp()) / "a16.wav"
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(wav), "-ac", "1", "-ar", "16000", str(w16)], check=True)
    crudo, mul = whisper(w16), whisper(w16, PROMPT)
    texto = open(D / "guion_pantalla.txt").read().split("|", 1)[1].replace(" / ", " ").split()
    a, b = [norm(x[0]) for x in crudo], [norm(x) for x in texto]
    difs = []
    for op, i1, i2, j1, j2 in difflib.SequenceMatcher(None, a, b, autojunk=False).get_opcodes():
        if op != "equal":
            t = crudo[i1][1] if i1 < len(crudo) else (crudo[-1][2] if crudo else 0)
            difs.append((t, op, " ".join(x[0] for x in crudo[i1:i2]) or "—", " ".join(texto[j1:j2]) or "—"))
    largas = [(t0, x, round(t1 - t0, 2)) for x, t0, t1 in crudo if t1 - t0 > 0.9]   # ojo: whisper alarga la última palabra antes de una pausa
    mu = [(t0, x) for x, t0, t1 in mul if norm(x) in MULETILLAS]
    pa = pausas(wav)
    L = [f"# Revisión de errores · {D.name}", "",
         f"Audio: `{wav}`. whisper-cli large-v3-turbo, `-ml 1 -sow -mc 0` (sin contexto: con contexto se salta tramos enteros). Generado por `revisar.py`.", "",
         "## 1. Dicho (whisper sin prompt) contra subtítulo", "",
         "| s | tipo | se oye | subtítulo |", "|---|---|---|---|"]
    L += [f"| {t:.2f} | {op} | {x} | {y} |" for t, op, x, y in difs] or ["| — | — | sin diferencias | — |"]
    L += ["", "## 2. Palabras de más de 0.9 s (arrastradas o tropezadas)", "", "| s | palabra | dura | fin de frase |", "|---|---|---|---|"]
    L += [f"| {t:.2f} | {x} | {d} s | {'sí' if x[-1] in '.,?!:;' else '**no: sospechosa**'} |" for t, x, d in largas] or ["| — | ninguna | — |"]
    L += ["", "## 3. Muletillas (whisper con prompt de muletillas)", "", "| s | muletilla |", "|---|---|"]
    L += [f"| {t:.2f} | {x} |" for t, x in mu] or ["| — | ninguna |"]
    L += ["", "## 4. Pausas de más de 0.4 s (−35 dB)", "", "| desde | hasta | dura |", "|---|---|---|"]
    L += [f"| {s:.2f} | {e:.2f} | {e - s:.2f} s |" for s, e in pa] or ["| — | — | ninguna |"]
    L += ["", "## 5. Decisión (la escribe quien edita, antes de renderizar)", ""]
    (D / "qa").mkdir(exist_ok=True)
    f = D / "qa/revision.md"
    # conserva lo que ya se escribió a mano en la sección 5
    previa = f.read_text().split("## 5. Decisión", 1)[1].partition("\n")[2].lstrip("\n") if f.exists() and "## 5. Decisión" in f.read_text() else ""
    f.write_text("\n".join(L) + previa)
    print(f"{f}: {len(difs)} diferencias, {len(largas)} palabras largas, {len(mu)} muletillas, {len(pa)} pausas")
    return crudo


if __name__ == "__main__":
    assert sys.argv[1:], __doc__
    revisa(*sys.argv[1:3])
