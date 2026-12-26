#!/bin/bash
# Las siete pruebas de siempre, en tandas para no ahogar el equipo. Esperado en la 0.7: 33, 33, 14, 18, 25 y 15 BIEN, 0 FALLA
. "$(dirname "$0")/entorno.sh"; u(){ bash $P/corre.sh 110 $1.gd 200 $2 > $S/r_$1$2.txt; echo "$1 $2: $(grep -c BIEN $S/r_$1$2.txt) BIEN, $(grep -cE 'FALLA|SCRIPT ERROR|CORTADA' $S/r_$1$2.txt) FALLA"; }
u prueba & u prueba --movil & u prueba2 & wait; u prueba3 & u prueba4 --movil & u prueba5 --movil & wait; u prueba6 & u prueba6 --movil & wait
