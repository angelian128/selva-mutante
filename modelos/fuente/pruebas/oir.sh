#!/bin/bash
# oir.sh [oir | oir_lugares]. Graba en $S/juego.wav lo que se oye en 65 segundos de juego (día, peligro, pelea, noche, lluvia). Tarda minuto y medio. MARCA dice en qué segundo empieza cada parte
. "$(dirname "$0")/entorno.sh"
timeout 200 xvfb-run -a -s "-screen 0 320x240x24" $G --path . --rendering-method gl_compatibility --fixed-fps 30 --write-movie $S/oir.avi -s $P/${1:-oir}.gd -- --movil 2>&1 | grep -E "MARCA|SCRIPT ERROR"
ffmpeg -y -v error -i $S/oir.avi -vn $S/juego.wav && rm $S/oir.avi && ls -la $S/juego.wav
