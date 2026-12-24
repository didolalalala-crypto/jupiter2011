# people from MakeHuman's free (CC0) base mesh: shape, hair, clothes, eyes. Only the data is theirs.
import gzip, json, os, struct
import numpy as np
A = os.environ.get('DATA', 'ara3d-data/package/assets').rstrip('/') + '/'      # the unpacked npm package ara3d-data (MakeHuman's data, CC0)
T={'Float32Array':np.float32,'Uint32Array':np.uint32,'Uint16Array':np.uint16,'Int16Array':np.int16,'Uint8Array':np.uint8,'f32':np.float32,'u32':np.uint32,'u16':np.uint16,'i16':np.int16,'u8':np.uint8}
def head(f):
    b=open(A+f,'rb').read();d=gzip.decompress(b) if b[:2]==b'\x1f\x8b' else b;n=struct.unpack('<I',d[4:8])[0];return json.loads(d[8:8+n]),d,8+n
def pack(f):
    h,d,o=head(f);r={}
    for a in h['arrays']:
        t=T[a['type']];s=o+a['offset'];r[a['name']]=np.frombuffer(d[s:s+a['length']*t().itemsize],dtype=t).copy()
    return h['meta'],r
BM,B=pack('base.pack');P0=B['positions'].reshape(-1,3).astype(np.float64);F0=B['faceVerts'].reshape(-1,4);U0=B['faceUVs'].reshape(-1,4);UV0=B['uvs'].reshape(-1,2)
TM,TA=pack('targets.pack');TN=TM['targets'];_c={}
def tgt(n):
    if n not in _c:
        o,c,s=TN[n];i=np.cumsum(TA['idx'][o:o+c].astype(np.uint32)).astype(np.uint16).astype(int);d=np.stack([np.cumsum((TA[a+'lo'][o:o+c].astype(np.uint16)|(TA[a+'hi'][o:o+c].astype(np.uint16)<<8)).astype(np.uint64)).astype(np.uint16).astype(np.int16) for a in 'xyz'],1)*s;_c[n]=(i,d)
    return _c[n]
def add(P,n,w):
    if abs(w)>1e-4 and n in TN:i,d=tgt(n);np.add.at(P,i,d*w)
    elif n not in TN:print('no target',n)
def shape(g=0,age=.5,m=.5,w=.5,h=.5,prop=.5,race=(0,0,1),breast=.5,firm=.5,mod={}):
    P=P0.copy();G={'female':1-g,'male':g};old=max(0,(age-.5)*2);A={'young':1-old,'old':old};tri=lambda v:{'min':max(0,1-2*v),'average':1-abs(2*v-1),'max':max(0,2*v-1)};M,W,H=tri(m),tri(w),tri(h);R=dict(zip(('african','asian','caucasian'),race))
    for gk,gv in G.items():
        for ak,av in A.items():
            for rk,rv in R.items():add(P,f'macrodetails/{rk}-{gk}-{ak}',gv*av*rv)
            for mk,mv in M.items():
                for wk,wv in W.items():
                    k=gv*av*mv*wv
                    if k<=0:continue
                    base=f'{gk}-{ak}-{mk}muscle-{wk}weight';add(P,'macrodetails/universal-'+base,k)
                    for hk in('min','max'):
                        if H[hk]>0:add(P,f'macrodetails/height/{base}-{hk}height',k*H[hk])
                    pr={'ideal':max(0,2*prop-1),'uncommon':max(0,1-2*prop)}
                    for pk,pv in pr.items():
                        if pv>0:add(P,f'macrodetails/proportions/{base}-{pk}proportions',k*pv)
                    if gk=='female':
                        C=tri(breast);Q=tri(firm)
                        for ck,cv in C.items():
                            for qk,qv in Q.items():
                                n=f'breast/{base}-{ck}cup-{qk}firmness'
                                if cv*qv>0 and n in TN:add(P,n,k*cv*qv)
    for n,v in mod.items():
        if n in TN:add(P,n,v)
        else:
            for s in('l','r'):add(P,n.replace('*',s),v)
    return P
def proxy(f,P):
    m,a=pack('proxies/'+f+'.pack');r=a['refs'].reshape(-1,3);w=a['weights'].reshape(-1,3);o=a['offsets'].reshape(-1,3).astype(float);s=np.ones(3)
    for ax,q in enumerate(m['scale']):
        if q:s[ax]=abs(P[q[0],ax]-P[q[1],ax])/q[2]
    V=(P[r]*w[:,:,None]).sum(1)+o*s;return m,a,V
def faces(a):                      # faces of three or four corners, packed one after another
    n=a['faceSizes'].astype(int) if 'faceSizes' in a else np.full(len(a['faceVerts'])//4,4);return a['faceVerts'],a['faceUVs'],n
def tris(Fv,Fu,sizes=None):
    Fv=np.asarray(Fv);Fu=np.asarray(Fu)
    if Fv.ndim==2:sizes=np.full(len(Fv),4);Fv=Fv.reshape(-1);Fu=Fu.reshape(-1)
    o=np.concatenate([[0],np.cumsum(sizes)[:-1]]);q=np.stack([Fv,Fu],1);a=np.stack([q[o],q[o+1],q[o+2]],1);k=o[np.asarray(sizes)==4];b=np.stack([q[k],q[k+2],q[k+3]],1);return np.concatenate([a,b])
def split(V,UV,T):
    k=T.reshape(-1,2);u,inv=np.unique(k,axis=0,return_inverse=True);return V[u[:,0]],UV[u[:,1]],inv.reshape(-1,3).astype(np.uint32),u[:,0]
def normals(V,T,n=None):
    f=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]);N=np.zeros_like(V)
    for i in range(3):np.add.at(N,T[:,i],f)
    return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
def nsplit(V0,Tv,src):return normals(V0,Tv)[src]
