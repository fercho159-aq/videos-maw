#!/bin/zsh
# Crea piezas/<ep>-<tema>/proyecto a partir de la plantilla. Uso, desde la raíz de la serie: nuevo.sh piezas/ep01-tema [carpeta de plantilla]
set -e
S=${0:A:h:h}; R=$PWD
[[ $1 == piezas/*-* ]] || { sed -n 2p $0; exit 1; }
[[ -d marca/fuentes && -d sfx ]] || { echo "corre esto desde la raíz de la serie (falta marca/ o sfx/)"; exit 1; }
PL=${2:-plantilla-serie}; P=$1/proyecto; id=${${1:t}%%-*}; id=${id:l}
[[ ! -e $P/index.tpl ]] || { echo "$P ya existe: no lo toco"; exit 1; }
mkdir -p $P/{audio,clips,vendor} $1/qa
for d in fuentes mg; do ln -sfn ../../../marca/$d $P/$d; done
ln -sfn ../../../sfx $P/sfx
cp $S/base/marca/gsap.min.js $P/vendor/
cp $PL/index.tpl $P/
for f in video hyperframes package meta; do sed "s/-ejemplo/-$id/g" $PL/$f.json > $P/$f.json; done
echo "pieza lista: $P"
