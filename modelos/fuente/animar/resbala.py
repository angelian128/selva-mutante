# Mide cuánto resbala cada pata apoyada en las marchas de un .glb. uso: python3 resbala.py <glb> <clip:velocidad>...
# Sigue los puntos de la planta: mientras tocan el suelo deben ir hacia atrás justo a la velocidad del cuerpo.
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from huesos import *
def cuadros(g,nom,sub=1):
    idx={i:k for k,i in enumerate(g.jo)}; a=[x for x in g.j['animations'] if x['name']==nom][0]
    ch={(idx[c['target']['node']],c['target']['path']):(g.lee(a['samplers'][c['sampler']]['input']).ravel(),g.lee(a['samplers'][c['sampler']]['output'])) for c in a['channels'] if c['target']['node'] in idx}
    n=max(len(v[0]) for v in ch.values()); dt=max(v[0][-1] for v in ch.values())/(n-1); ib=np.array([np.linalg.inv(np.block([[g.R0[i],g.P0[i][:,None]],[np.zeros(3),1]])) for i in range(len(g.nom))]); r=[]
    for f in range(n):
        G=[None]*len(g.nom)
        for i in g.prof: q=ch[(i,'rotation')][1]; t=ch[(i,'translation')][1]; L=np.eye(4); L[:3,:3]=m_de(q[min(f,len(q)-1)]); L[:3,3]=t[min(f,len(t)-1)]; G[i]=L if g.pad[i]<0 else G[g.pad[i]]@L
        r.append(np.array(G)@ib)
    return dt,r
if __name__=='__main__':
    g=Glb(sys.argv[1]); piso=g.V[:,1].min(); pies=[n for n in g.nom if n in('foot_l','foot_r','hand_l','hand_r')]
    if 'head' in g.nom and 'spine' in g.nom and 'thigh_l' in g.nom and 'fingers_l' in g.nom: pies=['foot_l','foot_r']
    for q in sys.argv[2:]:
        nom,v=q.split(':'); v=float(v); dt,M=cuadros(g,nom); sal=[]
        for n in pies:
            ids=[g.id[x] for x in(n,n+'_half',n.replace('foot','toes')) if x in g.id]; w=(g.W*np.isin(g.J,ids)).sum(1); s=np.where((w>.6)&(g.V[:,1]<piso+.06))[0][::3]
            P=np.array([np.einsum('vk,vkij,vj->vi',g.W[s],m[g.J[s]],np.c_[g.V[s],np.ones(len(s))])[:,:3] for m in M]); e=[]; to=0
            for f in range(len(M)-1):
                k=int((P[f,:,1]+P[f+1,:,1]).argmin()); 
                if max(P[f,k,1],P[f+1,k,1])<piso+.02: to+=1; e.append((P[f+1,k,2]-P[f,k,2])/dt+v)
            e=np.array(e) if e else np.array([np.nan]); sal.append('%s toca %.0f%%, resbala %.2f m/s, baja a %.0f cm'%(n,100*to/(len(M)-1),np.median(np.abs(e)),100*(P[:,:,1].min()-piso)))
        print(os.path.basename(sys.argv[1]),nom,v,'|',' | '.join(sal))
