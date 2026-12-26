# Animaciones del cazador: andar, trotar, correr, agacharse, tres golpes de machete y nado (crol y flotar). uso: python3 cazador.py <entrada.glb> <salida.glb>
# Nado: el juego pone los pies del modelo 1.18 m bajo la superficie: aquí el agua está en y = 1.18.
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from huesos import *
FPS=30; pi2=2*np.pi; AGUA=1.18; K=curva
def brazo(P,l,meta,polo,mano):
    a,b,c=('arm_'+l,'forearm_'+l,'hand_'+l); P.pon('shoulder_'+l,giro(0,0,0)); h=P.donde('chest')+P.dir('chest')@(P.g.P0[P.g.id[a]]-P.g.P0[P.g.id['chest']]); P.dos(a,b,c,h+np.array(meta),None,polo=polo); P.pon(c,P.dir(b)@mano,abs_=True)
def crol(g):
    def pose(t):
        P=Pose(g); a=pi2*t/1.6; r=24*np.sin(a+.5); H0=g.P0[g.id['hips']]; P.pon('root')
        P.pon('hips',rx(np.radians(79+1.5*np.sin(2*a)))@ry(np.radians(r*.45)),np.array([.015*np.sin(a),AGUA-.17+.015*np.sin(2*a+1),-.42])-H0)
        P.pon('spine',giro(-3,r*.3)); P.pon('chest',giro(-7,r*.45,4*np.sin(a+.3))); P.pon('neck',giro(-26,-r*.55)); P.pon('head',giro(-30,-r*.5))
        for l,m,f in(('l',1,0.),('r',-1,.5)):
            # mano: entra al frente, jala por debajo hasta la cadera, sale y vuelve por arriba con el codo alto
            q=(t/1.6+f)%1; k=[(0,(.03,-.02,.58)),(.12,(.05,-.16,.55)),(.26,(.12,-.42,.34)),(.40,(.06,-.50,.02)),(.53,(.10,-.33,-.36)),(.62,(.20,-.04,-.46)),(.74,(.36,.17,-.20)),(.86,(.26,.20,.24)),(1,(.03,-.02,.58))]
            i=K(q,*k); po=K(q,(0,(.7,.7,0)),(.26,(1,.45,.1)),(.45,(.9,.4,-.4)),(.62,(.5,1,-.2)),(.80,(.6,1,.1)),(1,(.7,.7,0))); brazo(P,l,(i[0]*m,i[1],i[2]),(po[0]*m,po[1],po[2]),giro(K(q,(0,-4),(.2,-22),(.5,12),(.65,28),(.9,-8),(1,-4))))
        for l,s in(('l',1),('r',-1)):
            w=np.sin(3*a+(0 if s>0 else np.pi)); w2=np.sin(3*a-.9+(0 if s>0 else np.pi)); P.pon('thigh_'+l,giro(3-15*w,0,2*s)); P.pon('shin_'+l,giro(13+13*w2)); P.pon('foot_'+l,giro(48+12*np.sin(3*a-1.7+(0 if s>0 else np.pi))))
        return P
    return 1.6,pose
def flota(g):
    def pose(t):
        P=Pose(g); a=pi2*t/2; H0=g.P0[g.id['hips']]; P.pon('root'); y=.028*np.sin(2*a)
        P.pon('hips',giro(13+2*np.sin(a),4*np.sin(a),2.5*np.sin(a+1)),np.array([.02*np.sin(a),.63+y,-.10])-H0); P.pon('spine',giro(3,-3*np.sin(a))); P.pon('chest',giro(-2+1.5*np.sin(2*a),-4*np.sin(a),-2*np.sin(a+1))); P.pon('neck',giro(-8-1.5*np.sin(2*a),3*np.sin(a))); P.pon('head',giro(-7,7*np.sin(a*1+.4)))
        for l,m in(('l',1),('r',-1)):
            # las manos barren el agua hacia afuera y hacia adentro
            q=a+(0 if m>0 else .5); brazo(P,l,(m*(.33+.15*np.sin(q)),-.25+.045*np.sin(2*q),.33-.06*np.cos(q)),(m*1.,-.5,-.55),giro(-14*np.cos(q),0,m*20*np.cos(q)))
            # pedaleo: una pierna sube mientras la otra empuja
            w=a+(0 if m>0 else np.pi); P.pon('thigh_'+l,giro(-42-22*np.sin(w),0,m*(15+6*np.cos(w)))); P.pon('shin_'+l,giro(62+30*np.sin(w-1.1))); P.pon('foot_'+l,giro(22+16*np.sin(w-2)))
        return P
    return 2.,pose
def pisada(ph,ap,S,adel,alto,gc,gl,gs):
    # un pie en el ciclo: talón, planta, punta y vuelo. S = lo que recorre el suelo bajo el pie; devuelve (z, alza, giro, cuánto doblan los dedos)
    ph%=1
    if ph<ap: u=ph/ap; g=K(u,(0,gc),(.20,0),(.52,0),(1,gl)); return adel-S*u,0.,g,max(g,0)
    u=(ph-ap)/(1-ap); m=-S*(1-ap)/ap; z=(2*u**3-3*u*u+1)*(adel-S)+(u**3-2*u*u+u)*m+(-2*u**3+3*u*u)*adel+(u**3-u*u)*m
    return z,K(u,(0,0),(.36,alto),(.72,alto*.42),(1,0)),K(u,(0,gl),(.22,gs),(.58,gs*.35),(.86,gc),(1,gc)),K(u,(0,gl),(.3,0),(1,0))
class Cuerpo:
    # traduce ángulos y apoyos sencillos a una postura entera. l = izquierda (+X), r = derecha
    def __init__(s,g):
        s.g=g; s.pie={}
        for l in 'lr':
            v=g.V[(g.W*np.isin(g.J,[g.id['foot_'+l],g.id['foot_%s_half'%l]])).sum(1)>.5]; s.pie[l]=(g.P0[g.id['foot_'+l]],np.array([0,0,v[:,2].min()+.03]),np.array([0,0,g.P0[g.id['toes_'+l]][2]]))
    def pose(s,f):
        g=s.g; P=Pose(g); v=lambda k:f.get(k,0.); P.pon('root'); P.pon('hips',giro(v('rp'),v('ry'),v('rr')),(v('x'),v('y'),v('z'))); P.pon('spine',giro(v('sp'),v('sy'),v('sr'))); P.pon('chest',giro(v('cp'),v('cy'),v('cr')))
        # la cabeza se queda mirando al frente aunque el tronco gire; el cuello reparte
        kd=giro(v('kp'),v('ky'),v('kr')); P.pon('neck',m_de(slerp(q_de(P.dir('chest')),q_de(kd),.5)),abs_=True); P.pon('head',kd,abs_=True); P.pon('mochila',giro(v('mp'),0,v('mr')))
        for l,m in(('l',1),('r',-1)):
            z,al,gi,de=f['pie_'+l]; an,talon,punta=s.pie[l]; D=ry(np.radians(m*v('abre_pie')+f.get('yp_'+l,0)))@rx(np.radians(gi)); ej=punta if gi>0 else talon; b=np.array([m*v('ancho')+f.get('xp_'+l,0.),al,z]); r0=np.array([0,an[1],an[2]])
            meta=b+ej-np.array([0,0,an[2]])+D@(r0-ej); q=P.dir('hips')@np.array([m*v('rodilla'),0,1.]); P.dos('thigh_'+l,'shin_'+l,'foot_'+l,meta,D,polo=q,eje=(1,0,0)); P.pon('toes_'+l,giro(-de))
            P.pon('shoulder_'+l,giro(0,-m*v('sz_'+l),m*v('su_'+l))); a,b2,c=('arm_'+l,'forearm_'+l,'hand_'+l); mu=f.get('mu_'+l,(0,0,0))
            if 'mano_'+l in f:
                P.dos(a,b2,c,f['mano_'+l],None,polo=f['codo_'+l],eje=(-1,0,0)); i=g.id[b2]; P.D[i]=P.D[i]@ry(np.radians(mu[1]*.45)); P.pon(c,giro(mu[0],mu[1]*.55,mu[2]))
            else: P.pon(a,giro(-v('ax_'+l),-m*v('ay_'+l),m*v('az_'+l))); P.pon(b2,giro(-v('ex_'+l),-m*v('ey_'+l))); P.pon(c,giro(*mu))
            P.pon('fingers_'+l,giro(0,0,-m*f.get('de_'+l,35)))
        return P
    def clip(s,nom,dur,fn,ciclo=False,blandos=(('ex_l',3.2,.55),('ex_r',3.2,.55),('mp',4,.3),('mr',3,.3))):
        n=int(round(dur*FPS)); F=[fn(0. if ciclo and i==n else i/FPS) for i in range(n+1)]
        for k,fr,am in blandos:
            if k in F[0]:
                for f,x in zip(F,resorte([f[k] for f in F],FPS,fr,am,ciclo)): f[k]=float(x)
        if ciclo: F[-1]=dict(F[0])
        Ps=[s.pose(f) for f in F]; s.g.anims[nom]=(FPS,[P.fin() for P in Ps]); e=[P.err for P in Ps]; print('  %-8s %.2fs falta de alcance %.3f (cuadro %d)'%(nom,dur,max(e),int(np.argmax(e)))); return Ps
def marcha(c,nom,T,vel,ap,adel,alto,gc,gl,gs,o):
    # un ciclo completo: el pie izquierdo toca en 0 y el derecho a la mitad, así las tres marchas se mezclan sin tropezar
    S=vel*T*ap; q=lambda k,d=0.: o.get(k,d); mid=ap/2
    def f(t):
        p=t/T; a=pi2*p; w=np.cos(a-.25); l2=np.cos(2*pi2*(p-mid)); apoyo=np.sin(pi2*(p+.25-mid)) # +1 cuando carga en la izquierda
        d=dict(pie_l=pisada(p,ap,S,adel,alto,gc,gl,gs),pie_r=pisada(p+.5,ap,S,adel,alto,gc,gl,gs),ancho=q('ancho'),abre_pie=q('abre',5),rodilla=.10,
            x=q('lado')*apoyo,y=q('y')+q('bota')*l2,z=q('z')+.012*np.sin(2*a+.6),rp=q('lean')+q('cabecea')*np.cos(2*a+.5),ry=-q('cadera')*np.cos(a),rr=q('cae')*np.sin(pi2*(p+.25-mid)+.5),
            sp=q('lean')*.25,sy=q('cadera')*.5*np.cos(a-.1),sr=-q('cae')*.65*np.sin(pi2*(p+.25-mid)+.3),cp=q('pecho')-q('cabecea')*np.cos(2*a+.1),cy=(q('cadera')*.5+q('hombros'))*np.cos(a-.2),cr=-q('cae')*.5*apoyo,
            kp=q('mira')+q('cabecea')*.6*np.cos(2*a-.4),ky=1.5*np.cos(a-.3),kr=-.8*apoyo,mp=q('salta')*np.cos(2*a+1),mr=q('salta')*.7*np.sin(a))
        for l,m in(('l',-1),('r',1)):
            b=w*m; k=q('arma') if l=='r' else 1.; d['ax_'+l]=q('ax0')+q('ax')*b*(k or 1.); d['az_'+l]=q('az')-2*b; d['ay_'+l]=q('ay')*max(b,0); d['ex_'+l]=q('ex0')+(q('arco') if l=='l' else 0)+q('ex')*np.cos(a-.55)*m; d['ey_'+l]=q('ey'); d['sz_'+l]=q('sz')*b; d['su_'+l]=q('su')+1.2*l2; d['mu_'+l]=(q('muneca')+6*np.sin(a-.5)*m,0,0); d['de_'+l]=q('dedos',35)
        return d
    c.clip(nom,T,f,True); print('           pisa sin resbalar a %.2f m/s'%vel)
def agacha(c):
    # quieto y agachado: un pie adelante, el talón de atrás levantado, respira y mira alrededor
    def f(t):
        a=pi2*t/3; r=np.sin(a); d=dict(pie_l=(.20,0,0,0),pie_r=(-.24,0,34,34),ancho=.13,abre_pie=10,rodilla=.25,x=.012*np.sin(a+.5),y=-.33+.006*r,z=-.03,rp=16,ry=-8,rr=1*r,sp=10+.8*r,sy=3,cp=8-1.2*r,cy=5+1.5*np.sin(a+.6),kp=4,ky=5*np.sin(a-.4),mp=0.,mr=0.)
        for l in 'lr': d['ax_'+l]=22+(6 if l=='r' else 0); d['az_'+l]=3; d['ex_'+l]=(52 if l=='r' else 80)+2*r; d['ey_'+l]=14; d['sz_'+l]=5; d['su_'+l]=1.5*r; d['mu_'+l]=(12,0,0); d['de_'+l]=50
        return d
    c.clip('crouch',3.,f,True)
def corta(c):
    # tres golpes seguidos: tajo cruzado, revés y remate a dos manos. El filo pega a los .38 s (.435 el remate): el juego los corre a 1.9x y 1.45x
    def pies(t,*q):
        # cada paso: (lado, sale, llega, de z, a z)
        r={}
        for l in 'lr':
            z=0.; al=0.; gi=0.
            for (m,t0,t1,z0,z1,giro_pie) in q:
                if m!=l: continue
                u=np.clip((t-t0)/(t1-t0),0,1); z=z0+(z1-z0)*(3*u*u-2*u**3); al=.09*np.sin(np.pi*u); gi=K(u,(0,giro_pie),(.35,24),(.8,-14),(1,0))
            r['pie_'+l]=(z,al,gi,max(gi,0))
        return r
    def tajo(t):
        d=pies(t,('l',.10,.33,0,.30,0)); d.update(ancho=.13,abre_pie=9,rodilla=.22,x=K(t,(0,0),(.18,-.03),(.42,.04),(.95,.03)),y=K(t,(0,-.03),(.18,-.05),(.38,-.12),(.55,-.14),(.95,-.10)),z=K(t,(0,0),(.18,-.05),(.38,.15),(.55,.18),(.95,.14)),
            rp=K(t,(0,1),(.18,-3),(.40,7),(.95,5)),ry=K(t,(0,0),(.17,-20),(.36,14),(.5,20),(.95,14)),sy=K(t,(0,0),(.19,-14),(.38,12),(.5,16),(.95,10)),cy=K(t,(0,0),(.21,-24),(.40,20),(.54,26),(.95,16)),sp=K(t,(0,0),(.2,-4),(.42,9),(.95,5)),cp=K(t,(0,0),(.2,-5),(.42,9),(.95,4)),cr=K(t,(0,0),(.2,8),(.42,-7),(.95,-3)),
            kp=K(t,(0,2),(.38,8),(.95,4)),ky=K(t,(0,0),(.2,-8),(.45,8),(.95,4)),mp=K(t,(0,0),(.3,-4),(.5,7),(.95,0)),mr=0.)
        d['mano_r']=K(t,(0,(-.29,.97,.10)),(.10,(-.46,1.32,.04)),(.20,(-.52,1.66,-.10)),(.27,(-.52,1.66,.10)),(.33,(-.34,1.46,.50)),(.38,(-.05,1.24,.66)),(.44,(.22,1.02,.54)),(.55,(.40,.86,.26)),(.72,(.40,.88,.20)),(.95,(.34,.95,.22)))
        d['codo_r']=K(t,(0,(-.6,-.3,-1)),(.20,(-.8,-.6,-.3)),(.38,(-.6,-1,0)),(.55,(-.5,-.8,.3)),(.95,(-.6,-1,.1))); d['mu_r']=K(t,(0,(5,0,0)),(.20,(-15,-55,0)),(.30,(5,-75,0)),(.38,(48,-85,0)),(.50,(55,-80,0)),(.95,(25,-20,0)))
        d['mano_l']=K(t,(0,(.29,.97,.06)),(.20,(.30,1.26,.50)),(.38,(.60,1.18,.22)),(.55,(.66,1.10,-.12)),(.95,(.50,.98,.20))); d['codo_l']=(.4,-1,-.5); d['mu_l']=(10,0,0); d['de_r']=112; d['de_l']=60; d['su_r']=K(t,(0,0),(.2,12),(.45,-2),(.95,0)); d['sz_r']=K(t,(0,0),(.2,-10),(.42,18),(.95,6)); return d
    def reves(t):
        d=pies(t,('l',-1,-.9,.30,.30,0),('r',.12,.35,0,.34,0)); d.update(ancho=.13,abre_pie=9,rodilla=.22,x=K(t,(0,.03),(.2,.05),(.42,-.04),(.95,-.02)),y=K(t,(0,-.10),(.2,-.14),(.40,-.10),(.95,-.07)),z=K(t,(0,.14),(.2,.12),(.40,.24),(.95,.18)),
            rp=K(t,(0,5),(.2,6),(.40,2),(.95,0)),ry=K(t,(0,14),(.18,24),(.36,-10),(.5,-18),(.95,-12)),sy=K(t,(0,10),(.2,18),(.38,-10),(.52,-15),(.95,-9)),cy=K(t,(0,16),(.22,30),(.40,-16),(.55,-26),(.95,-14)),sp=K(t,(0,5),(.2,7),(.42,0),(.95,0)),cp=K(t,(0,4),(.2,8),(.42,-3),(.95,-2)),cr=K(t,(0,-3),(.2,-7),(.42,7),(.95,4)),
            kp=5,ky=K(t,(0,4),(.2,10),(.45,-8),(.95,-3)),mp=K(t,(0,0),(.5,-5),(.95,0)),mr=0.)
        d['mano_r']=K(t,(0,(.34,.95,.22)),(.18,(.42,1.12,.12)),(.26,(.40,1.16,.28)),(.33,(.20,1.22,.64)),(.38,(-.10,1.27,.78)),(.44,(-.42,1.33,.62)),(.55,(-.68,1.42,.12)),(.72,(-.62,1.48,-.02)),(.95,(-.50,1.46,.10)))
        d['codo_r']=K(t,(0,(-.6,-1,.1)),(.22,(-.5,-.7,.5)),(.38,(-.7,-1,0)),(.55,(-.4,-1,-.4)),(.95,(-.8,-.8,-.3))); d['mu_r']=K(t,(0,(25,-20,0)),(.18,(-8,55,0)),(.30,(5,75,0)),(.38,(42,82,0)),(.50,(52,75,0)),(.95,(0,0,0)))
        d['mano_l']=K(t,(0,(.50,.98,.20)),(.2,(.34,1.00,.40)),(.42,(.66,1.22,.16)),(.6,(.68,1.20,.10)),(.95,(.44,1.12,.44))); d['codo_l']=(.4,-1,-.5); d['mu_l']=(10,0,0); d['de_r']=112; d['de_l']=60; d['su_r']=K(t,(0,0),(.5,6),(.95,8)); d['sz_r']=K(t,(0,6),(.2,18),(.5,-10),(.95,-4)); return d
    def remate(t):
        d=pies(t,('r',-1,-.9,.0,.0,0),('l',.14,.40,.0,.42,0)); d.update(ancho=.14,abre_pie=10,rodilla=.28,x=K(t,(0,0),(.95,0)),y=K(t,(0,-.05),(.20,-.02),(.30,-.02),(.435,-.20),(.56,-.27),(.72,-.25),(.957,-.12)),z=K(t,(0,.02),(.22,-.04),(.435,.20),(.56,.24),(.957,.15)),
            rp=K(t,(0,0),(.22,-7),(.435,14),(.56,20),(.75,18),(.957,8)),ry=K(t,(0,-8),(.22,-12),(.45,6),(.957,2)),sy=K(t,(0,-6),(.22,-6),(.45,4),(.957,0)),cy=K(t,(0,-10),(.22,-8),(.45,8),(.957,2)),sp=K(t,(0,0),(.22,-9),(.435,14),(.56,18),(.75,16),(.957,5)),cp=K(t,(0,0),(.22,-11),(.435,12),(.56,17),(.957,4)),
            kp=K(t,(0,2),(.22,-2),(.5,22),(.75,18),(.957,6)),mp=K(t,(0,0),(.3,-6),(.55,10),(.8,-2),(.957,0)),mr=0.)
        h=K(t,(0,(-.45,1.42,.10)),(.11,(-.34,1.72,.10)),(.22,(-.07,1.98,.06)),(.29,(-.05,1.97,.22)),(.36,(-.03,1.64,.62)),(.435,(-.01,1.12,.82)),(.50,(.01,.84,.78)),(.60,(.02,.70,.68)),(.75,(.0,.72,.68)),(.957,(-.18,.88,.46)))
        d['mano_r']=h; d['codo_r']=K(t,(0,(-.8,-.8,-.3)),(.10,(-.8,-.3,.5)),(.20,(-.45,-.1,1)),(.32,(-.45,-.5,1)),(.435,(-.55,-1,-.1)),(.957,(-.7,-.9,-.4))); d['mu_r']=K(t,(0,(0,0,0)),(.22,(-28,0,0)),(.32,(-12,0,0)),(.435,(40,0,0)),(.52,(30,0,0)),(.75,(14,0,0)),(.957,(10,0,0)))
        j=K(t,(0,0),(.16,1),(.66,1),(.88,0)); lib=np.array([.40,.96,.34]) if t>.4 else np.array([.44,1.12,.44]); d['mano_l']=np.array(h)*j+np.array([.075,-.03,-.02])*j+lib*(1-j); d['codo_l']=K(t,(0,(.4,-1,-.5)),(.22,(.6,-.1,1)),(.32,(.6,-.5,1)),(.435,(.8,-1,-.1)),(.957,(.4,-1,-.5))); d['mu_l']=K(t,(0,(10,0,0)),(.22,(-15,0,0)),(.435,(35,0,0)),(.957,(10,0,0))); d['de_r']=112; d['de_l']=K(t,(0,60),(.2,100),(.7,100),(.957,50))
        d['su_r']=d['su_l']=K(t,(0,0),(.22,16),(.45,0),(.957,0)); d['sz_r']=d['sz_l']=K(t,(0,0),(.22,-4),(.45,14),(.957,2)); return d
    return [(n,c.clip(n,30/30,h)) for n,h in(('attack',tajo),('attack2',reves),('attack3',remate))]
def filo(g,nom,Ps):
    # qué tan de frente va el filo cuando corta: 0° perfecto, 90° pegaría de plano
    q=[P.dir('hand_r')@np.array([0,-.10,.45])+P.donde('hand_r') for P in Ps]; o=[]
    for i in range(8,16): v=(q[i+1]-q[i-1])*FPS/2; e=P_dir=Ps[i].dir('hand_r')@np.array([0,-1.,0]); b=Ps[i].dir('hand_r')@np.array([0,0,1.]); v2=v-b*(v@b); o.append('%d:%.0f°/%.1f'%(i,np.degrees(np.arccos(np.clip(v2@e/np.linalg.norm(v2),-1,1))),np.linalg.norm(v)))
    print('   filo',nom,' '.join(o))
if __name__=='__main__':
    g=Glb(sys.argv[1])
    for n,h in(('swim',crol),('swim_idle',flota)):
        d,p=h(g); k=int(round(d*FPS)); Ps=[p(i%k/FPS) for i in range(k+1)]; g.anims[n]=(FPS,[x.fin() for x in Ps]); print(n,d,'falta de alcance %.3f'%max(x.err for x in Ps),'cabeza sobre el agua %.2f a %.2f'%(min(x.donde('head')[1] for x in Ps)-AGUA,max(x.donde('head')[1] for x in Ps)-AGUA))
    c=Cuerpo(g)
    marcha(c,'walk',1.,1.34,.62,.33,.085,-20,38,52,dict(ancho=.095,lado=.022,y=-.052,bota=.016,z=-.01,lean=2.5,cabecea=.8,cadera=6,cae=3.5,pecho=-1.5,hombros=7,mira=2,salta=1.2,ax0=2,ax=21,az=-9,ex0=20,ex=9,ey=8,sz=3,muneca=4))
    marcha(c,'jog',22/30,3.5,.35,.30,.17,-12,46,72,dict(ancho=.075,lado=.014,y=-.080,bota=-.030,z=0.,lean=7,cabecea=1.4,cadera=8,cae=4,pecho=-1,hombros=11,mira=4,salta=3,ax0=-10,ax=30,az=-5,ay=10,ex0=80,ex=12,ey=16,sz=5,su=1,muneca=30,arma=.85,dedos=75))
    marcha(c,'run',18/30,6.6,.24,.33,.30,-8,54,100,dict(ancho=.055,lado=.010,y=-.095,bota=-.034,z=0.,lean=12,cabecea=2,cadera=11,cae=4,pecho=0,hombros=16,mira=5,salta=5,ax0=-10,ax=46,az=-4,ay=16,ex0=88,ex=16,ey=18,sz=8,su=2,muneca=34,arma=.85,dedos=85))
    marcha(c,'crouch_walk',27/30,1.7,.62,.37,.10,-14,42,56,dict(ancho=.11,lado=.030,y=-.30,bota=.012,z=-.02,abre=8,lean=17,cabecea=1,cadera=8,cae=3,pecho=6,hombros=6,mira=5,salta=1,ax0=20,ax=13,az=2,arco=30,ex0=52,ex=8,ey=14,sz=6,muneca=12,dedos=50)); agacha(c)
    for n,Ps in corta(c): filo(g,n,Ps)
    g.guardar(sys.argv[2])
