#!/bin/bash
# Corre todas las pruebas, cuatro a la vez para no ahogar el equipo. Cada prueba*.gd dice arriba cómo se corre y cuántos BIEN espera:
#   # todas: --movil = 16
# Para agregar una prueba basta esa línea; este archivo no se toca
. "$(dirname "$0")/entorno.sh"
una(){ n=${1##* = }; x=${1% = *}; x=${x# }; [ "$1" = " = $n" ] && x=; L="$S/r_$2$(echo "$x" | tr -d ' -').txt"
bash "$P/corre.sh" 110 "$2.gd" 200 "$x" > "$L"; b=$(grep -c BIEN "$L"); f=$(grep -cE 'FALLA|SCRIPT ERROR|CORTADA' "$L")
[ $f = 0 ] && [ $b != $n ] && { f=1; echo "FALLA esperaba $n BIEN" >> "$L"; }; echo "$2 $x: $b BIEN, $f FALLA"; }
export -f una; export S P G SELVA
for a in "$P"/prueba*.gd; do grep '^# todas:' "$a" | sed "s/^# todas://" | while IFS= read -r l; do printf '%s\0%s\0' "$l" "$(basename "$a" .gd)"; done; done | xargs -0 -n 2 -P 4 bash -c 'una "$1" "$2"' _ > "$S/todas.txt"
cat "$S/todas.txt"; awk '{b+=$(NF-3); f+=$(NF-1)} END {print "En total, " NR " corridas: " b " BIEN, " f " FALLA"}' "$S/todas.txt"
