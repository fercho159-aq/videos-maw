#!/bin/zsh
# Corta la toma, la pasa a 1080×1920 con color y ganancia. Uso: cortar.sh <toma.mov> "<a-b a-b ...>" [ganancia dB=0]
#   Tramos en segundos de la toma. Salen en el orden de la toma, aunque se escriban en otro.
#   COLOR=… cambia los filtros de color; COLOR=null deja la toma como está.
#   Agrega 3 s de último cuadro congelado: la cámara no se acaba antes que la tarjeta final.
set -e
[[ -f $1 && -n $2 ]] || { sed -n '2,5p' $0; exit 1; }
tr=$(ffprobe -v error -select_streams v:0 -show_entries stream=color_transfer -of csv=p=0 $1 | head -1 | tr -d ,)
[[ $tr != (arib-std-b67|smpte2084) ]] || { echo "la toma es HDR ($tr): pásala antes a SDR bt709"; exit 1; }
COLOR=${COLOR:-"curves=master='0/0.02 0.25/0.26 0.6/0.64 0.85/0.84 1/0.95',huesaturation=colors=b+c:saturation=-0.75:intensity=-0.15,colorbalance=rs=-0.03:bs=0.03:rm=0.02:bm=-0.02:rh=0.02:bh=-0.02,unsharp=5:5:0.45"}
K=$(for s in ${=2}; do printf 'between(t,%s,%s)+' ${s%-*} ${s#*-}; done); K=${K%+}
mkdir -p trabajo; O=trabajo/${${1:t}:r}_corte.mp4
ffmpeg -nostdin -loglevel error -y -i $1 \
  -vf "select='$K',setpts=N/FRAME_RATE/TB,scale=1080:1920:force_original_aspect_ratio=increase:flags=lanczos,crop=1080:1920,$COLOR,tpad=stop_mode=clone:stop_duration=3" \
  -af "aselect='$K',asetpts=N/SR/TB,highpass=f=80,volume=${3:-0}dB,alimiter=limit=0.89" \
  -r 30000/1001 -c:v libx264 -crf 16 -preset slow -pix_fmt yuv420p -c:a aac -b:a 192k $O
echo "$O · voz $(ffprobe -v error -select_streams a:0 -show_entries stream=duration -of csv=p=0 $O) s"
