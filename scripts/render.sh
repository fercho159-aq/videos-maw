#!/bin/zsh
# Render final: finales/<id>.mp4, portada .jpg, .srt y hoja de cuadros. Uso: render.sh piezas/<pieza>
#   CALIDAD=draft para una prueba rápida (sale en trabajo/). WORKERS=2 por defecto.
set -e
D=$1; P=$D/proyecto; [[ -f $P/index.html ]] || { echo "falta $P/index.html: corre build.py"; exit 1; }
export TMPDIR=$PWD/trabajo/tmp; mkdir -p $TMPDIR $P/renders $D/qa finales
id=$(python3 -c "import json,sys;print(json.load(open(sys.argv[1]))['id'])" $P/meta.json)
npx --yes hyperframes@0.8.229 render $P -o $P/renders/v.mp4 -f 30 -q ${CALIDAD:-high} -w ${WORKERS:-2} > $P/renders.log 2>&1 || { tail -20 $P/renders.log; exit 1; }
O=finales/$id; [[ $CALIDAD != draft ]] || O=trabajo/$id-prueba
ffmpeg -nostdin -loglevel error -y -i $P/renders/v.mp4 -c:v libx264 -profile:v high -crf 20 -preset slow -pix_fmt yuv420p \
  -af loudnorm=I=-14:TP=-1.5:LRA=7 -ar 48000 -c:a aac -b:a 160k -movflags +faststart $O.mp4
ffmpeg -nostdin -loglevel error -y -i $O.mp4 -frames:v 1 -q:v 3 $O.jpg
ffmpeg -nostdin -loglevel error -y -i $D/$id.vtt $O.srt
ffmpeg -nostdin -loglevel error -y -i $O.mp4 -vf "fps=1/2,scale=216:-1,tile=8x4" -frames:v 1 $D/qa/hoja.jpg
echo "$O.mp4 · $(ffprobe -v error -show_entries format=duration -of csv=p=0 $O.mp4) s · $(ffmpeg -nostats -i $O.mp4 -af ebur128 -f null - 2>&1 | grep -A3 Summary | grep -o 'I: .*') · $(( $(stat -f %z $O.mp4) / 1048576 )) MB"
echo "cuadros: $D/qa/hoja.jpg"
