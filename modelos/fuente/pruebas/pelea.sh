#!/bin/bash
# pelea.sh frente,salto,maroma,venda,muere,izq [cada cuántos cuadros]: el cazador peleando, sobre un piso liso, dentro del juego. Fotos en $S/pelea_*.jpg y una tira por fila en $S/pelea.jpg
. "$(dirname "$0")/entorno.sh"; rm -f $S/pelea_*.jpg; ALTO=${ALTO:-300} CADA=${2:-3} PELEA=$1 timeout 280 xvfb-run -a -s "-screen 0 1280x720x24" $G --path . --resolution 533x300 --windowed --rendering-method gl_compatibility --fixed-fps 30 -s $P/pelea.gd -- --movil 2>&1 | grep -A3 "SCRIPT ERROR"
python3 - "$1" <<'P'
import glob,os,sys
from PIL import Image
S=os.environ['S']; F=[sorted(glob.glob(S+'/pelea_%s_[0-9]*.jpg'%q)) for q in sys.argv[1].split(',')]; w=190; o=Image.new('RGB',(w*max(map(len,F)),w*len(F)))
for i,f in enumerate(F):
    for k,x in enumerate(f): o.paste(Image.open(x).resize((w,w)),(k*w,i*w))
o.save(S+'/pelea.jpg'); print(o.size)
P
