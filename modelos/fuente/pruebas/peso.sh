#!/bin/bash
# peso.sh [0|1]: peso de seis lugares del celular en perfil Fluido (0, el de siempre) o Detallado (1). Tarda cerca de un minuto. DETALLE=1 dice cada lado
. "$(dirname "$0")/entorno.sh"; PERFIL=${1:-0} timeout 170 xvfb-run -a -s "-screen 0 1280x720x24" "$G" --path . --resolution 852x393 --rendering-method gl_compatibility --windowed --fixed-fps 12 -s "$P/peso.gd" -- --movil --tactil 2>&1 | grep -E "BIEN|FALLA|ERROR|lado"
