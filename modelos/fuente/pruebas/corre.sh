#!/bin/bash
# corre.sh <segundos> <prueba.gd> [líneas] [--movil]: juega sin pantalla y corta en cuanto un error impide seguir
. "$(dirname "$0")/entorno.sh"; L=$S/out_$(basename $2 .gd)$(echo "$4" | tr -d ' -').log
# cada prueba con su propia carpeta de partida: corren varias a la vez
export XDG_DATA_HOME="${L%.log}_datos"; rm -rf "$XDG_DATA_HOME"; mkdir -p "$XDG_DATA_HOME"
timeout $1 $G --headless --path . --fixed-fps 30 -s $P/$(basename $2) ${4:+-- $4} > $L 2>&1 & Q=$!
while kill -0 $Q 2>/dev/null; do sleep 0.5; if grep -q "SCRIPT ERROR" $L && grep -qE "\] _initialize|\] pasar|\] _ready \(res://scripts/juego|at: _initialize|at: _ready \(res://scripts/juego" $L; then sleep 1; kill $Q; echo CORTADA; fi; done
# si el motor se cae a media prueba, que cuente como falla y no como "0 FALLA"
grep -q "handle_crash" $L && echo "FALLA el juego se cerró solo" >> $L
grep -v "^\s*$" $L | cut -c1-230 | grep -A4 -E "BIEN|FALLA|ERROR|vida|carga|CORT|seres|encargos|mutantes tras" | grep -v "^--" | awk '!v[$0]++' | head -${3:-70}
