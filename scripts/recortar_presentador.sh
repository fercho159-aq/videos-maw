#!/bin/zsh
# Recorta a la persona para que los gráficos pasen por detrás de su cabeza: clips/camara.mp4 -> clips/presentador-alpha.webm
# Uso: recortar_presentador.sh piezas/<pieza>. Unos 5 min por minuto de video; se repite solo si cambia camara.mp4.
set -e
P=$1/proyecto; [[ -f $P/clips/camara.mp4 ]] || { sed -n '2,3p' $0; exit 1; }
export TMPDIR=$PWD/trabajo/tmp; mkdir -p $TMPDIR; T=$(mktemp -d); trap 'rm -rf $T' EXIT
npx --yes hyperframes@0.8.229 remove-background $P/clips/camara.mp4 -o $T/m.webm > $T/log 2>&1 || { tail -20 $T/log; exit 1; }
# libvpx-vp9 en la entrada: el decodificador nativo de ffmpeg descarta el alfa
ffmpeg -nostdin -loglevel error -y -c:v libvpx-vp9 -i $T/m.webm -i $P/clips/camara.mp4 -filter_complex \
  "[0:v]alphaextract,erosion,erosion,gblur=sigma=1.3[a];[1:v]format=yuv420p[c];[c][a]alphamerge,format=yuva420p" \
  -an -c:v libvpx-vp9 -pix_fmt yuva420p -b:v 0 -crf 26 -row-mt 1 -auto-alt-ref 0 -metadata:s:v alpha_mode=1 $T/f.webm
mv $T/f.webm $P/clips/presentador-alpha.webm; echo "listo: $P/clips/presentador-alpha.webm"
