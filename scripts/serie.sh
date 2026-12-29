#!/bin/zsh
# Crea la carpeta de una serie con su marca, sonidos y plantilla.
# Uso: serie.sh <carpeta> "<nombre de la serie>" "<persona>" "<especialidad>" [color de acento #RRGGBB] [prefijo de archivos]
set -e
S=${0:A:h:h}
[[ $# -ge 4 ]] || { sed -n '2,3p' $0; exit 1; }
[[ ! -e $1/plantilla-serie ]] || { echo "$1 ya tiene plantilla-serie: no la toco"; exit 1; }
mkdir -p $1/{piezas,trabajo,finales}
cp -R $S/base/{marca,sfx,plantilla-serie} $1/
python3 - "$1/plantilla-serie" "$2" "$3" "$4" "${5:-#F5B301}" "${6:-pza}" <<'P'
import html, re, sys
from pathlib import Path
d, serie, persona, esp, color, pref = sys.argv[1:]
assert re.fullmatch(r"#[0-9A-Fa-f]{6}", color), "el color va como #RRGGBB"
assert re.fullmatch(r"[a-z0-9]+", pref), "el prefijo va en minúsculas y sin espacios"
f = Path(d, "index.tpl"); t = f.read_text()
for a, b in (("NOMBRE DE LA SERIE", serie), ("NOMBRE APELLIDO", persona), ("ESPECIALIDAD", esp)):
    assert a in t; t = t.replace(a, html.escape(b.upper()))
f.write_text(t.replace("#F5B301", color))
for j in Path(d).glob("*.json"):
    j.write_text(j.read_text().replace("pza-ejemplo", pref + "-ejemplo"))
P
echo "serie lista: ${1:A}"
