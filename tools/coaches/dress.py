from wear import *
sr=lambda h:np.array([int(h[i:i+2],16)/255 for i in(1,3,5)])
def outfit(c,f):
    hy=f.hip[1];top=lambda hem:f.y-(hy+hem);noarm=lambda out,low=1.25:np.minimum(out*f.sh[0]+(low-out)*f.sh[0]*ss(f.sh[1]+.15,f.pit-.05,f.y)-f.ax,(.42-f.arm)*2)
    lay=lambda low,up:(low+(up-low)*ss(hy+1.0,hy+1.9,f.y))[:,None]
    legs=lambda t:(t-f.tl)*f.ll;waist=lambda y:(hy+y)-f.y;sleeve=lambda t:np.where(f.arm>.12,(t-f.ta)*f.la,1.5);L=[];bust=f.j('breast.L');bt=joint(f.full,'breast.L____tail')
    m=lambda *a:np.minimum.reduce(a);head=f.neck[1]+.55-f.y;body_=(.3-f.arm)*2
    if c=='nil':
        a=m(head,top(.55),f.oval(.88,1.35,.75),noarm(.80));b=m(body_,waist(1.18),legs(1.86));L=[(b,f.shell(.045,1,.03),'lycra',sr('#1b5a63')),(a,f.shell(.09,9,lay(.085,.05)),'rib',sr('#2fa39a'))]
    if c=='ates':
        a=m(head,top(-.05),f.oval(.78,.62,.42),sleeve(.62));b=m(body_,waist(.95),legs(.86));L=[(b,f.shell(.17+.06*np.clip(f.tl,0,1),7,.1),'nylon',sr('#1f3550')),(a,f.shell(.22,26,lay(.24,.09)),'jersey',sr('#ff6a3d'))]
    if c=='defne':
        a=m(head,top(.12),f.oval(.80,.72,.45),sleeve(.5));b=m(body_,waist(1.0),legs(1.93));L=[(b,f.shell(.09+.05*ss(.8,1.8,f.tl),4,.06),'denim',sr('#3f6fb0')),(a,f.shell(.17,26,lay(.17,.07)),'jersey',sr('#f7f6f1'))]
    if c=='mujgan':
        a=m(head,top(.25),f.oval(.70,.95,.30,.12),sleeve(1.93));b=m(body_,waist(1.0),legs(1.95));white=sr('#fff4f6');pk=sr('#e5447f')
        def st1(col,bp,xt):s=((xt[:,2]>.4)&(np.abs(bp[:,2]-f.sh[2]-(bp[:,1]-f.sh[1])*(f.wr-f.sh)[2]/(f.wr-f.sh)[1])<.0));return col
        L=[(b,f.shell(.16+.08*ss(.9,1.8,f.tl),8,.09),'velour',pk),(a,f.shell(.22,22,lay(.24,.09)),'velour',pk)]
    if c=='chad':
        a=m(head,top(.0),f.oval(1.02,1.45,.7),noarm(.78,1.32));b=m(body_,waist(.95),legs(.80));L=[(b,f.shell(.17+.07*np.clip(f.tl,0,1),7,.1),'nylon',sr('#23272e')),(a,f.shell(.22,12,lay(.24,.07)),'jersey',sr('#3f9e55'))]
    if c=='bestie':
        a=m(head,f.y-(bt[1]-.62),f.oval(.80,1.45,.95),noarm(.74,1.25));b=m(body_,waist(1.62),legs(1.88));L=[(b,f.shell(.045,1,.03),'lycra',sr('#a37ae6')),(a,f.shell(.08,9,.05),'lycra',sr('#8f63dc'))]
    return L
def hood(c,f,hairV):                      # everything on the head and around the neck
    R=[];hd=f.j('head');eL=eyeball(f.full,'L');eR=eyeball(f.full,'R');e=(eL[0]+eR[0])/2;d=eL[0][0];H=np.concatenate([f.P[(f.P[:,1]>hd[1]+.3)],hairV]);ear=f.P[(f.y>e[1]-1.2)&(f.y<e[1]+.4)];lobe=np.array([np.abs(ear[:,0]).max()-.06,e[1]-1.0*d*1.45,ear[np.abs(ear[:,0]).argmax(),2]])
    lb=f.P[(f.ax>np.abs(ear[:,0]).max()*.86)&(f.y>e[1]-1.6)&(f.y<e[1]-.35)];lo=lb[lb[:,1].argmin()];lobe=np.array([abs(lo[0])+.02,lo[1]+.04,lo[2]])
    if c=='defne':
        P=[]
        for q,_ in(eL,eR):
            a=np.linspace(0,2*np.pi,40,False);P.append(tube(np.stack([q[0]*1.02+.325*np.cos(a),q[1]-.05+.30*np.sin(a),q[2]+.40-.12*np.maximum(0,np.cos(a)*np.sign(q[0]))],1),.030))
        z=eL[0][2]+.40;x=eL[0][0]*1.02;w_=x-.32;a=np.linspace(-1,1,13);P.append(tube(np.stack([a*w_,e[1]+.02+.06*(1-a*a),z+.05*(1-a*a)],1),.027,False));ex=np.abs(ear[:,0]).max()
        for s in(1,-1):P.append(tube([[s*(x+.315),e[1]+.02,z-.12],[s*(ex-.10),e[1]+.05,z-.55],[s*(ex-.06),e[1]+.02,lobe[2]-.05]],.027,False))
        R.append(solid(P,'gold',sr('#f2b51d'),'head'))
    if c=='ates':
        ax=nrm(np.array([0,1,-.03]));ctr=np.array([0,e[1]+.60,hd[2]+.35]);p=ringpath(H,ctr,ax,.13,grow=-.02);v,n,t,h=band(p,ax,.19,.015);q=solid([(v,n,t)],'rib',sr('#fffdf6'),'head');q['c']=np.where((np.abs(h)<.35)[:,None],sr('#ffc21a'),q['c']);R.append(q)
    if c in('mujgan','bestie'):
        P=[];r=.24 if c=='mujgan' else .27
        for s in(1,-1):a=np.linspace(0,2*np.pi,36,False);P.append(tube(np.stack([s*(lobe[0]+.02+.03*np.sin(a)),lobe[1]-r+r*np.cos(a),lobe[2]+r*np.sin(a)],1),.032))
        R.append(solid(P,'gold',sr('#f5bd3a'),'head'))
    if c=='chad':
        # a cap worn backwards: a dome over head and hair, a hole over the forehead, the peak behind
        ax=nrm(np.array([0,1,-.02]));ctr=np.array([0,e[1]+.50,hd[2]+.30]);p=ringpath(H,ctr,ax,.16,112,.0);n=len(p);top=H[:,1].max()+.16;V=[];N=[];T=[];K=22
        for j in range(K+1):
            t=j/K;s_=np.cos(t*np.pi/2)**.62;yy=(top-ctr[1])*np.sin(t*np.pi/2)
            for i in range(n):V.append(ctr+(p[i]-ctr)*s_*(1+.03*np.sin(np.pi*min(1,t*1.4)))+np.array([0,1,0])*yy*(1 if t else 0)+np.array([0,0,-.10*np.sin(t*1.5)]))
        V=np.array(V);A2=np.linspace(-np.pi,np.pi,n,False)
        for j in range(K):
            for i in range(n):
                a,b,cc,d_=j*n+i,j*n+(i+1)%n,(j+1)*n+i,(j+1)*n+(i+1)%n;am=A2[i]+np.pi/n;hole=(np.abs((am/.62))**2+(((j+.5)/K)/.36)**2)<1
                T+=[[a,b,cc],[b,d_,cc]]
        T=np.array(T);T=T[:,::-1] if (np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]])*(V[T].mean(1)-ctr)).sum()<0 else T;Nn=normals(V,T);g=sr('#3d9b52');q=solid([(V,Nn,T)],'twill',g,'head');seam=np.abs(((np.arange(len(V))%n)/n*6+.5)%1-.5)<.035;am=A2[np.arange(len(V))%n];jj=(np.arange(len(V))//n)/K;q['c']=np.where(seam[:,None],g*.72,g);hw_=ss(1.06,.90,(am/.60)**2+(jj/.34)**2)[:,None];q['c']=np.array(C[c]['hairc'])*.85*hw_+q['c']*(1-hw_);R.append(q)
        R.append(solid([tube(np.array([p[i] for i in range(n) if abs(A2[i])<.70])+[0,.05,.02],.055,False,8)],'twill',sr('#f4f6f4'),'head'))
        V=[];T=[];M=26;Q=7
        for j in range(Q+1):
            for i in range(M+1):
                am=np.pi+(i/M-.5)*1.75;ii=(am+np.pi)/(2*np.pi)*n;i0=int(ii)%n;w=ii-int(ii);b_=p[i0]*(1-w)+p[(i0+1)%n]*w;out=nrm(b_-ctr);u=j/Q;l=1.05*np.sqrt(max(0,1-((i/M-.5)*2)**2*.92));V.append(b_+out*l*u+np.array([0,-.10*u-.20*u*u-.22*abs((i/M-.5)*2)**2*u,0]))
        V=np.array(V)
        for j in range(Q):
            for i in range(M):a,b,cc,d_=j*(M+1)+i,j*(M+1)+i+1,(j+1)*(M+1)+i,(j+1)*(M+1)+i+1;T+=[[a,b,cc],[b,d_,cc]]
        T=np.array(T);Nn=normals(V,T);Nn=-Nn if Nn[:,1].mean()<0 else Nn;T=T if (np.cross(V[T[0,1]]-V[T[0,0]],V[T[0,2]]-V[T[0,0]])@Nn[T[0,0]])>0 else T[:,::-1];R.append(solid([(V+Nn*.03,Nn,T),(V-Nn*.03,-Nn,T[:,::-1])],'twill',g*.86,'head'));f.capline=(ctr,ax)
    if c=='mujgan':
        # rollers: pink foam with hair wound round them, in rows over the head
        cx=np.array([0,e[1]+.22,hd[2]+.30]);dirs=[(0,.98,1.1),(0,1.42,1.1),(0,1.86,1.1),(0,2.30,1.1),(0,2.72,1.),(.80,.86,.95),(-.80,.86,.95),(1.15,1.12,.95),(-1.15,1.12,.95),(2.0,1.08,.95),(-2.0,1.08,.95),(2.6,.62,.9),(-2.6,.62,.9)];P1=[];P2=[]
        for az,el,sz in dirs:
            u=np.array([np.sin(az)*np.cos(el),np.sin(el),np.cos(az)*np.cos(el)]);u=nrm(u);q=H-cx;h=(q@u);pr=h[(np.linalg.norm(q-h[:,None]*u,axis=1)<.3)&(h>0)];rad=pr.max() if len(pr) else 1.;o=cx+u*(rad+.10);ax=nrm(np.cross(u,np.cross([1.,0,0],u)));ax=nrm(np.array([1.,0,0])-u*u[0]);hw=.40*sz;r_=.235*sz
            prof=[(-hw,r_*.55),(-hw,r_*.98),(-hw*.72,r_*1.02),(-hw*.66,r_*1.22),(-hw*.2,r_*1.28),(hw*.2,r_*1.28),(hw*.66,r_*1.22),(hw*.72,r_*1.02),(hw,r_*.98),(hw,r_*.55)];b1=u;b2=np.cross(ax,u)
            for lst,sel in((P1,[(0,3),(6,9)]),(P2,[(2,7)])):
                for lo_,hi_ in sel:
                    V=[];T=[];m_=18;pp=prof[lo_:hi_+1]
                    for a,rr in pp:V+=[o+ax*a+(b1*np.cos(t)+b2*np.sin(t))*rr for t in np.linspace(0,2*np.pi,m_,False)]
                    for j in range(len(pp)-1):
                        for i in range(m_):a,b,cc,d_=j*m_+i,j*m_+(i+1)%m_,(j+1)*m_+i,(j+1)*m_+(i+1)%m_;T+=[[a,b,cc],[b,d_,cc]]
                    V=np.array(V);T=np.array(T);fl=((np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]])*(V[T].mean(1)-o)).sum(1)<0);T[fl]=T[fl][:,::-1];lst.append((V,normals(V,T),T))
        R+=[solid(P1,'foam',sr('#ff9cc6'),'head'),solid(P2,'hairroll',np.array(C[c]['hairc'])*1.02,'head')]
    return R
def build(c):
    k=C[c];P=rest(body(c),c);f=Fit(P);L=outfit(c,f);parts=[];cover=np.maximum.reduce([a for a,*_ in L]);n=0
    for fd,V,mat,col in L:parts.append(cloth(f,fd,V,mat,col))
    return P,f,parts,cover
