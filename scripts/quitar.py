"""Quita tramos (tropiezos, muletillas, pausas) del proyecto ya armado, sin tocar precortes/.

Uso (desde la carpeta de la serie): python3.14 quitar.py piezas/epNN-slug "a-b a-b ..."
  Tiempos en segundos de proyecto/audio/f1.wav (los de revision.md). Cortar en silencios o consonantes sordas.
Hace, en un paso:
  - audio/f1.wav: quita cada tramo con fundido cruzado de 30 ms.
  - clips/camara.mp4: quita los mismos tramos (por cuadro) y conserva la cola congelada.
  - audio/f1.json: corre los tiempos por palabra.
  - index.tpl: corre los data-start="…" y los broll("#x", t, …) que caen después de cada corte.
  Deja copia de lo anterior la primera vez (*.antes-quitar.*). Después: build.py y revisar.py de nuevo.
Un salto visible en el corte se tapa con punch() o con b-roll.
"""
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

import numpy as np
from scipy.io import wavfile

XF = 0.030


def quita_audio(x, sr, tramos):
    h = int(XF * sr / 2)
    for a, b in sorted(tramos, reverse=True):   # de atrás hacia adelante: los índices de antes no cambian
        ia, ib = int(a * sr), int(b * sr)
        izq, der = x[ia - h:ia + h].astype(np.float64), x[ib - h:ib + h].astype(np.float64)
        ramp = np.linspace(1, 0, len(izq))
        mezcla = (izq * ramp + der * (1 - ramp)).astype(x.dtype)
        x = np.concatenate([x[:ia - h], mezcla, x[ib + h:]])
    return x


def corre(t, tramos):
    """Tiempo nuevo de t después de quitar los tramos."""
    d = 0.0
    for a, b in tramos:
        if t >= b:
            d += b - a
        elif t > a:
            return a - d
    return t - d


if __name__ == "__main__":
    assert len(sys.argv) == 3, __doc__
    P = Path(sys.argv[1]) / "proyecto"
    tramos = sorted(tuple(map(float, s.split("-"))) for s in sys.argv[2].split())
    assert all(b > a for a, b in tramos), "cada tramo es a-b con b > a"
    for f in ("audio/f1.wav", "audio/f1.json", "clips/camara.mp4", "index.tpl"):
        q = P / f
        bk = q.with_name(q.stem + ".antes-quitar" + q.suffix)
        if not bk.exists():
            shutil.copy2(q, bk)
    sr, x = wavfile.read(P / "audio/f1.wav")
    n0 = len(x) / sr
    wavfile.write(P / "audio/f1.wav", sr, quita_audio(x, sr, tramos))
    K = "+".join(f"between(t,{a},{b})" for a, b in tramos)
    tmp = P / "clips/camara.tmp.mp4"
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(P / "clips/camara.mp4"), "-vf",
                    f"select='not({K})',setpts=N/FRAME_RATE/TB", "-an", "-r", "30000/1001", "-c:v", "libx264", "-crf", "16",
                    "-preset", "slow", "-pix_fmt", "yuv420p", str(tmp)], check=True)
    tmp.replace(P / "clips/camara.mp4")
    w = json.load(open(P / "audio/f1.json"))
    for p in w:
        p["start"], p["end"] = round(corre(p["start"], tramos), 3), round(corre(p["end"], tramos), 3)
    (P / "audio/f1.json").write_text(json.dumps(w, ensure_ascii=False, indent=1))
    s = (P / "index.tpl").read_text()
    s = re.sub(r'data-start="([\d.]+)"', lambda m: f'data-start="{corre(float(m.group(1)), tramos):.2f}"', s)
    s = re.sub(r'(broll\("[^"]+", )([\d.]+)', lambda m: f"{m.group(1)}{corre(float(m.group(2)), tramos):.2f}", s)
    (P / "index.tpl").write_text(s)
    quit_ = sum(b - a for a, b in tramos)
    print(f"{P}: quitados {quit_:.2f} s en {len(tramos)} tramos; voz {n0:.2f} → {n0 - quit_:.2f} s. Ahora: build.py y revisar.py")
