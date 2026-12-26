# Animaciones del caimán. uso: python3 caiman.py <entrada.glb> <salida.glb> [escupe]
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from huesos import *
from piel import suaviza
from cuatro import paso
FPS=30; pi2=2*np.pi; PA={'al':('arm_l','hand_l'),'ar':('arm_r','hand_r'),'tl':('leg_l','foot_l'),'tr':('leg_r','foot_r')}
class Cai:
    def __init__(s,ruta):
        s.g=g=Glb(ruta); s.H=g.P0[g.id['leg_l']][1]; s.p0={k:g.pies(v[1]) for k,v in PA.items()}; s.panza=g.V[:,1].min(); s.abre=1.; s.estira=0; s.suela={}
        for k,(_,b) in PA.items(): v=g.V[(g.W*np.isin(g.J,[g.id[b],g.id[b+'_half']])).sum(1)>.6]; v=v[v[:,1]<v[:,1].min()+.03]; s.suela[k]=(np.percentile(v[:,2],8)-s.p0[k][2],np.percentile(v[:,2],92)-s.p0[k][2])
    def pose(s,f):
        g,H=s.g,s.H; P=Pose(g); v=lambda k:f.get(k,0.)
        P.pon('hips',giro(v('rp'),v('ry'),v('rr')),(v('x')*H,v('y')*H,v('z')*H)); P.pon('chest',giro(v('cp'),v('cy'),v('cr'))); P.pon('neck',giro(v('np'),v('ny'),v('nr'))); P.pon('head',giro(v('kp')-v('boca')*.35,v('ky'),v('kr'))); P.pon('jaw',giro(v('kp')+v('boca')*.7,v('ky'),v('kr')))
        P.pon('tail',giro(v('tp'),v('ty'))); P.pon('tail2',giro(v('up'),v('uy'))); P.pon('tail3',giro(v('wp'),v('wy')))
        for k,(a,b) in PA.items():
            # la pata sale de lado: el brazo entero apunta de su raíz al apoyo, y la palma queda plana
            sg=1 if k[1]=='l' else -1; of=np.array(f.get(k,(0,0,0)),float)*H; A0,B0=g.P0[g.id[a]],g.P0[g.id[b]]; su=f.get(k+'_s',v('suelto')); base='chest' if k[0]=='a' else 'hips'; Db=P.dir(base); gi=f.get(k+'_g',0.); D=giro(gi)
            # al inclinarse, la palma gira sobre el talón o sobre los dedos, nunca se clava
            ej=np.array([0,0,s.suela[k][1 if gi>0 else 0]]); meta=s.p0[k]+of+ej+D@(B0-s.p0[k]-ej); P.pon(a); A=P.donde(a); c=np.array(f.get(k+'_c',(0,0,0)),float)*H; m2=P.donde(base)+Db@(B0+c-g.P0[g.id[base]]); meta=meta*(1-su)+m2*su
            u=(B0-A0)/np.linalg.norm(B0-A0); w=meta-A; w/=np.linalg.norm(w); x=np.cross(u,w); se=np.linalg.norm(x); co=u@w; X=np.array([[0,-x[2],x[1]],[x[2],0,-x[0]],[-x[1],x[0],0]]); R=np.eye(3)+X+X@X/(1+co) if co>-.99 else np.eye(3)
            # lo poco que no alcanza lo pone el codo: la pata se alarga o se encoge en vez de resbalar
            fa=np.clip(np.linalg.norm(meta-A)/np.linalg.norm(B0-A0),.62,1.38) if su<.01 else 1.; s.estira=max(s.estira,abs(fa-1)); mu=(B0-A0)*(fa-1)
            P.D[g.id[a]]=R; Q=m_de(slerp(q_de(D),q_de(Db@giro(gi)),su)); P.pon(b,Q,mu,abs_=True)
        return P
    def clip(s,nom,dur,fn,ciclo=False):
        n=int(round(dur*FPS)); F=[fn(0. if ciclo and i==n else i/FPS) for i in range(n+1)]
        for k,fr in (('ty',2.4),('uy',2.0),('wy',1.7),('tp',2.4),('up',2),('wp',1.7)):
            for f,x in zip(F,resorte([f.get(k,0.) for f in F],FPS,fr,.5,ciclo)): f[k]=float(x)
        if ciclo: F[-1]=dict(F[0])
        s.estira=0; s.g.anims[nom]=(FPS,[s.pose(f).fin() for f in F]); print('  ',nom,dur,'la pata se estira o encoge hasta %.0f%%'%(100*s.estira))
def inclina(s,k,r,ap,ph,g):
    # apoyada, la palma se inclina según qué tan adelante o atrás quedó: así la pata alcanza el mismo punto del suelo todo el paso
    alto=(s.g.P0[s.g.id[PA[k][1]]]-s.p0[k])[1]/s.H; f=lambda z: float(np.degrees(np.arcsin(np.clip(-z*.55/alto,-.62,.75))))
    if ph<ap: return f(r[2])
    u=(ph-ap)/(1-ap); return curva(u,(0,f(-.5*abs(s.S[k]))),(.35,g+18),(.8,-12),(1,f(.5*abs(s.S[k]))))
def hace(s):
    K=curva
    s.S={}
    def camina(dur,largo,ap,am,alto):
        def f(t):
            p=t/dur; a=pi2*p; o={}; s.S=dict.fromkeys(PA,largo*ap)
            for k,q in(('tl',0),('ar',.08),('tr',.5),('al',.58)):
                r,g=paso(p-q,largo*ap,ap,alto,28,16); m=1 if k[1]=='l' else -1; o[k]=(r[0]+m*r[1]*.5,r[1],r[2]); o[k+'_g']=inclina(s,k,r,ap,(p-q)%1,g)
            # el cuerpo serpentea: cadera y pecho giran al revés y la onda sigue por la cola
            o.update(ry=am*np.sin(a+.9),cy=-1.7*am*np.sin(a+.9),ny=.6*am*np.sin(a+.5),ky=.35*am*np.sin(a+.3),ty=-1.5*am*np.sin(a+.2),uy=-1.9*am*np.sin(a-.9),wy=-2.1*am*np.sin(a-2.0),rr=2.2*np.sin(a),cr=-2.6*np.sin(a),y=.02*np.cos(2*a),rp=-1+.8*np.cos(2*a),np=1.2*np.cos(2*a+1)); return o
        return f
    def galopa(dur,vel,ap):
        # galope de caimán: empujan juntas las de atrás, vuela estirado y recibe con las de adelante; el lomo se arquea y la cola compensa
        S=vel*dur*ap/s.H
        def f(t):
            p=t/dur; a=pi2*p; o={}; s.S=dict.fromkeys(PA,S)
            for k,q in(('tl',0),('tr',.10),('ar',.47),('al',.57)):
                r,g=paso(p-q,S,ap,.55 if k[0]=='a' else .48,60,30); m=1 if k[1]=='l' else -1; o[k]=(r[0]+m*r[1]*.35,r[1],r[2]); o[k+'_g']=inclina(s,k,r,ap,(p-q)%1,g)
            en=np.cos(a-pi2*.93) # 1 = encogido, -1 = estirado
            o.update(y=.10+.13*np.cos(2*a-pi2*.72),z=.05*np.sin(a),rp=-2+7*np.sin(a-pi2*.40)-5*en,cp=9*en,np=-5*en-5*np.sin(a-pi2*.40)+2,kp=-2*en,boca=9+4*np.sin(a),ry=4*np.sin(a+.6),cy=-6*np.sin(a+.6),ny=2.5*np.sin(a+.3),rr=2.5*np.sin(a+.5),cr=-2.5*np.sin(a),
                tp=13+7*np.sin(a-1.4),up=3+6*np.sin(a-2.4),wp=-3+7*np.sin(a-3.3),ty=-9*np.sin(a+.2),uy=-13*np.sin(a-.9),wy=-16*np.sin(a-2.)); return o
        return f
    s.clip('walk',32/30,camina(32/30,1.75,.62,6.5,.30),True); VC=3.0*s.H/.335; s.clip('run',.5,galopa(.5,VC,.30),True); print('   velocidad natural anda %.2f corre %.2f'%(1.75*s.H/(32/30),VC))
    def quieto(t):
        a=pi2*t/4; return dict(y=-.18+.02*np.sin(2*a),cp=.8*np.sin(2*a),np=1+1.2*np.sin(2*a-.6),ky=K(t,(0,0),(1,0),(1.5,9),(2.6,9),(3.1,-5),(4,0)),boca=K(t,(0,3),(1.2,3),(2,15),(3,15),(3.25,2),(4,3)),ty=5*np.sin(a),uy=8*np.sin(a-.9),wy=12*np.sin(a-1.8))
    s.clip('idle',4,quieto,True)
    def nada(t):
        # en el agua empuja con la cola y pega las patas al cuerpo
        a=pi2*t/1.2; o=dict(rp=-2,ry=3*np.sin(a+1.6),cy=-4*np.sin(a+1.6),ny=2.5*np.sin(a+1.2),ty=-15*np.sin(a+.4),uy=-24*np.sin(a-.7),wy=-30*np.sin(a-1.8),rr=2.5*np.sin(a),np=-4,kp=-1,suelto=1.)
        for k in PA: m=1 if k[1]=='l' else -1; o[k+'_c']=(-.30*m,.22+.06*np.sin(a+(k[0]=='a')*1.5),-1.0+.12*np.sin(a*1+(m>0)*np.pi)); o[k+'_g']=62
        return o
    s.clip('swim',1.2,nada,True)
    def muerde(t):
        # se encoge, abre el hocico, se avienta, cierra (.52 s) y sacude como para arrancar
        sac=np.sin((t-.56)*pi2*4)*np.exp(-((t-.76)/.17)**2)
        o=dict(y=K(t,(0,0),(.26,-.32),(.36,-.18),(.50,.16),(.64,-.12),(1.1,0)),z=K(t,(0,0),(.28,-.75),(.52,1.25),(.72,1.0),(.95,.15),(1.1,0)),rp=K(t,(0,0),(.26,4),(.44,-8),(.60,2),(1.1,0)),cp=K(t,(0,0),(.26,3),(.44,-6),(.58,7),(1.1,0)),np=K(t,(0,0),(.26,-4),(.44,-4),(.56,10),(.8,2),(1.1,0)),boca=K(t,(0,0),(.20,8),(.40,50),(.47,50),(.53,3),(.8,6),(1.1,0)),
            ry=K(t,(0,0),(.28,10),(.52,0),(1.1,0))-6*sac,cy=K(t,(0,0),(.28,-22),(.50,4),(1.1,0))+14*sac,ny=K(t,(0,0),(.28,-14),(.5,4),(1.1,0))+20*sac,ky=16*sac,kr=30*sac,cr=16*sac,ty=K(t,(0,0),(.28,34),(.54,-24),(1.1,0))-18*sac,uy=K(t,(0,0),(.28,40),(.6,-34),(1.1,0))-20*sac,wy=K(t,(0,0),(.3,40),(.66,-40),(1.1,0)))
        for k,r in(('al',0),('ar',.04)): m=1 if k[1]=='l' else -1; o[k]=K(t,(0,(0,0,0)),(.34+r,(0,0,0)),(.44+r,(.1*m,.35,.6)),(.54+r,(.1*m,0,1.0)),(.86,(.1*m,0,.9)),(.96+r,(.1*m,.25,.4)),(1.06,(0,0,0)),(1.1,(0,0,0))); o[k+'_g']=K(t,(0,0),(.44+r,40),(.54+r,0),(1.1,0))
        for k,r in(('tl',.03),('tr',0)): m=1 if k[1]=='l' else -1; o[k]=K(t,(0,(0,0,0)),(.50+r,(0,0,0)),(.60+r,(.1*m,.28,.5)),(.70+r,(0,0,.8)),(.88,(0,0,.7)),(.99+r,(.1*m,.2,.3)),(1.07,(0,0,0)),(1.1,(0,0,0))); o[k+'_g']=K(t,(0,0),(.50+r,30),(.70+r,0),(1.1,0))
        return o
    s.clip('attack',1.1,muerde)
    def lado(t):
        # tarascada de lado: se tuerce en arco y barre con el hocico abierto, la cola hace contrapeso
        o=dict(y=K(t,(0,0),(.28,-.12),(.52,.08),(.7,-.10),(1.1,0)),z=K(t,(0,0),(.3,-.2),(.54,.75),(.8,.5),(1.1,0)),ry=K(t,(0,0),(.32,16),(.56,-14),(.8,-6),(1.1,0)),cy=K(t,(0,0),(.32,32),(.56,-28),(.8,-10),(1.1,0)),ny=K(t,(0,0),(.32,24),(.56,-22),(.8,-8),(1.1,0)),ky=K(t,(0,0),(.32,14),(.56,-16),(1.1,0)),kr=K(t,(0,0),(.34,-24),(.56,20),(1.1,0)),cr=K(t,(0,0),(.34,-10),(.56,10),(1.1,0)),np=K(t,(0,0),(.32,-10),(.56,3),(1.1,0)),boca=K(t,(0,0),(.36,50),(.47,54),(.54,3),(1.1,0)),
            ty=K(t,(0,0),(.32,-30),(.58,38),(1.1,0)),uy=K(t,(0,0),(.32,-36),(.62,46),(1.1,0)),wy=K(t,(0,0),(.36,-40),(.68,50),(1.1,0)))
        for k,q in(('al',.30),('ar',.40)): m=1 if k[1]=='l' else -1; o[k]=K(t,(0,(0,0,0)),(q,(0,0,0)),(q+.09,(0,.3,.3)),(q+.18,(.1*m,0,.5)),(.86,(.1*m,0,.45)),(.96,(0,.22,.2)),(1.06,(0,0,0)),(1.1,(0,0,0)))
        return o
    s.clip('attack2',1.1,lado)
    def ruge(t):
        e=K(t,(0,0),(.5,1),(1.2,1),(1.6,0)); v=np.sin(t*70)*np.exp(-((t-.85)/.4)**4); return dict(y=-.12*e,cp=-10*e,np=-14*e+v,boca=42*e+2*v,ty=16*np.sin(t*6),uy=22*np.sin(t*6-1),wy=26*np.sin(t*6-2),tp=8*e)
    s.clip('roar',1.6,ruge)
    def cae(t):
        w=K(t,(0,0),(.4,0),(1.0,1),(1.6,1)); r=K(t,(0,0),(.35,-14),(1.0,172),(1.2,163),(1.6,166)); H=s.H; o=dict(rr=r,y=K(t,(0,0),(.35,.08),(.65,.10),(1.0,-.80),(1.1,-.72),(1.6,-.80)),cp=K(t,(0,0),(.3,-12),(.7,4),(1.6,1)),np=K(t,(0,0),(.3,-16),(.8,6),(1.6,4)),boca=K(t,(0,0),(.3,44),(.6,20),(1.2,26),(1.6,22)),cy=K(t,(0,0),(.3,16),(.7,-14),(1.6,7)),ny=K(t,(0,0),(.7,14),(1.6,10)),ty=K(t,(0,0),(.35,-34),(.8,30),(1.6,-10)),uy=K(t,(0,0),(.4,-40),(.9,36),(1.6,-16)),wy=K(t,(0,0),(.45,-44),(1.0,40),(1.6,-22)),tp=15*w,up=10*w,wp=6*w,suelto=w)
        for k in PA: m=1 if k[1]=='l' else -1; o[k+'_c']=(.10*m,(.10+(.05 if k in('al','tr') else -.05)+.05*np.sin(t*9)*np.exp(-t))*w,-.12*w); o[k+'_g']=30*w
        return o
    s.clip('die',1.6,cae)
    def otro(t):
        # la misma vuelta, hacia el otro lado
        n={}
        for k,v in cae(t).items():
            pata=k[:2] in PA; k2=k[0]+{'l':'r','r':'l'}[k[1]]+k[2:] if pata else k
            n[k2]=tuple(np.array(v,float)*(-1,1,1)) if pata and not k.endswith('_g') else (-v if k in('x','rr','ry','cy','cr','ny','ky','kr','ty','uy','wy') else v)
        return n
    s.clip('die_l',1.6,otro)
def escupe(s):
    # .6 s de aviso (lo mismo que en animal.gd): alza el cuello y lo infla como globo; luego avienta la cabeza y se desinfla
    K=curva
    def f(t):
        b=K(t,(0,0),(.32,1),(.56,1),(.66,0),(1.5,0)); v=np.sin(t*75)*b*.8
        o=dict(y=K(t,(0,0),(.4,.16),(.56,.16),(.68,-.10),(1.0,-.08),(1.5,-.1)),z=K(t,(0,0),(.45,-.35),(.56,-.38),(.68,.40),(1.0,.2),(1.5,0)),rp=-11*b,cp=K(t,(0,0),(.4,-17),(.56,-19),(.68,5),(1.0,2),(1.5,0)),np=K(t,(0,0),(.4,-24),(.56,-28),(.67,4),(.85,-3),(1.5,0))+v,kp=K(t,(0,0),(.4,42),(.56,48),(.66,-14),(.85,-4),(1.5,0)),kr=2*v,boca=K(t,(0,0),(.1,10),(.3,0),(.54,2),(.62,46),(.80,40),(1.05,8),(1.5,0)),ty=14*np.sin(t*8),uy=20*np.sin(t*8-1),wy=26*np.sin(t*8-2),tp=10*b)
        for k in('al','ar'): m=1 if k[1]=='l' else -1; o[k]=(.12*m*b,0,.1*b)
        return o
    # la piel del cuello la reparten tres huesos: por eso el suyo crece casi al triple para que se vea hinchado
    n=46; s.g.infla={'spit':('neck',[1+1.9*K(i/FPS,(0,0),(.12,.05),(.30,.55),(.50,1),(.57,1.05),(.68,.05),(.85,0),(1.5,0))+.03*np.sin(i*2.2)*(.25<i/FPS<.58) for i in range(n)])}; s.clip('spit',1.5,f)
if __name__=='__main__':
    s=Cai(sys.argv[1]); print(sys.argv[1],'%.2f'%s.H); hace(s); escupe(s) if 'escupe' in sys.argv[3:] else None; suaviza(s.g,None)
    # panza arriba, los cristales del mutante se entierran con su peso: solo cuenta la carne
    apoya(s.g,['die','die_l'],10. if 'escupe' in sys.argv[3:] else 1.); apoya(s.g,['attack','attack2','idle'],1.); s.g.guardar(sys.argv[2])
