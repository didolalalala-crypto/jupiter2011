# clothes cut from the wearer's own body, so they fit and move with it; glasses, cap, rollers and the rest
from coach import *
NB=13380
def nrm(v):return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
class Fit:
    def __init__(f,P):
        f.P=P[:NB];f.full=P;f.T=tris(F0,U0)[:,:,0];f.N=normals(f.P,f.T);e=np.concatenate([F0[:,[0,1]],F0[:,[1,2]],F0[:,[2,3]],F0[:,[3,0]]]);e=np.unique(np.sort(e,1),axis=0);e=e[e[:,0]!=e[:,1]];f.E=e;f.deg=np.bincount(e.reshape(-1),minlength=NB)
        for _ in range(3):f.N=nrm(f.N+f.avg(f.N))
        names=[b['name'] for b in BM['bones']];W=np.zeros((NB,len(names)));o=B['wOff']
        for v in range(NB):W[v,B['wBone'][o[v]:o[v+1]]]=B['wVal'][o[v]:o[v+1]]
        f.W=W;f.names=names;g=lambda *p:W[:,[i for i,n in enumerate(names) if n.startswith(p)]].sum(1);f.arm=g('upperarm','lowerarm','wrist','finger','metacarpal');f.leg=g('upperleg','lowerleg','foot','toe');f.hand=g('wrist','finger','metacarpal');f.foot=g('foot','toe')
        j=lambda n:joint(P,n+'____head');f.j=j;x,y,z=f.P.T;f.x,f.y,f.z=x,y,z;f.ax=np.abs(x)
        f.neck=j('neck01');f.sh=j('upperarm01.L');f.el=j('lowerarm01.L');f.wr=j('wrist.L');f.hip=j('upperleg01.L');f.kn=j('lowerleg01.L');f.an=j('foot.L');f.waist=j('spine04')[1];f.pit=f.sh[1]-.95
        Q=np.stack([f.ax,y,z],1)
        def along(a,b,c):
            u=(Q-a)@(b-a)/((b-a)@(b-a));w=(Q-b)@(c-b)/((c-b)@(c-b));return np.where(w>0,1+np.maximum(w,0),np.minimum(u,1))
        f.ta=np.where(f.arm>.12,along(f.sh,f.el,f.wr),-.5);f.tl=along(f.hip,f.kn,f.an)
        f.la=np.linalg.norm(f.el-f.sh);f.ll=np.linalg.norm(f.kn-f.hip)
    def avg(f,V):
        s=np.zeros_like(V);np.add.at(s,f.E[:,0],V[f.E[:,1]]);np.add.at(s,f.E[:,1],V[f.E[:,0]]);return s/np.maximum(f.deg,1).reshape(-1,*[1]*(V.ndim-1))
    def oval(f,ax,front,back,up=0):       # the neckline: an oval seen from the front, deeper in front than behind
        ny=f.neck[1]+.28+up;w=ss(f.neck[2]-.45,f.neck[2]+.35,f.z);ay=back+(front-back)*w;return (np.sqrt((f.ax/ax)**2+((f.y-ny)/ay)**2)-1)*np.minimum(ax,ay)
    def shell(f,off,loose=0,least=.05,hang=None):
        off=np.broadcast_to(off,NB)[:,None];V=f.P+f.N*off
        for i in range(loose):
            V=V*.45+f.avg(V)*.55;d=((V-f.P)*f.N).sum(1,keepdims=True);V=V+f.N*np.maximum(np.minimum(least,off)-d,0)
        return V
def clip(T,f,A_):
    # keep the part of every triangle where the field is above zero; new corners sit exactly on the line, so the edges are smooth
    out=[];new={};A_=[list(a) for a in A_];n0=len(f)
    def mid(i,j):
        k=(min(i,j),max(i,j))
        if k not in new:
            t=f[i]/(f[i]-f[j]);new[k]=n0+len(new);[a.append(a[i]*(1-t)+a[j]*t) for a in A_]
        return new[k]
    pos=f>0
    for t in T:
        p=pos[t]
        if p.all():out.append(t)
        elif p.any():
            i=int(np.argmax(p)) if p.sum()==1 else int(np.argmin(p));a,b,c=t[i],t[(i+1)%3],t[(i+2)%3]
            if p.sum()==1:out.append([a,mid(a,b),mid(a,c)])
            else:ab,ac=mid(a,b),mid(a,c);out+=[[ab,b,c],[ab,c,ac]]
    T=np.array(out);u,inv=np.unique(T,return_inverse=True);edge=u>=n0;return inv.reshape(-1,3),[np.array(a)[u] for a in A_],edge
def rim(T,V,N,W,depth):
    # a folded edge, so cloth looks like cloth and not like paint
    e=np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]);k=np.sort(e,1);_,i,c=np.unique(k,axis=0,return_index=True,return_counts=True);b=e[i[c==1]];u,inv=np.unique(b,return_inverse=True);inv=inv.reshape(-1,2);n=len(V);V2=np.concatenate([V,V[u]-N[u]*depth]);N2=np.concatenate([N,-N[u]*.3+0]);W2=np.concatenate([W,W[u]]);a,d=b[:,0],b[:,1];x,y=n+inv[:,0],n+inv[:,1]
    return np.concatenate([T,np.stack([d,a,x],1),np.stack([d,x,y],1)]),V2,N2,W2,u
def cloth(f,field,V,mat,col,depth=.07,stripe=None):
    T=f.T[(field[f.T]>0).any(1)];Nn=normals(V,f.T);t,(v,n,w,b,fi,xt),edge=clip(T,field,[V,Nn,f.W,f.P,field[:,None],np.stack([f.ta,f.tl,f.arm,f.leg],1)]);n0=len(v);t,v,n,w,u=rim(t,v,nrm(n),w,depth);b=np.concatenate([b,b[u]]);fi=np.concatenate([fi[:,0],fi[u,0]*0]);xt=np.concatenate([xt,xt[u]]);c=np.ones((len(v),3))*col;hem=ss(.16,.13,fi);c=c*(1-.13*hem[:,None]);c[n0:]*=.6
    if stripe is not None:c=stripe(c,b,xt)
    return dict(v=v,n=nrm(n),t=t,w=w,c=c,b=b,mat=mat)
# ---- things made from scratch: tubes, rings, plates, all tied to one bone
def tube(path,r,closed=True,m=10,sq=1):
    path=np.asarray(path,float);n=len(path);d=nrm(np.roll(path,-1,0)-np.roll(path,1,0)) if closed else nrm(np.gradient(path,axis=0));up=np.array([0,1.,0]) if abs(d[0,1])<.9 else np.array([0,0,1.]);V=[];N=[]
    for i in range(n):
        s=nrm(np.cross(d[i],up));q=np.cross(s,d[i]);up=q
        for k in range(m):a=2*np.pi*k/m;o=s*np.cos(a)+q*np.sin(a)*sq;V.append(path[i]+o*r);N.append(o)
    T=[];L=n if closed else n-1
    for i in range(L):
        for k in range(m):a,b,c,e=i*m+k,i*m+(k+1)%m,((i+1)%n)*m+k,((i+1)%n)*m+(k+1)%m;T+=[[a,b,c],[b,e,c]]
    V,N=np.array(V),nrm(np.array(N))
    if not closed:
        for i,g in((0,-1),(n-1,1)):c=len(V);V=np.vstack([V,path[i]]);N=np.vstack([N,d[i]*g]);T+=[[c,i*m+(k+1)%m,i*m+k][::1 if g<0 else -1] for k in range(m)]
    T=np.array(T);fl=(np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]])*(N[T].mean(1))).sum(1)<0;T[fl]=T[fl][:,::-1];return V,N,T
def solid(parts,mat,col,bone):
    V=[];N=[];T=[];n=0
    for v,m,t in parts:V.append(v);N.append(m);T.append(t+n);n+=len(v)
    V=np.concatenate(V);return dict(v=V,n=np.concatenate(N),t=np.concatenate(T),bone=bone,c=np.ones((len(V),3))*col,b=V,mat=mat)
def ringpath(pts,c,nrmv,band,n=72,grow=.05):
    # the outline of whatever is there at a tilted plane: hair and head together
    q=pts-c;h=q@nrmv;a=nrm(np.cross([1.,0,0],nrmv));bx=np.array([1.,0,0]);m=np.abs(h)<band;th=np.arctan2(q[m]@bx,q[m]@-a if a[2]<0 else q[m]@a);r=np.hypot(q[m]@bx,q[m]@a);A2=np.linspace(-np.pi,np.pi,n,False);R=np.zeros(n)
    for i,t in enumerate(A2):
        d=np.abs((th-t+np.pi)%(2*np.pi)-np.pi);k=d<.16;R[i]=np.quantile(r[k],.9) if k.any() else np.nan
    ok=~np.isnan(R);R=np.interp(np.arange(n),np.arange(n)[ok],R[ok],period=n)
    for _ in range(6):R=(np.roll(R,1)+2*R+np.roll(R,-1))/4
    f=a if a[2]>0 else -a;return np.array([c+bx*np.sin(t)*(k+grow)+f*np.cos(t)*(k+grow) for t,k in zip(A2,R)])
def band(path,axis,h,grow=.03):
    n=len(path);o=nrm(path-path.mean(0)-((path-path.mean(0))@axis)[:,None]*axis);prof=[(-h,-.03),(-h*.9,.05),(-h*.5,.085),(0,.095),(h*.5,.085),(h*.9,.05),(h,-.03)];V=np.concatenate([path+axis*a+o*(b+grow) for a,b in prof]);N=np.concatenate([nrm(o+axis*(a/h)*.7*abs(a/h)**2) for a,b in prof]);T=[]
    for j in range(len(prof)-1):
        for i in range(n):a,b,c,d=j*n+i,j*n+(i+1)%n,(j+1)*n+i,(j+1)*n+(i+1)%n;T+=[[a,b,c],[b,d,c]]
    T=np.array(T);fl=(np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]])*N[T].mean(1)).sum(1)<0;T[fl]=T[fl][:,::-1];return V,N,T,np.repeat([p[0]/h for p in prof],n)
