#!/bin/bash
# estudio.sh <toma.json>: retrata animaciones sin cargar el valle (ver estudio.gd)
. "$(dirname "$0")/entorno.sh"; ESTUDIO=$1 timeout 280 xvfb-run -a -s "-screen 0 1280x720x24" $G --path . --rendering-method gl_compatibility --windowed -s $P/estudio.gd > $S/estudio_$(basename $1 .json).log 2>&1; grep -A3 "SCRIPT ERROR" $S/estudio_$(basename $1 .json).log | head -20
