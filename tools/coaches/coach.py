# the six coaches: shape, face, clothes cut from their own body, hair, bones, expressions
from human import *
TMP = os.environ.get('TMPDIR', '/tmp') + '/'
from PIL import Image,ImageFilter
J=BM['joints'];TEX=A+'textures/'
def ss(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def joint(P,n):return P[J[n]].mean(0)
EY=dict(big=1.2)
FACE={'eyes/*-eye-scale-incr':.55,'nose/nose-scale-horiz-decr':.35,'nose/nose-scale-vert-decr':.25,'nose/nose-hump-decr':.4,'mouth/mouth-angles-up':.55,'mouth/mouth-lowerlip-volume-incr':.3,'head/head-fat-incr':.12,'cheek/*-cheek-bones-incr':.2,'eyes/*-eye-bag-decr':.6}
C={
'nil':dict(par=dict(g=0,m=.58,w=.4,h=.52,prop=.85,race=(0,.28,.72),breast=.42,firm=.75),face={'head/head-oval':.5,'chin/chin-width-decr':.3},skin='young_caucasian_female',tone=(.945,.775,.65),hair='elvs_reverse_french_braid_bun',hairc=(.24,.15,.12),iris='#3f7f74',lip=(.80,.42,.40)),
'ates':dict(par=dict(g=1,m=.72,w=.4,h=.45,prop=.9,race=(.5,.1,.4)),face={'chin/chin-width-incr':.25,'nose/nose-scale-horiz-decr':.5},skin='young_african_male',tone=(.70,.46,.32),hair='culturalibre_hair_02',hairc=(.10,.075,.07),iris='#5a3418',lip=(.60,.34,.28)),
'defne':dict(par=dict(g=0,m=.5,w=.46,h=.5,prop=.75,race=(.9,0,.1),breast=.45,firm=.7),face={'head/head-oval':.4},skin='young_african_female',tone=(.46,.285,.20),hair='toigo_curled_under_bob_with_bangs',hairc=(.085,.065,.07),iris='#3b2415',lip=(.50,.22,.22)),
'mujgan':dict(par=dict(g=0,age=.68,m=.48,w=.58,h=.4,prop=.6,race=(0,0,1),breast=.6,firm=.5),face={'head/head-round':.35,'cheek/*-cheek-volume-incr':.3},skin='middleage_caucasian_female',tone=(.965,.80,.70),hair='short04',hairc=(.66,.20,.11),iris='#3f8a5c',lip=(.82,.10,.20)),
'chad':dict(par=dict(g=1,m=1,w=.56,h=.52,prop=1,race=(0,0,1)),face={'head/head-square':.35,'chin/chin-width-incr':.35,'chin/chin-prominent-incr':.25},skin='young_caucasian_male',tone=(.875,.64,.48),hair='short02',hairc=(.47,.30,.17),iris='#3f7fd0',lip=(.72,.44,.38)),
'bestie':dict(par=dict(g=0,m=.68,w=.46,h=.5,prop=1,race=(.42,0,.58),breast=.5,firm=.85),face={'mouth/mouth-lowerlip-volume-incr':.4,'mouth/mouth-upperlip-volume-incr':.35},skin='young_african_female',tone=(.745,.50,.36),hair='ponytail01',hairc=(.215,.115,.085),iris='#7a4a22',lip=(.80,.32,.42)),
}
def body(c):
    k=C[c];mod=dict(FACE);[mod.__setitem__(a,mod.get(a,0)+b) for a,b in k['face'].items()];P=shape(mod=mod,**k['par'])
    # friendlier proportions: a bigger head on a slimmer neck, bigger eyes and hands. Everything that hangs on the body follows
    hd=joint(P,'head____head');top=P[:13380,1].max();male=k['par']['g']>.5
    s=1.17 if male else 1.2;w=ss(hd[1]-.55,hd[1]+.35,P[:,1])*(np.abs(P[:,0])<1.6);piv=np.array([0,hd[1]-.25,hd[2]]);P=P+(P-piv)*((s-1)*w)[:,None]
    for sd in('L','R'):
        e=joint(P,'eye.'+sd+'____head');r=np.linalg.norm((P-e)*[1,1.15,.8],axis=1);w=1-ss(.16,.62,r);P=P+(P-e)*((EY['big']-1)*w)[:,None]
        h=joint(P,'wrist.'+sd+'____head');wr=np.zeros(len(P));
    # a plain chest, as under any shirt: the surface there is drawn anew as smoothly as its surroundings allow
    e=np.concatenate([F0[:,[0,1]],F0[:,[1,2]],F0[:,[2,3]],F0[:,[3,0]]]);e=np.concatenate([e,e[:,::-1]])
    for sd in 'LR':
        tip=P[J['breast.'+sd+'____tail'][0]];rr=.62 if k['par']['g']<.5 else .8;d=np.linalg.norm(P[:13380]-tip,axis=1);ins=np.where(d<rr)[0];q=e[np.isin(e[:,0],ins)];idx=np.full(13380,-1);idx[ins]=np.arange(len(ins));cnt=np.bincount(idx[q[:,0]],minlength=len(ins))[:,None].astype(float)
        lap=lambda A:(lambda a:(np.add.at(a,idx[q[:,0]],A[q[:,1]]),a/cnt)[1])(np.zeros((len(ins),3)));P0_=P.copy()
        for _ in range(500):P[ins]=lap(P)
        flat=P[ins].copy();w=ss(rr,rr*.55,d[ins])[:,None];dome=np.array([0,0,1.])*(.16 if k['par']['g']<.5 else .05)*(1-(d[ins]/rr)**2)[:,None];P[ins]=P0_[ins]*(1-w)+(flat+dome)*w
    return P
RK=lambda c:max(zip(C[c]['par']['race'],('african','asian','caucasian')))[1]
def express(P,c,**w):                     # facial muscles: the free data has them per heritage
    for n,v in w.items():add(P,'expression/units/'+RK(c)+'/'+n.replace('_','-'),v)
    return P
def rest(P,c):                            # the face at rest: soft lids, a hint of a smile, open brows
    P=P.copy();add(P,'eyebrows/eyebrows-trans-up',.35);add(P,'eyebrows/eyebrows-angle-up',.55 if C[c]['par']['g']<.5 else .35);e=.2 if C[c]['par']['g']<.5 else .04;return express(P,c,eye_left_closure=e,eye_right_closure=e,mouth_corner_puller=.32)
def eyeball(P,sd):
    # the hidden eyeball of the base mesh tells where the eye is and how big
    m,a,V=proxy('eyes_high-poly',P);q=V[V[:,0]*(1 if sd=='L' else -1)>0];c=(q.min(0)+q.max(0))/2;return c+[0,0,-.035],(q.max(0)-q.min(0)).max()/2*.965
def dmask(n):
    i,d=tgt(n);m=np.zeros(len(P0));m[i]=np.linalg.norm(d,axis=1);return m/m.max()
HEADF=(UV0[U0][:,:,0].min(1)>.615)&(UV0[U0][:,:,1].min(1)>.19)&(P0[F0][:,:,1].min(1)>joint(P0,'neck01____head')[1]-.6)
def headuv():
    u=UV0[np.unique(U0[HEADF])];return u.min(0),u.max(0)
def raster(uv,T,vals,res):
    # paint values given per corner into a square picture
    out=np.zeros((res,res,vals.shape[-1]));hit=np.zeros((res,res),bool);q=uv*[res,res];
    for t in range(len(T)):
        a,b,c=q[t];x0,y0=np.floor(q[t].min(0)-1).astype(int);x1,y1=np.ceil(q[t].max(0)+1).astype(int);x0=max(x0,0);y0=max(y0,0);x1=min(x1,res);y1=min(y1,res)
        if x1<=x0 or y1<=y0:continue
        X,Y=np.meshgrid(np.arange(x0,x1)+.5,np.arange(y0,y1)+.5);d=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if abs(d)<1e-9:continue
        w1=((X-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Y-a[1]))/d;w2=((b[0]-a[0])*(Y-a[1])-(X-a[0])*(b[1]-a[1]))/d;w0=1-w1-w2;m=(w0>-.02)&(w1>-.02)&(w2>-.02)
        if m.any():out[y0:y1,x0:x1][m]=(w0[...,None]*vals[t,0]+w1[...,None]*vals[t,1]+w2[...,None]*vals[t,2])[m];hit[y0:y1,x0:x1]|=m
    return out,hit
def blur(a,r):
    from PIL import Image as I
    ch=[np.asarray(I.fromarray(a[...,k].astype(np.float32),'F').filter(ImageFilter.GaussianBlur(r))) if 0 else gauss(a[...,k],r) for k in range(a.shape[-1])];return np.stack(ch,-1)
def gauss(a,r):
    n=int(r*3)|1;x=np.arange(-n,n+1);k=np.exp(-x*x/(2*r*r));k/=k.sum()
    p=np.pad(a,((n,n),(0,0)),'edge');a=np.stack([np.convolve(p[:,j],k,'valid') for j in range(p.shape[1])],1);p=np.pad(a,((0,0),(n,n)),'edge');return np.stack([np.convolve(p[i],k,'valid') for i in range(p.shape[0])],0)
_lips={}
def lipmask(res,lo,hi):                   # where the lips are: read once from the texture that shows them best, the same for every face
    if res not in _lips:
        im=Image.open(TEX+'skin_young_caucasian_female_bare.jpg').convert('RGB');W,H=im.size;a=np.asarray(im.crop((int(lo[0]*W),int((1-hi[1])*H),int(hi[0]*W),int((1-lo[1])*H))).resize((res,res),Image.LANCZOS)).astype(float)/255
        q=gauss(a[...,0]/np.maximum(a[...,1],.05),1.5);_lips[res]=ss(.13,.30,q-gauss(q,60))
    return _lips[res]
def facepaint(c,P,res=1024,scalp=None):
    # the head's own texture: clean skin with the fine shadows of a real one, then lips, blush, stubble and freckles by where they are on the face
    k=C[c];T=tris(F0[HEADF],U0[HEADF]);lo,hi=headuv();uv=(UV0[T[:,:,1]]-lo)/(hi-lo);uv[...,1]=1-uv[...,1]
    ey=(eyeball(P,'L')[0]+eyeball(P,'R')[0])/2;sc=abs(eyeball(P,'L')[0][0]);Q=(P-ey)/sc                       # face units: 1 = half the distance between the eyes
    M=np.stack([Q[:,0],Q[:,1],Q[:,2],np.maximum(dmask('mouth/mouth-lowerlip-volume-incr'),dmask('mouth/mouth-upperlip-volume-incr')),np.maximum(dmask('cheek/l-cheek-volume-incr'),dmask('cheek/r-cheek-volume-incr')),scalp if scalp is not None else np.zeros(len(P))],1)
    g,hit=raster(uv,T,M[T[:,:,0]],res);x,y,z,lip,chk,sca=[g[...,i] for i in range(6)]
    im=Image.open(TEX+'skin_'+k['skin']+'_bare.jpg').convert('RGB');W,H=im.size;im=np.asarray(im.crop((int(lo[0]*W),int((1-hi[1])*H),int(hi[0]*W),int((1-lo[1])*H))).resize((res,res),Image.LANCZOS)).astype(float)/255
    lum=im.mean(-1,keepdims=True);det=np.clip(lum/np.maximum(blur(lum,34),.02),.35,1.5);det=1+(blur(det,1.2)-1)*(.62 if k['par']['g']<.5 else .75)
    tone=np.array(k['tone']);A_=np.ones((res,res,1))*tone;mix=lambda a,col,m:a*(1-m[...,None])+np.array(col)*m[...,None];front=ss(-1.9,-.4,z)
    dark=tone.mean()<.45;warm=np.clip(tone*[1.03,.80,.78],0,1)
    A_=mix(A_,warm,.55*np.exp(-(((np.abs(x)-1.05)/.55)**2+((y+1.15)/.45)**2))*front);A_=mix(A_,warm,.5*np.exp(-((x/.35)**2+((y+1.1)/.3)**2))*front);A_=A_*det
    L=lipmask(res,lo,hi)*front*np.exp(-((x/.95)**6+((y+2.05)/.5)**6));A_=mix(A_,np.array(k['lip'])*det[...,0].mean(),L*(.92 if k['par']['g']<.5 else .55))
    A_=mix(A_,np.array(k['hairc'])*.72,ss(.25,.75,sca))
    if c in('ates','chad'):
        # jaw, chin and upper lip; the line on the cheek runs from the ear to the corner of the mouth
        mouth=np.exp(-((x/.78)**4+((y+2.02)/.27)**4));edge=-1.98+1.5*np.clip(np.abs(x)/2.15,0,1)**4;b=ss(.0,.2,edge-y)*ss(-4.6,-3.5,y)*(1-mouth)*(1-L);must=ss(0,.1,-1.62-y-.1*np.abs(x))*ss(0,.1,y+1.93+.12*np.abs(x))*ss(.95,.8,np.abs(x));
        rn=np.random.RandomState(3).rand(res,res);n=gauss(rn,.7);n=(n-n.mean())/n.std();b=np.clip(np.maximum(b*ss(2.12,2.0,np.abs(x)),must),0,1)
        A_=mix(A_,np.array(k['hairc'])*(1.0 if c=='ates' else 1.25),np.clip(b*((.86 if c=='ates' else .34)+(.07 if c=='ates' else .10)*n),0,1))
    # eyebrows, hair by hair
    fem=k['par']['g']<.5;ax=np.abs(x);t=np.clip((ax-.34)/(1.62-.34),0,1);cy=.60+(.30 if fem else .20)*np.sin(np.clip(t*1.12,0,1)*np.pi*.72)-.05;th=(.115 if fem else .15)*(1-.72*t**1.7)*ss(0,.12,t+.03)*(1.18 if c in('ates','chad') else 1)
    u_=(ax*1.0-(y-cy)*.9);st=np.sin(u_*95+np.sin(y*40)*.8)*.5+.5;br=ss(1.12,.72,np.abs(y-cy)/np.maximum(th,1e-3))*(ax>.30)*(ax<1.66)*(.74+.26*st)*front;bc=np.array(k['hairc'])*(.8 if c!='mujgan' else .75);A_=mix(A_,np.clip(bc,.03,1),br*.93)
    if c=='bestie':
        r=np.random.RandomState(7)
        for _ in range(46):
            fx=r.uniform(-1.45,1.45);fy=-1.0+r.normal(0,.2)-.12*abs(fx);s_=r.uniform(.022,.045);A_=mix(A_,tone*[.62,.5,.45],.75*np.exp(-(((x-fx)/s_)**2+((y-fy)/s_)**2))*front)
    if c=='mujgan':A_=mix(A_,(.30,.13,.09),np.exp(-(((x+.95)/.055)**2+((y+1.72)/.055)**2))*front);A_=mix(A_,(.36,.66,.72),.55*np.exp(-(((np.abs(x)-1.02)/.5)**2+((y-.42)/.17)**2))*front)
    # no seams: let the colours run over the edges of the islands
    h=hit.copy();
    for _ in range(12):
        for ax,d in((0,1),(0,-1),(1,1),(1,-1)):
            r2=np.roll(h,d,ax)&~h;A_[r2]=np.roll(A_,d,ax)[r2];h|=r2
    A_[~h]=tone;return np.clip(A_,0,1),T,uv


def hairtex(c,tex,name,res=1024):         # the strands of the free hair picture in the coach's own colour
    im=Image.open(TEX+tex).convert('RGBA');im=im.resize((min(res,im.size[0]),min(res,im.size[1])),Image.LANCZOS);a=np.asarray(im).astype(float)/255;l=a[...,:3].mean(-1);m=a[...,3]>.5;l=l/l[m].mean();l=1+(np.clip(l,.2,2.2)-1)*.75;col=np.clip(l[...,None]*np.array(C[c]['hairc']),0,1);al=a[...,3:];h=m.copy();f=col.copy()
    for _ in range(6):
        for ax,d in((0,1),(0,-1),(1,1),(1,-1)):q=np.roll(h,d,ax)&~h;f[q]=np.roll(f,d,ax)[q];h|=q
    f[~h]=np.array(C[c]['hairc']);Image.fromarray((np.concatenate([f,al],-1)*255).astype(np.uint8)).save(TMP+name)
