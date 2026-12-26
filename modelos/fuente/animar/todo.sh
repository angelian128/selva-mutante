#!/bin/bash
# Rehace las animaciones de todos: bash modelos/fuente/animar/todo.sh <carpeta con los .glb de partida> (desde selva/)
A=modelos/fuente/animar; D=$1
for x in "jaguar felino" "jaguar_mutante felino salta" "alfa felino embiste,pisa,salta" "venado venado embiste" "carpincho robusto embiste,pisa"; do set -- $x; python3 $A/cuatro.py $D/$1.glb modelos/$1.glb $2 $3 & done
python3 $A/caiman.py $D/caiman.glb modelos/caiman.glb & python3 $A/caiman.py $D/caiman_mutante.glb modelos/caiman_mutante.glb escupe &
python3 $A/cazador.py $D/cazador.glb modelos/cazador.glb; wait
