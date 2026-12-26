#!/bin/bash
# Las siete pruebas de siempre, en dos tandas para no ahogar el equipo. Esperado en la 0.7: 33, 33, 14, 18, 25, 15 y 58 BIEN, 0 FALLA
. "$(dirname "$0")/entorno.sh"; u(){ L="$S/r_$1$(echo "$2" | tr -d " -").txt"; bash $P/corre.sh 110 $1.gd 200 "$2" > "$L"; echo "$1 $2: $(grep -c BIEN "$L") BIEN, $(grep -cE 'FALLA|SCRIPT ERROR|CORTADA' "$L") FALLA"; }
u prueba & u prueba --movil & u prueba2 & wait; u prueba3 & u prueba4 --movil & u prueba5 --movil & wait; u prueba6 "--movil --tactil --iphone"
