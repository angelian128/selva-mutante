# Animaciones del cazador: quieto, mirar alrededor, apuntar, saltar, caer de alto, andar, trotar, correr, agacharse, tres golpes de machete, maroma y salto atrás, vendarse, comer, caer vencido y nado (crol y flotar). uso: python3 cazador.py <entrada.glb> <salida.glb>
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
AGARRE=np.array([-.022,-.095,.06]); EJE=np.array([0,.17,.985])  # medidas de la lanza, acordadas con scripts/jugador.gd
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
            if 'lanza' in f: s.empuna(P,l,m,f)
            elif 'mano_'+l in f:
                P.dos(a,b2,c,f['mano_'+l],None,polo=f['codo_'+l],eje=(-1,0,0)); i=g.id[b2]; P.D[i]=P.D[i]@ry(np.radians(mu[1]*.45)); P.pon(c,giro(mu[0],mu[1]*.55,mu[2]))
            else: P.pon(a,giro(-v('ax_'+l),-m*v('ay_'+l),m*v('az_'+l))); P.pon(b2,giro(-v('ex_'+l),-m*v('ey_'+l))); P.pon(c,giro(*mu))
            P.pon('fingers_'+l,giro(0,0,-m*f.get('de_'+l,35)))
        return P
    def empuna(s,P,l,m,f):
        # lanza = (punto que agarra la derecha, dirección hacia la punta). Cuelga de hand_r: el puño la toma en AGARRE y, en reposo, apunta a EJE. La izquierda va medio metro más adelante
        A,u=(np.array(x,float) for x in f['lanza']); u/=np.linalg.norm(u); e=EJE/np.linalg.norm(EJE); a,b,c='arm_'+l,'forearm_'+l,'hand_'+l; off=AGARRE*(-m,1,1); q=A+u*(.5 if l=='l' else 0); an=P.dir('chest')@np.array([0,-1.,0])
        for _ in range(6):
            # el puño gira sobre el asta hasta seguir la línea del antebrazo
            y=-(an-u*(an@u)); y/=np.linalg.norm(y); y0=np.array([0,1.,0]); y0=y0-e*(y0@e); y0/=np.linalg.norm(y0); D=np.stack([np.cross(y,u),y,u],1)@np.stack([np.cross(y0,e),y0,e],1).T
            if l=='l':
                # esta mano solo acompaña: el asta le cruza la palma en diagonal y la muñeca no se quiebra
                w=np.cross(-y,an); se=np.linalg.norm(w); w/=max(se,1e-6); q9=np.radians(np.clip(np.degrees(np.arctan2(se,-(y@an)))-15,0,42)); X=np.array([[0,-w[2],w[1]],[w[2],0,-w[0]],[-w[1],w[0],0]]); D=(np.eye(3)+np.sin(q9)*X+(1-np.cos(q9))*X@X)@D
            P.dos(a,b,c,q-D@off,D,polo=f['codo_'+l],eje=(-1,0,0)); an=P.donde(c)-P.donde(b); an/=np.linalg.norm(an)
        s.dobla=max(getattr(s,'dobla',0),float(np.degrees(np.arccos(np.clip(-(D@np.array([0,1.,0]))@an,-1,1))))); s.hueco=max(getattr(s,'hueco',0),float(np.linalg.norm(P.donde(c)+D@off-q)))
    def clip(s,nom,dur,fn,ciclo=False,blandos=(('ex_l',3.2,.55),('ex_r',3.2,.55),('mp',4,.3),('mr',3,.3)),FPS=FPS):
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
def quieto(c):
    # parado: el peso pasa de una pierna a la otra, la rodilla libre se afloja y el pecho respira. Los pies no se despegan
    T=8.
    def base(t,peso,res):
        # peso: +1 cargado en la izquierda, -1 en la derecha. res: -1 a 1, el aire que entra
        d=dict(pie_l=(.055,0,0,0),pie_r=(-.075,0,0,0),xp_l=.015,xp_r=-.012,yp_l=2,yp_r=-9,ancho=.105,abre_pie=8,rodilla=.16,x=.060*peso,y=-.030-.012*abs(peso)+.003*res,z=-.006,rp=1.5,ry=-3-2*peso,rr=-5.5*peso,
            sp=1.5-.4*res,sy=2+1.*peso,sr=3.9*peso,cp=1.-1.5*res,cy=1.+1.*peso,cr=3.2*peso,kp=2-.5*res,ky=1.5*peso,kr=-1.2*peso,mp=.5*res,mr=0.)
        for l,m in(('l',1),('r',-1)): d['ax_'+l]=(5 if l=='r' else 2)-1.2*res-2*m*peso; d['az_'+l]=-7+1.3*res-1.5*m*peso; d['ay_'+l]=4; d['ex_'+l]=(26 if l=='r' else 21)+1.5*res; d['ey_'+l]=12; d['sz_'+l]=2-1.*res; d['su_'+l]=1.6*res-1.2*m*peso; d['mu_'+l]=(5+res,0,0); d['de_'+l]=44
        return d
    aire=lambda t: np.sin(pi2*t/4-.6)+.18*np.sin(2*pi2*t/4)
    carga=lambda t: np.tanh(2.4*np.sin(pi2*t/T))/np.tanh(2.4)
    def f(t):
        d=base(t,carga(t),aire(t)); d['ky']+=5*np.sin(pi2*t/T-.9); d['kp']+=1.2*np.sin(2*pi2*t/T+.5); return d
    def mira(t):
        # voltea hacia un lado, luego al otro, y se acomoda los hombros antes de volver
        k=lambda *q:K(t,*q); g=k((0,0),(.25,0),(.75,1),(1.55,1),(2.25,-1),(3.0,-1),(3.6,0),(4.4,0)); h=k((0,0),(3.45,0),(3.75,1),(4.0,.5),(4.4,0)); p=k((0,0),(.6,.7),(1.5,.7),(2.3,-.8),(3.1,-.8),(4.4,0))
        d=base(t,p,aire(t)*(1-abs(p)*.3)); d['ky']+=46*k((0,0),(.15,0),(.6,1),(1.5,1),(2.1,-1),(2.95,-1),(3.5,0),(4.4,0)); d['cy']+=13*g; d['sy']+=7*g; d['ry']+=3*g; d['kp']+=k((0,0),(.7,-3),(1.5,3),(2.2,-3),(3.0,2),(3.7,7),(4.4,0)); d['kr']+=-3*g
        for l in 'lr': d['su_'+l]+=11*h; d['sz_'+l]-=9*h; d['ex_'+l]+=10*h+4*abs(g); d['ax_'+l]-=4*h
        d['cp']-=4*h; return d
    b=(('ex_l',2.5,.6),('ex_r',2.5,.6)); c.clip('idle',T,f,True,b,12); c.clip('idle_look',4.4,mira,False,b,15)
def apunta(c):
    # postura de tiro: de perfil, el pie izquierdo hacia el blanco, el derecho atrás y abierto, rodillas sueltas. El tronco lo acomoda arquero.gd, que espera el pecho al frente
    def f(t):
        r=np.sin(pi2*t/4); d=dict(pie_l=(.17,0,0,0),pie_r=(-.21,0,0,0),xp_l=-.02,xp_r=-.05,yp_l=-14,yp_r=-46,ancho=.12,abre_pie=6,rodilla=.0,x=-.012,y=-.085+.004*r,z=-.030,rp=2,ry=-27,rr=0,sp=0,sy=16,cp=-1.*r,cy=11,mp=0.,mr=0.,kp=0,ky=0)
        for l in 'lr': d['ax_'+l]=30; d['az_'+l]=6; d['ex_'+l]=50; d['ey_'+l]=12; d['mu_'+l]=(0,0,0); d['de_'+l]=60
        return d
    c.clip('aim',4.,f,True,(),10)
def salta(c):
    # el cuerpo sube 6.9 m/s y baja igual: .726 s. Parado encoge las dos piernas; en carrera se abre en zancada y cae con la izquierda. De muy alto, manotea
    T=.726
    def f(t):
        k=lambda *q:K(t,*q); d=dict(ancho=k((0,.10),(.4,.12),(T,.13)),abre_pie=9,rodilla=.20,x=0.,y=k((0,.03),(.10,.05),(.36,.0),(.60,.02),(T,-.05)),z=k((0,.02),(.3,-.04),(T,-.02)),rp=k((0,3),(.12,-3),(.36,13),(.6,9),(T,11)),ry=k((0,0),(.36,-6),(T,-3)),rr=0.,
            sp=k((0,2),(.12,-6),(.36,9),(T,7)),cp=k((0,0),(.12,-9),(.36,7),(T,6)),cy=k((0,0),(.36,5),(T,2)),kp=k((0,-6),(.15,-8),(.40,8),(.6,16),(T,12)),mp=0.,mr=0.)
        d['pie_l']=(k((0,-.02),(.15,-.10),(.36,.10),(.58,.12),(T,.09)),k((0,.0),(.10,.02),(.34,.34),(.58,.07),(T,.0)),k((0,46),(.15,40),(.36,16),(.58,8),(T,0)),0.); d['pie_r']=(k((0,-.06),(.15,-.16),(.36,-.10),(.58,-.05),(T,-.08)),k((0,.0),(.12,.02),(.34,.27),(.58,.06),(T,.0)),k((0,52),(.15,48),(.36,34),(.58,16),(T,4)),0.)
        for l,m in(('l',1),('r',-1)): d['ax_'+l]=k((0,38),(.13,92 if l=='r' else 78),(.36,58),(.56,30),(T,22)); d['az_'+l]=k((0,4),(.13,16),(.36,34),(.56,40),(T,24)); d['ex_'+l]=k((0,52),(.13,40),(.36,58),(.56,36),(T,44)); d['ey_'+l]=12.; d['su_'+l]=k((0,4),(.13,14),(.5,6),(T,2)); d['sz_'+l]=0.; d['mu_'+l]=(6,0,0); d['de_'+l]=66
        return d
    def zancada(t):
        k=lambda *q:K(t,*q); d=dict(ancho=.07,abre_pie=5,rodilla=.10,x=0.,y=k((0,.02),(.12,.05),(.36,.01),(T,-.06)),z=k((0,.05),(.36,0),(T,-.02)),rp=k((0,12),(.14,4),(.36,10),(.6,14),(T,14)),ry=k((0,-10),(.30,-13),(.60,-10),(T,-6)),rr=k((0,0),(.3,3),(T,0)),
            sp=k((0,3),(.14,-3),(.4,6),(T,6)),sy=k((0,5),(.3,8),(T,4)),cp=k((0,0),(.14,-6),(.4,5),(T,4)),cy=k((0,12),(.3,17),(.6,13),(T,8)),kp=k((0,0),(.15,-4),(.5,8),(T,8)),mp=0.,mr=0.)
        d['pie_l']=(k((0,.16),(.14,.36),(.34,.44),(.56,.44),(T,.33)),k((0,.30),(.14,.46),(.34,.40),(.56,.15),(T,.0)),k((0,8),(.14,4),(.36,-2),(.56,-14),(T,-8)),0.)
        d['pie_r']=(k((0,-.40),(.14,-.54),(.34,-.52),(.56,-.34),(T,-.24)),k((0,.0),(.14,.10),(.34,.26),(.56,.30),(T,.22)),k((0,54),(.14,66),(.34,66),(.56,58),(T,48)),k((0,24),(.12,0)))
        for l,q in(('l',(-20,-44,-34,-18)),('r',(34,66,52,30))): d['ax_'+l]=k((0,q[0]),(.15,q[1]),(.42,q[2]),(T,q[3])); d['az_'+l]=k((0,2),(.25,16),(.5,24),(T,8)); d['ex_'+l]=k((0,78),(.2,62 if l=='l' else 74),(.5,58),(T,74)); d['ey_'+l]=14.; d['su_'+l]=k((0,2),(.15,9),(T,2)); d['sz_'+l]=k((0,6 if l=='r' else -6),(T,2)); d['mu_'+l]=(k((0,30),(.3,10),(T,28)),0,0); d['de_'+l]=78
        return d
    def cae(t):
        a=pi2*t/.8; d=dict(ancho=.13,abre_pie=12,rodilla=.25,x=0.,y=-.02,z=-.02,rp=14+2*np.sin(a),ry=5*np.sin(a),rr=3*np.cos(a),sp=8,sy=-4*np.sin(a),cp=6-2*np.sin(a),cy=-5*np.sin(a+.3),kp=20,ky=0.,mp=0.,mr=0.)
        for l,m in(('l',1),('r',-1)):
            w=a+(0 if m>0 else np.pi); d['pie_'+l]=(.02+.17*np.sin(w),.20+.09*np.cos(w),22+12*np.cos(w),0.); d['ax_'+l]=48+26*np.sin(w+.6); d['az_'+l]=62+18*np.cos(w+.6); d['ex_'+l]=42+14*np.cos(w); d['ey_'+l]=10.; d['su_'+l]=9.; d['sz_'+l]=0.; d['mu_'+l]=(8*np.sin(w),0,0); d['de_'+l]=60
        return d
    c.clip('jump',T,f); c.clip('leap',T,zancada); c.clip('air',.8,cae,True)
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
def apoyo(g):
    # la piel del cuerpo sin armas ni carcaj, para saber qué toca el piso en una postura cualquiera
    L=[]
    for x in g.ns:
        if 'mesh' in x and 'skin' in x:
            for p in g.j['meshes'][x['mesh']]['primitives']: L.append(np.full(g.j['accessors'][p['attributes']['POSITION']]['count'],x['name'] in ('cuerpo','cabeza')))
    k=np.where(np.concatenate(L))[0][::4]; V,J,W=g.V[k],g.J[k],g.W[k]; de=np.array([g.id[n[:-5]] if n.endswith('_half') else i for i,n in enumerate(g.nom)]); J=de[J]; piso=V[:,1].min()
    def mide(P):
        for i in g.prof:
            if P.D[i] is None and not g.nom[i].endswith('_half'): P.pon(g.nom[i])
        n=len(g.nom); D=np.array([np.eye(3) if P.D[i] is None else P.D[i] for i in range(n)]); T=np.array([np.zeros(3) if P.P[i] is None else P.P[i] for i in range(n)])
        q=(np.einsum('vkij,vkj->vki',D[J],V[:,None]-g.P0[J])+T[J])*W[...,None]; return q.sum(1)
    def mueve(P,d):
        for i in range(len(g.nom)):
            if P.P[i] is not None: P.P[i]=P.P[i]+d
    return mide,mueve,piso
def maroma(g):
    # esquivar hacia un lado: se avienta, rueda hecho bola sobre el hombro y sale agachado. El juego avanza 3.2 m en los primeros .34 s
    mide,mueve,piso=apoyo(g)
    def pose(t):
        P=Pose(g); k=lambda *q:K(t,*q); b=k((0,.25),(.10,.75),(.17,1),(.33,1),(.44,.62),(.64,.10)); A=k((0,8),(.07,38),(.15,120),(.25,225),(.35,325),(.42,360),(.64,360)); hom=np.sin(np.pi*np.clip((t-.06)/.34,0,1))
        P.pon('root',giro(0,0,14*hom)@rx(np.radians(A))); P.pon('hips',giro(k((0,4),(.17,6),(.44,12),(.64,3)))); P.pon('spine',giro(38*b,-6*hom)); P.pon('chest',giro(34*b,-8*hom)); P.pon('neck',giro(k((0,-6),(.12,30),(.33,28),(.46,-22),(.64,-4)))); P.pon('head',giro(k((0,-6),(.12,34),(.33,28),(.46,-22),(.64,-2))))
        for l,m in(('l',1),('r',-1)):
            at=l=='r'; P.pon('thigh_'+l,giro(-k((0,18 if at else 30),(.10,30 if at else 80),(.17,118),(.33,122),(.44,62 if at else 104),(.64,2 if at else 18)),0,4*m)); P.pon('shin_'+l,giro(k((0,30),(.10,30 if at else 70),(.17,122),(.33,128),(.44,108 if at else 96),(.64,14 if at else 20)))); P.pon('foot_'+l,giro(k((0,0),(.12,35),(.33,10),(.44,8 if at else -14),(.64,0)))); P.pon('toes_'+l,giro(-k((0,0),(.36,0),(.44,38 if at else 0),(.64,0))))
            P.pon('shoulder_'+l,giro(0,-10*b*m)); P.pon('arm_'+l,giro(-k((0,35),(.09,120),(.17,95),(.33,62),(.44,48),(.64,12)),-14*b*m,m*k((0,4),(.17,-4),(.64,-6)))); P.pon('forearm_'+l,giro(-k((0,40),(.09,35),(.17,92),(.33,105),(.44,70),(.64,24)),-24*b*m)); P.pon('hand_'+l,giro(0)); P.pon('fingers_'+l,giro(0,0,-m*60))
        P.pon('mochila'); q=mide(P); mueve(P,np.array([0,piso-np.percentile(q[:,1],.3),-P.donde('hips')[2]+k((0,.02),(.12,.10),(.42,-.04),(.64,.0))])); return P
    return .64,pose
def salta_atras(c):
    # esquivar parado: brinca hacia atrás sin dejar de mirar al frente y cae con las piernas abiertas
    def f(t):
        k=lambda *q:K(t,*q); d=dict(ancho=k((0,.10),(.30,.17),(.66,.11)),abre_pie=10,rodilla=.28,x=0.,y=k((0,-.08),(.05,-.17),(.16,.03),(.24,.00),(.34,-.27),(.44,-.25),(.66,-.05)),z=k((0,0),(.05,.03),(.20,-.10),(.34,-.02),(.66,0)),
            rp=k((0,4),(.05,10),(.18,20),(.34,22),(.46,18),(.66,3)),ry=k((0,0),(.34,-14),(.66,-3)),sp=k((0,2),(.18,12),(.36,14),(.66,2)),cp=k((0,0),(.18,14),(.36,12),(.66,0)),cy=k((0,0),(.34,8),(.66,2)),kp=k((0,2),(.2,6),(.66,2)),mp=0.,mr=0.)
        d['pie_l']=(k((0,.02),(.06,.02),(.20,.30),(.34,.24),(.46,.22),(.66,.05)),k((0,0),(.05,0),(.17,.17),(.31,0),(.66,0)),k((0,0),(.08,18),(.22,-12),(.33,0),(.66,0)),0.); d['pie_r']=(k((0,-.04),(.06,-.04),(.20,-.12),(.32,-.32),(.46,-.30),(.66,-.05)),k((0,0),(.06,0),(.17,.15),(.28,0),(.66,0)),k((0,0),(.08,24),(.20,20),(.33,20),(.66,0)),k((0,0),(.33,20),(.66,0)))
        for l in 'lr': d['ax_'+l]=k((0,8),(.06,-18),(.20,52),(.36,38),(.66,6)); d['az_'+l]=k((0,2),(.20,34),(.36,30),(.66,-4)); d['ex_'+l]=k((0,24),(.20,62),(.36,66),(.66,24)); d['ey_'+l]=12.; d['sz_'+l]=0.; d['su_'+l]=k((0,0),(.2,8),(.66,0)); d['mu_'+l]=(8,0,0); d['de_'+l]=60
        return d
    c.clip('dodge_b',.66,f)
def cura(c):
    # vendarse: levanta el antebrazo izquierdo, le da tres vueltas a la venda y jala para apretar. comer: del morral a la boca
    eje=np.array([-.62,.0,.55]); eje/=np.linalg.norm(eje); u=np.array([0,1.,0]); w=np.cross(eje,u)
    def base(t,T):
        r=np.sin(pi2*t/T); return dict(pie_l=(.05,0,0,0),pie_r=(-.07,0,0,0),ancho=.115,abre_pie=9,rodilla=.12,x=.01*r,y=-.035+.004*r,z=0.,rp=2.,sp=3.,cp=2.,mp=0.,mr=0.,codo_l=(.7,-1,-.35),codo_r=(-.8,-1,-.35))
    def venda(t):
        d=base(t,1.3); k=lambda *q:K(t,*q); a=pi2*2.5*np.clip((t-.30)/.58,0,1); a=a+1.2; L=np.array(k((0,(.36,.97,.06)),(.26,(.03,1.20,.37)),(.92,(.03,1.21,.37)),(1.0,(.06,1.23,.35)),(1.3,(.36,.98,.06)))); W=L-eje*k((0,.13),(.3,.15),(.88,.08),(1.3,.12))
        orb=W+(u*np.cos(a)+w*np.sin(a))*.125; en=k((0,0),(.27,1),(.90,1),(1.3,0)); jal=np.array([-.30,1.30,.36]); R=np.array(k((0,(-.36,.97,.06)),(.13,(-.24,1.00,.20)),(.26,(-.05,1.18,.36)),(1.0,(-.30,1.32,.36)),(1.3,(-.36,.98,.06)))); d['mano_l']=L; d['mano_r']=orb*en+R*(1-en) if t<.9 else np.array(k((.90,orb),(1.02,jal),(1.08,jal),(1.3,(-.36,.98,.06))))
        d.update(sp=k((0,2),(.3,9),(.95,8),(1.3,2)),cp=k((0,1),(.3,9),(1.02,3),(1.3,1)),cy=k((0,0),(.3,6),(1.02,-7),(1.3,0)),kp=k((0,3),(.28,28),(.95,26),(1.3,4)),ky=k((0,0),(.28,9),(.95,9),(1.3,0))); d['mu_l']=(k((0,5),(.26,-6),(1.3,5)),0,0); d['mu_r']=(0,k((0,0),(.27,-20),(1.3,0)),0); d['de_l']=70; d['de_r']=80; return d
    def come(t):
        d=base(t,1.05); k=lambda *q:K(t,*q); m=.012*np.sin(pi2*t/.17)*k((0,0),(.38,1),(.75,1),(.85,0)); d['mano_l']=k((0,(.36,.97,.06)),(.4,(.35,1.02,.13)),(1.05,(.36,.97,.06))); d['mano_r']=np.array(k((0,(-.36,.97,.06)),(.14,(-.26,.93,.10)),(.38,(-.085,1.545,.205)),(.76,(-.085,1.55,.205)),(1.05,(-.36,.97,.06))))+np.array([0,m,0]); d['codo_r']=k((0,(-.8,-1,-.35)),(.38,(-1,-.7,.1)),(.76,(-1,-.7,.1)),(1.05,(-.8,-1,-.35)))
        d.update(kp=k((0,2),(.36,13),(.62,4),(1.05,2))+m*200,cp=k((0,1),(.36,6),(1.05,1))); d['mu_l']=(5,0,0); d['mu_r']=(k((0,0),(.38,-25),(.76,-25),(1.05,0)),k((0,0),(.38,-50),(.76,-50),(1.05,0)),0); d['de_l']=60; d['de_r']=85; return d
    c.clip('heal',1.3,venda); c.clip('eat',1.05,come)
def espejo(d):
    # la misma postura con la otra mano
    e={}
    for k,v in d.items():
        n=k[:-1]+('r' if k[-1]=='l' else 'l') if k[-2:] in('_l','_r') else k
        if k[:4] in('mano','codo'): v=np.array(v)*np.array([-1,1,1])
        elif k[:2]=='mu': v=(v[0],-v[1],-v[2])
        elif k in('x','ry','rr','sy','sr','cy','cr','ky','kr','mr') or k[:2] in('xp','yp'): v=-v
        e[n]=v
    return e
def manos(c):
    # gestos para usar cosas: tocar lo que está al frente, empujar con las dos manos y agacharse a tomar algo. Los de una mano salen también con la izquierda (_l), para cuando la derecha lleva el machete
    lado=(-.36,.97,.06)
    def tocar(t):
        k=lambda *q:K(t,*q); g=k((0,0),(.17,1),(.32,1),(.58,0)); d=dict(pie_l=(.05,0,0,0),pie_r=(-.09,0,0,0),ancho=.11,abre_pie=9,rodilla=.14,x=.015*g,y=-.03-.02*g,z=.05*g,rp=2+4*g,ry=7*g,sp=2+4*g,sy=6*g,cp=1+3*g,cy=9*g,kp=2+5*g,ky=0.,mp=0.,mr=0.,ax_l=3-6*g,az_l=-7+4*g,ex_l=22+8*g,ey_l=12.,su_r=5*g,sz_r=12*g,de_l=50,mu_l=(5,0,0))
        d['mano_r']=np.array(k((0,lado),(.09,(-.31,1.10,.27)),(.17,(-.09,1.31,.60)),(.235,(-.08,1.31,.63)),(.32,(-.09,1.32,.59)),(.45,(-.29,1.10,.28)),(.58,lado))); d['codo_r']=k((0,(-.8,-1,-.35)),(.17,(-.9,-1,0)),(.32,(-.9,-1,0)),(.58,(-.8,-1,-.35))); d['mu_r']=(k((0,5),(.17,-52),(.32,-48),(.58,5)),0,0); d['de_r']=k((0,44),(.15,8),(.32,8),(.58,44)); return d
    def empuja(t):
        k=lambda *q:K(t,*q); g=k((0,0),(.18,1),(.62,1),(.88,0)); f=k((0,0),(.20,0),(.36,.45),(.60,1),(.88,.0)); u=np.clip(t/.18,0,1); v=np.clip((t-.64)/.2,0,1); d=dict(pie_l=(.05+.24*(u-v),.05*(np.sin(np.pi*u)+np.sin(np.pi*v)),0.,0.),pie_r=(-.09-.27*g,0.,34*g*(.6+.4*f),34*g*(.6+.4*f)),ancho=.12,abre_pie=8,rodilla=.12,x=0.,y=-.03-.13*g,z=.02*g+.17*f,rp=2+16*g,ry=0.,sp=2+8*g+4*f,sy=0.,cp=1+4*g+5*f,cy=0.,kp=2+4*g+10*f,ky=0.,mp=0.,mr=0.,su_l=-3*g,su_r=-3*g,sz_l=10*g+8*f,sz_r=10*g+8*f)
        for l,m in(('l',1),('r',-1)):
            a=np.array([-lado[0]*m,lado[1],lado[2]]); b=np.array([.17*m,1.24,.74]); d['mano_'+l]=np.array(K(t,(0,a),(.09,(a+b)/2+np.array([0,.05,.02])),(.18,b),(.36,b+np.array([0,-.01,.07])),(.60,b+np.array([0,-.02,.20])),(.72,(a+b)/2+np.array([0,.06,.1])),(.88,a))); d['codo_'+l]=np.array([.9*m,-1,-.1]); d['mu_'+l]=(k((0,5),(.16,-62),(.62,-62),(.88,5)),0,0); d['de_'+l]=k((0,50),(.15,12),(.62,12),(.88,50))
        return d
    def toma(t):
        k=lambda *q:K(t,*q); g=k((0,0),(.23,1),(.36,1),(.68,0)); d=dict(pie_l=(k((0,.05),(.16,.20),(.42,.20),(.68,.05)),k((0,0),(.08,.04),(.16,0),(.45,0),(.56,.03),(.68,0)),0.,0.),pie_r=(-.09-.13*g,0.,44*g,40*g),ancho=.12,abre_pie=9,rodilla=.22,x=.02*g,y=-.03-.47*g,z=.03*g,rp=2+24*g,ry=9*g,rr=0.,sp=2+18*g,sy=5*g,cp=1+16*g,cy=6*g,kp=2+36*g,ky=0.,mp=0.,mr=0.,ax_l=3+30*g,az_l=-7+16*g,ex_l=22+44*g,ey_l=12.,su_r=-3*g,sz_r=10*g,de_l=50,mu_l=(5,0,0))
        d['mano_r']=np.array(k((0,lado),(.12,(-.30,.66,.30)),(.24,(-.10,.17,.47)),(.33,(-.08,.18,.46)),(.48,(-.20,.72,.34)),(.68,lado))); d['codo_r']=k((0,(-.8,-1,-.35)),(.24,(-1,-.2,-.4)),(.36,(-1,-.2,-.4)),(.68,(-.8,-1,-.35))); d['mu_r']=(k((0,5),(.24,18),(.33,10),(.68,5)),0,0); d['de_r']=k((0,44),(.20,10),(.31,85),(.5,85),(.68,44)); return d
    for n,T,h in(('touch',.58,tocar),('pick',.68,toma)): c.clip(n,T,h); c.clip(n+'_l',T,lambda t,h=h: espejo(h(t)))
    c.clip('push',.88,empuja)
def lanza(c):
    # estocada a dos manos (llega a los .22 s) y plantada: rodilla doblada, el regatón en el suelo detrás y la punta a la altura del pecho
    def pica(t):
        k=lambda *q:K(t,*q); at=k((0,.2),(.11,1),(.22,0),(.55,0)); g=k((0,0),(.11,0),(.22,1),(.31,1),(.55,.0)); u=np.clip((t-.10)/.11,0,1); v=np.clip((t-.36)/.15,0,1)
        d=dict(pie_l=(.14+.24*(u-v),.05*(np.sin(np.pi*u)+np.sin(np.pi*v)),0.,0.),pie_r=(-.22-.05*g,0.,8+30*g,8+30*g),xp_r=-.03,yp_r=-24,ancho=.12,abre_pie=8,rodilla=.12,x=0.,y=-.08-.03*at-.09*g,z=-.05*at+.17*g,rp=4-3*at+10*g,ry=-14-10*at+20*g,sp=3+6*g,sy=-6-8*at+14*g,cp=3-2*at+7*g,cy=-8-8*at+16*g,kp=3+4*g,ky=0.,mp=0.,mr=0.,su_l=0.,su_r=0.,sz_l=8*g,sz_r=12*g,de_l=120,de_r=112)
        d['lanza']=(k((0,(-.21,1.0,.02)),(.11,(-.25,1.05,-.17)),(.22,(-.13,1.12,.38)),(.31,(-.13,1.11,.37)),(.55,(-.21,1.0,.04))),k((0,(.16,.10,1)),(.11,(.19,.03,1)),(.22,(.09,.03,1)),(.31,(.09,.03,1)),(.55,(.16,.10,1)))); d['codo_r']=np.array([-1,-.15,-.35]); d['codo_l']=np.array([.9,-1,-.1]); return d
    def planta(t):
        s=np.sin(pi2*t/2.4); d=dict(pie_l=(.30,0.,0.,0.),pie_r=(-.24,0.,52,48),xp_r=-.03,ancho=.13,abre_pie=9,rodilla=.20,x=0.,y=-.41+.006*s,z=.0,rp=19+.6*s,ry=-14,sp=10+.8*s,sy=-6,cp=6-1.2*s,cy=-8,kp=2+.6*s,ky=0.,mp=0.,mr=0.,su_l=0.,su_r=-8.,sz_l=6.,sz_r=0.,de_l=120,de_r=112)
        reg=np.array([-.28,.03,-.31]); u=np.array([.15,.64,.75]); u/=np.linalg.norm(u); d['lanza']=(reg+u*.60,u); d['codo_r']=np.array([-1,-.3,-.8]); d['codo_l']=np.array([.9,-1,.0]); return d
    for n,T,h,ci in(('lance',.55,pica,False),('lance_hold',2.4,planta,True)): c.dobla=c.hueco=0; c.clip(n,T,h,ci,(),30 if not ci else 10); print('           muñeca doblada hasta %.0f grados, el puño se separa del asta hasta %.3f m'%(c.dobla,c.hueco))
def vencido(c):
    # el golpe lo echa atrás, se le doblan las piernas, cae de rodillas y se va de lado hasta quedar tendido
    def f(t):
        k=lambda *q:K(t,*q); d=dict(ancho=k((0,.10),(.5,.13),(1.1,.10)),abre_pie=k((0,8),(1.1,16)),rodilla=.22,x=k((0,0),(.18,.02),(.55,-.02),(1.12,-.06)),y=k((0,-.02),(.16,-.07),(.30,-.14),(.52,-.475),(.60,-.50),(.72,-.48),(.86,-.52),(1.12,-.815),(1.19,-.80),(1.27,-.82)),z=k((0,0),(.16,-.06),(.30,.08),(.52,.33),(.72,.36),(.86,.44),(1.12,.99),(1.27,1.015)),
            rp=k((0,0),(.16,-5),(.30,4),(.52,6),(.62,14),(.78,12),(.90,30),(1.12,87),(1.19,83),(1.27,86)),ry=k((0,0),(.16,6),(.6,-6),(.9,-12),(1.12,-16)),rr=k((0,0),(.3,-3),(.7,5),(1.12,8),(1.27,9)),
            sp=k((0,0),(.16,-8),(.34,10),(.60,24),(.80,18),(1.12,6),(1.3,4)),cp=k((0,0),(.16,-14),(.34,14),(.62,26),(.82,16),(1.12,2),(1.3,2)),cy=k((0,0),(.16,10),(.6,-4),(1.12,-10)),cr=k((0,0),(.8,4),(1.12,6)),
            kp=k((0,0),(.10,-4),(.20,-26),(.40,18),(.64,48),(.84,34),(1.04,56),(1.16,88),(1.23,80),(1.31,87)),ky=k((0,0),(.18,14),(.64,-6),(1.0,-20),(1.2,-52)),kr=k((0,0),(.64,8),(1.2,4)),mp=0.,mr=0.)
        g1=k((0,0),(.18,4),(.34,38),(.52,66),(.86,72),(1.12,98),(1.27,104)); d['pie_l']=(k((0,.05),(.14,.05),(.30,.07),(.52,.02),(1.12,-.04)),0.,g1,k((0,0),(.34,36),(.60,56),(.95,40),(1.12,0))); g2=k((0,0),(.10,6),(.30,34),(.52,70),(.86,74),(1.14,96),(1.27,102)); d['pie_r']=(k((0,-.05),(.20,-.14),(.30,-.14),(.52,-.06),(1.12,-.02)),k((0,0),(.10,.04),(.20,0),(1,0)),g2,k((0,0),(.30,34),(.60,56),(.95,40),(1.12,0)))
        for l,m in(('l',1),('r',-1)):
            q=0. if l=='r' else .04
            d['ax_'+l]=K(t-q,(0,4),(.16,34),(.34,8),(.52,-8),(.66,14),(.86,2),(.98,60 if l=='r' else 12),(1.14,158 if l=='r' else 4),(1.24,152 if l=='r' else 0)); d['az_'+l]=K(t-q,(0,-6),(.18,32),(.40,14),(.56,20),(.80,2),(1.12,20 if l=='r' else 26),(1.3,24 if l=='r' else 30)); d['ex_'+l]=K(t-q,(0,18),(.18,44),(.40,26),(.56,10),(.72,26),(1.10,24 if l=='r' else 16),(1.24,30 if l=='r' else 12)); d['ey_'+l]=10.; d['sz_'+l]=0.; d['su_'+l]=k((0,0),(.18,10),(.6,-4)); d['mu_'+l]=(k((0,0),(.5,18),(.9,0),(1.16,72 if l=='r' else -62)),0,0); d['de_'+l]=k((0,60),(.6,35),(1.2,28))
        return d
    Ps=c.clip('fall',1.7,f,blandos=(('ex_l',3.2,.5),('ex_r',3.2,.5),('ax_l',4,.55),('ax_r',4,.55)))
    # tendido, descansa justo sobre el piso (sin contar el arma)
    mide,mueve,piso=apoyo(c.g); y=np.array([piso-np.percentile(mide(P)[:,1],.6) for P in Ps]); w=np.array([K(i/FPS,(0,0),(.95,0),(1.10,1)) for i in range(len(Ps))]); y=np.where(y>0,np.maximum(y,0),y*w)
    for P,d in zip(Ps,np.convolve(np.pad(y,1,mode='edge'),np.ones(3)/3,'valid')): mueve(P,np.array([0,d,0]))
    c.g.anims['fall']=(FPS,[P.fin() for P in Ps]); print('           apoyo del cuerpo: %.2f a %.2f m'%(y.min(),y.max()))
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
    quieto(c); apunta(c); salta(c)
    d,p=maroma(g); n=int(round(d*60)); g.anims['dodge']=(n/d,[p(i*d/n).fin() for i in range(n+1)]); salta_atras(c); cura(c); manos(c); lanza(c); vencido(c)
    g.guardar(sys.argv[2],quitar=("aim_walk","shoot"))
