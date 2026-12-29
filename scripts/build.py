"""Arma una pieza: guion + voz + plantilla -> index.html, subtítulos .vtt y TIEMPOS.json.

Uso:  python3 build.py <pieza>/proyecto
  ../guion_pantalla.txt   lo que se LEE en los subtítulos («f1|texto»; « / » separa los bloques)
  audio/f1.wav y .json    la voz y el tiempo de cada palabra (los deja voz.sh)
  index.tpl               HTML + CSS + GSAP con marcadores __...__
  video.json              rutas y ajustes: max_palabras, sin_traslape, lead, hold, fundido, musica (false = sin música),
                          vol_musica, mudas (escenas sin voz: id -> segundos; "cta" es la tarjeta final)
En la plantilla, W(k, "palabra", n) es el segundo en que se dice; si la palabra no existe, el build falla.
"""
import difflib
import json
import os
import re
import subprocess
import sys
import unicodedata
from pathlib import Path

GAP, LEAD = 0.1, 0.3
CIERRES = {}
MUDAS = {}
MIN_TAIL = 1.0
ENLACES = ("audio", "fuentes", "logo", "kit", "clips", "fotos", "vendor")


def dur(f):
    return float(subprocess.check_output(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(f)]))


def norm(w):
    w = unicodedata.normalize("NFKD", w.lower())
    w = "".join(c for c in w if not unicodedata.combining(c))
    return re.sub(r"[^a-z0-9]", "", w)


NUM = {"1": "uno", "2": "dos", "3": "tres", "4": "cuatro", "5": "cinco", "6": "seis", "7": "siete", "8": "ocho",
       "9": "nueve", "10": "diez"}


def alinea(palabras, wh, a0):
    """Tiempos (inicio, fin) por palabra de pantalla, alineando contra whisper."""
    a = [NUM.get(norm(w), norm(w)) for w in palabras]
    b = [NUM.get(norm(x["text"]), norm(x["text"])) for x in wh]
    tim = [None] * len(a)
    for blk in difflib.SequenceMatcher(None, a, b, autojunk=False).get_matching_blocks():
        for i in range(blk.size):
            x = wh[blk.b + i]
            tim[blk.a + i] = (a0 + x["start"], a0 + x["end"])
    # interpolar huecos por número de caracteres entre anclas
    s0, s1 = a0 + wh[0]["start"], a0 + wh[-1]["end"]
    i = 0
    while i < len(tim):
        if tim[i] is not None:
            i += 1
            continue
        j = i
        while j < len(tim) and tim[j] is None:
            j += 1
        t_ini = tim[i - 1][1] if i > 0 else s0
        t_fin = tim[j][0] if j < len(tim) else s1
        tot = sum(len(palabras[k]) + 1 for k in range(i, j))
        acc = 0
        for k in range(i, j):
            ws = t_ini + (t_fin - t_ini) * acc / tot
            acc += len(palabras[k]) + 1
            tim[k] = (ws, t_ini + (t_fin - t_ini) * acc / tot - 0.02)
        i = j
    return tim


def proyecto(d):
    """Config de un proyecto por video: <d>/video.json (llaves de hold/lead como texto en JSON)."""
    cfg = json.load(open(d / "video.json"))
    for k in ("hold", "lead"):
        cfg[k] = {int(i): v for i, v in cfg.get(k, {}).items()}
    cfg.setdefault("tail", 1.4)
    cfg.setdefault("musica", "audio/musica.wav")
    return cfg


def construye(fmt, raiz, cfg, total_fijo=None):
    """Arma un formato. total_fijo (variantes): TOTAL del principal; el respiro final se ajusta para igualarlo."""
    guion = {}
    for l in open(raiz / cfg["guion"]):
        if "|" in l:
            k, v = l.rstrip("\n").split("|", 1)
            guion[k.strip()] = v.strip()
    mudas = {**MUDAS, **cfg.get("mudas", {})}
    for k in cfg.get("mudas", {}):
        guion.setdefault(k, "")
    cierre = cfg.get("cierre")
    if cierre:
        guion[cierre] = CIERRES.get(cierre, "")
    ids = list(guion)
    fundido = cfg.get("fundido", 0.9)
    pref = cfg.get("pref", "v")
    n = len(ids)
    scn, audio, groups, subs, words_js, pal_t = {}, [], [], [], {}, {}
    t = 0.0
    end_audio = 0.0
    for k, sid in enumerate(ids, 1):
        start = t
        if not guion[sid]:  # escena muda: dura lo que diga "mudas"
            assert sid in mudas, f"la escena {sid} no tiene texto ni duración en \"mudas\""
            d = mudas[sid]
            scn[k] = {"start": round(start, 3), "a0": round(start, 3), "ad": 0.0, "muda": True}
            words_js[k], pal_t[k] = [], []
            end_audio = start + d
            t = end_audio + GAP  # el fundido ya está dentro de los segundos de la escena muda
            continue
        a0 = start + cfg["lead"].get(k, LEAD)
        d = dur(raiz / f"audio/{sid}.wav")
        audio.append(f'<audio id="a-{pref}{k}" src="audio/{sid}.wav" data-start="{a0:.3f}" data-duration="{d:.3f}" '
                     f'data-track-index="{3 + k % 2}" data-volume="1"></audio>')
        tokens = guion[sid].split()
        palabras = [w for w in tokens if w != "/"]
        cortes, n_pal = set(), 0
        for w in tokens:
            if w == "/":
                cortes.add(n_pal)
            else:
                n_pal += 1
        wh = json.load(open(raiz / f"audio/{sid}.json"))
        tim = alinea(palabras, wh, a0)
        words_js[k] = [[norm(w), round(tim[i][0], 3)] for i, w in enumerate(palabras)]
        pal_t[k] = [[w, round(tim[i][0], 3), round(tim[i][1], 3)] for i, w in enumerate(palabras)]
        # grupos de subtítulo: <= max_palabras, corte en puntuación; con « / » en la línea, los grupos son los marcados
        cur, chunks = [], []
        if cortes:
            for i in range(len(palabras)):
                if i in cortes and cur:
                    chunks.append(cur)
                    cur = []
                cur.append(i)
            chunks.append(cur)
            cur = []
        for i, w in enumerate(palabras if not chunks else []):
            cur.append(i)
            if len(cur) >= cfg["max_palabras"] or (w[-1] in ".,:?" and len(cur) >= 3):
                chunks.append(cur)
                cur = []
        if cur:
            if len(cur) < 3 and chunks and len(chunks[-1]) + len(cur) <= cfg["max_palabras"] + 2:
                chunks[-1] += cur
            else:
                chunks.append(cur)
        for ci, ch in enumerate(chunks):
            gi = len(groups)
            gs = tim[ch[0]][0] - 0.08
            ge = tim[chunks[ci + 1][0]][0] - 0.1 if ci + 1 < len(chunks) else tim[ch[-1]][1] + 0.45
            groups.append({"s": round(gs, 3), "e": round(ge, 3),
                           "w": [{"s": round(tim[i][0], 3), "e": round(tim[i][1], 3)} for i in ch]})
            spans = "".join(f'<span id="sw{gi}-{j}">{palabras[i]}</span>' for j, i in enumerate(ch))
            subs.append(f'<div class="sg" id="sg{gi}">{spans}</div>')
        end_audio = a0 + d
        scn[k] = {"start": round(start, 3), "a0": round(a0, 3), "ad": round(d, 3)}
        t = end_audio + cfg["hold"].get(k, 0.6) + GAP + fundido
    for g, sig in zip(groups, groups[1:]) if cfg.get("sin_traslape") else ():
        if g["e"] > round(sig["s"] - 0.02, 3):
            g["e"] = round(sig["s"] - 0.02, 3)
    ultima_muda = scn[n].get("muda")
    total = round(end_audio + (0 if ultima_muda else cfg["tail"]), 2)
    if total_fijo is not None:
        if total_fijo - end_audio >= MIN_TAIL or ultima_muda:
            total = total_fijo
        else:
            print(f"AVISO {fmt}: el cierre no cabe en TOTAL {total_fijo}; total {total}, necesita su propia música")
    if cfg.get("musica") is not False:
        audio.append(f'<audio id="a-musica" src="{cfg["musica"]}" data-start="0" data-duration="{total}" '
                     f'data-track-index="5" data-volume="{cfg.get("vol_musica", 0.3)}"></audio>')
    for k in range(1, n + 1):
        s_clip = 0 if k == 1 else scn[k]["start"] - fundido
        nxt = scn[k + 1]["start"] if k < n else total
        scn[k]["clip"] = round(s_clip, 3)
        scn[k]["dur"] = round(nxt - s_clip, 3)

    html = open(raiz / cfg["tpl"]).read()
    for m in re.finditer(r'W\((\d+),\s*"([^"]+)"(?:,\s*(\d+))?\)', html):
        k, w = int(m.group(1)), norm(m.group(2))
        nth = int(m.group(3) or 0)
        assert k in words_js, f"ancla W({k}, ...) pero el video tiene {n} escenas"
        hits = [x for x in words_js[k] if x[0] == w]
        assert len(hits) > nth, f"ancla W({k}, '{m.group(2)}') no está en la escena {k}: {[x[0] for x in words_js[k]]}"
    for k in range(1, n + 1):
        html = html.replace(f"__S{k}_START__", str(scn[k]["clip"])).replace(f"__S{k}_DUR__", str(scn[k]["dur"]))
    html = html.replace("__SC_START__", str(scn[n]["clip"])).replace("__SC_DUR__", str(scn[n]["dur"]))
    cajas = json.load(open(raiz / cfg["cajas"])) if cfg.get("cajas") else {}
    html = (html.replace("__SCN__", json.dumps(scn)).replace("__GROUPS__", json.dumps(groups))
            .replace("__WORDS__", json.dumps(words_js)).replace("__CAJAS__", json.dumps(cajas))
            .replace("__W__", str(cfg.get("W", ""))).replace("__H__", str(cfg.get("H", "")))
            .replace("__CIERRE__", cierre or "sin-cierre")
            .replace("__TOTAL__", str(total)).replace("__SUBS__", "\n        ".join(subs))
            .replace("__AUDIO__", "\n      ".join(audio)))
    resto = re.sub(r"window\.__\w+", "", html)
    assert "__" not in resto, "marcador sin reemplazar: " + resto[resto.index("__") - 40:resto.index("__") + 40]
    out = raiz / cfg["out"]
    out.parent.mkdir(exist_ok=True)
    out.write_text(html)

    def ts(x):
        x = max(0.0, x)
        return f"{int(x // 3600):02d}:{int(x % 3600 // 60):02d}:{x % 60:06.3f}"
    vtt = ["WEBVTT", ""]
    for gi, g in enumerate(groups, 1):
        texto = re.sub(r"<[^>]+>", " ", subs[gi - 1])
        vtt += [str(gi), f"{ts(g['s'])} --> {ts(g['e'])}", " ".join(texto.split()), ""]
    if cfg.get("vtt"):
        (raiz / cfg["vtt"]).write_text("\n".join(vtt))
    print(fmt, "total", total, {k: v["start"] for k, v in scn.items()})
    return dict(total=total, scn=scn, ids=ids, palabras=pal_t)


def tiempos(f, r):
    """TIEMPOS.json: lo que el dibujo necesita para sincronizarse con el armado."""
    esc = {k: {"id": r["ids"][k - 1], **v, "voz": v["a0"], "voz_fin": round(v["a0"] + v["ad"], 3),
               "palabras": r["palabras"][k]} for k, v in r["scn"].items()}
    f.write_text(json.dumps({"total": r["total"], "scn": r["scn"], "escenas": esc}, ensure_ascii=False, indent=1))


def construye_proyecto(d):
    """Proyecto con video.json: el principal y, si hay "formatos", cada variante en su carpeta."""
    cfg = proyecto(d)
    r = construye(d.name, d, cfg)
    tiempos(d / "TIEMPOS.json", r)
    for var in cfg.get("formatos", []):
        vc = {k: v for k, v in cfg.items() if k != "formatos"}
        vc.update({k: v for k, v in var.items() if k not in ("hold", "lead", "tail")})
        out = d / vc["out"]
        sub = out.parent
        assert sub != d, f"la variante {vc['out']} debe ir en su propia carpeta"
        sub.mkdir(parents=True, exist_ok=True)
        for nm in ENLACES:
            ln = sub / nm
            if (d / nm).exists() and not ln.is_symlink() and not ln.exists():
                ln.symlink_to(Path(os.path.relpath(d / nm, sub)))
        suf = sub.name
        for nm in ("hyperframes.json", "package.json", "meta.json"):
            if (d / nm).exists() and not (sub / nm).exists():
                j = json.loads((d / nm).read_text())
                for k in ("id", "name"):
                    if isinstance(j.get(k), str) and not j[k].endswith("-" + suf):
                        j[k] = f"{j[k]}-{suf}"
                (sub / nm).write_text(json.dumps(j, ensure_ascii=False, indent=2) + "\n")
        rv = construye(f"{d.name}/{suf}", d, vc, total_fijo=r["total"])
        assert rv["ids"] == r["ids"], f"la variante {suf} no tiene las mismas escenas: {rv['ids']} != {r['ids']}"
        tiempos(sub / "TIEMPOS.json", rv)


if __name__ == "__main__":
    assert sys.argv[1:], "uso: python3 build.py <dir-proyecto> [...]"
    for f in sys.argv[1:]:
        construye_proyecto(Path(f).resolve())
