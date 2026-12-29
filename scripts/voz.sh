#!/bin/zsh
# Voz limpia, tiempos por palabra y cámara de una pieza. Uso: voz.sh trabajo/<toma>_corte.mp4 piezas/<pieza>
#   Limpia con ClearerVoice (~/.venvs/clearvoice). LIMPIAR=0 lo salta si la toma ya viene limpia.
#   No pisa guion_pantalla.txt si ya existe.
set -e
H=${0:A:h}; [[ -f $1 && -d $2/proyecto/audio ]] || { sed -n '2,4p' $0; exit 1; }
A=$2/proyecto/audio; T=$(mktemp -d); trap 'rm -rf $T' EXIT
ffmpeg -nostdin -loglevel error -y -i $1 -vn -ac 1 -ar 48000 $T/v.wav
if [[ $LIMPIAR != 0 ]]; then
  PY=~/.venvs/clearvoice/bin/python
  [[ -x $PY ]] || { echo "falta ClearerVoice en ~/.venvs/clearvoice (ver SKILL.md, Requisitos), o usa LIMPIAR=0"; exit 1; }
  $PY $H/limpiar_voz.py $T/v.wav $T/l.wav; mv $T/l.wav $T/v.wav
fi
ffmpeg -nostdin -loglevel error -y -i $T/v.wav \
  -af "highpass=f=80,equalizer=f=220:t=q:w=1:g=-2,equalizer=f=3200:t=q:w=1.2:g=2,loudnorm=I=-16:TP=-1.5:LRA=9,afade=t=in:d=0.05" -ac 1 -ar 48000 $A/f1.wav
(cd $A && npx --yes hyperframes@0.8.229 transcribe f1.wav --model small --language es > /dev/null && mv transcript.json f1.json)
cp $1 $2/proyecto/clips/camara.mp4
[[ -e $2/guion_pantalla.txt ]] || python3 -c "import json,sys;print('f1|'+' '.join(w['text'].strip() for w in json.load(open(sys.argv[1]))))" $A/f1.json > $2/guion_pantalla.txt
cat $2/guion_pantalla.txt
