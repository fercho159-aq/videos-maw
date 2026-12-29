#!/usr/bin/env python3
"""SFX de la plantilla v4: lee <proyecto>/sfx.txt y escribe los <audio> en index.tpl entre <!-- SFX:INICIO --> y <!-- SFX:FIN -->.
Uso: python3 sfx.py <carpeta-pieza>/proyecto   (después: build.py)
sfx.txt, una línea por SFX:  nombre  tiempo  volumen      (# comenta)
  nombre   archivo de sfx/ sin .wav (tic, whoosh, succion, impacto, glitch, hit, papel, sello, latido, riser)
  tiempo   segundos de la pieza, o  w:palabra[:n]  (n-ésima aparición, desde 0; lee TIEMPOS.json, así que corre build.py antes una vez)
  volumen  data-volume (0.10–0.30; hit hasta 0.5)
Reparte pistas 6/7/10/11 para que dos SFX encimados nunca compartan pista."""
import json, re, subprocess, sys, unicodedata
from pathlib import Path

P = Path(sys.argv[1]).resolve()
nrm = lambda w: re.sub(r"[^a-z0-9]", "", "".join(c for c in unicodedata.normalize("NFKD", w.lower()) if not unicodedata.combining(c)))
words = None
rows = []
for n, line in enumerate((P / "sfx.txt").read_text().splitlines(), 1):
    line = line.split("#")[0].strip()
    if not line:
        continue
    name, t, vol = line.split()
    if not (P / "sfx" / f"{name}.wav").exists():
        sys.exit(f"sfx.txt:{n}: no existe sfx/{name}.wav")
    if t.startswith("w:"):
        words = words or json.loads((P / "TIEMPOS.json").read_text())["escenas"]["1"]["palabras"]
        w, _, k = t[2:].partition(":")
        hits = [x[1] for x in words if nrm(x[0]) == nrm(w)]
        if int(k or 0) >= len(hits):
            sys.exit(f"sfx.txt:{n}: la palabra «{w}» no aparece {int(k or 0) + 1} veces")
        t = hits[int(k or 0)]
    d = float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(P / "sfx" / f"{name}.wav")]))
    rows.append((float(t), name, float(vol), round(d, 2)))
rows.sort()
ends = {6: 0, 7: 0, 10: 0, 11: 0}
out = []
for i, (t, name, vol, d) in enumerate(rows):
    tr = next((k for k, e in ends.items() if e <= t), 11)
    ends[tr] = t + d
    out.append(f'      <audio id="sfx-{i:02d}" src="sfx/{name}.wav" data-start="{t:.2f}" data-duration="{d}" data-track-index="{tr}" data-volume="{vol}"></audio>')
tpl = (P / "index.tpl").read_text()
a, b = "<!-- SFX:INICIO -->", "<!-- SFX:FIN -->"
i, j = tpl.index(a) + len(a), tpl.index(b)
(P / "index.tpl").write_text(tpl[:i] + "\n" + "\n".join(out) + "\n      " + tpl[j:])
print(f"{len(out)} SFX escritos en index.tpl")
