#!/bin/bash
# Las dieciséis pruebas de siempre, en cinco tandas para no ahogar el equipo. Esperado: 37, 37, 14, 18, 25, 15, 64, 16, 16, 17, 27, 27, 20, 25, 20, 16, 18 y 3 BIEN, 0 FALLA
. "$(dirname "$0")/entorno.sh"; u(){ L="$S/r_$1$(echo "$2" | tr -d " -").txt"; bash $P/corre.sh 110 $1.gd 200 "$2" > "$L"; echo "$1 $2: $(grep -c BIEN "$L") BIEN, $(grep -cE 'FALLA|SCRIPT ERROR|CORTADA' "$L") FALLA"; }
u prueba & u prueba --movil & u prueba2 & wait; u prueba3 & u prueba4 --movil & u prueba5 --movil & wait; u prueba6 "--movil --tactil --iphone" & u prueba7 & u prueba7 --movil & u prueba8 --movil & wait; u prueba9 & u prueba9 --movil & u prueba10 --movil & u prueba_historia --movil & wait; u prueba11 --movil & u prueba_cueva --movil & u prueba_ruinas --movil & u prueba_recoger --movil & wait
