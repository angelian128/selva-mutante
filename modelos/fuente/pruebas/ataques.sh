#!/bin/bash
# ataques.sh ciervo_mutante:embiste:10,tapir_mutante:pisa:5 [cada cuántos cuadros] [cuántas fotos]: retrata los golpes especiales (ver ataques.gd). Fotos en $S/ataque_*.jpg
. "$(dirname "$0")/entorno.sh"; ALTO=${ALTO:-300} CADA=${2:-3} TOTAL=${3:-16} ATAQUES=$1 timeout 580 xvfb-run -a -s "-screen 0 1280x720x24" $G --path . --resolution 533x300 --windowed --rendering-method gl_compatibility --fixed-fps 30 -s $P/ataques.gd -- --movil 2>&1 | grep -A3 "SCRIPT ERROR"
