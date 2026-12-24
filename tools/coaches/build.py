# everything the app needs for one coach: skin, clothes, hair and things on 57 bones, with a face that can blink, smile and talk
from dress import *
import sys
KEEP=['root','spine05','spine04','spine03','spine02','spine01','neck01','neck02','head']
for s_ in 'LR':KEEP+=[n+'.'+s_ for n in('clavicle','upperarm01','upperarm02','lowerarm01','lowerarm02','wrist','upperleg01','upperleg02','lowerleg01','lowerleg02','foot','toe')]+[f'finger{i}-{k}.{s_}' for i in range(1,6) for k in(1,2,3)]
KEEP+=['eye.L','eye.R','tail1','tail2','tail3'];KI={n:i for i,n in enumerate(KEEP)};BN={b['name']:b for b in BM['bones']}
def keepof(n):
    if n.startswith('toe'):return 'toe'+n[-2:]
    if n.startswith('shoulder'):return 'clavicle'+n[-2:]
    if n=='neck03':return 'neck02'
    while n not in KI:n=BN[n]['parent']
    return n
PAR={n:(('head' if n.startswith('eye') or n=='tail1' else {'tail2':'tail1','tail3':'tail2'}.get(n)) or ('foot'+n[-2:] if n.startswith('toe') else None)) for n in KEEP}
for n in KEEP:
    if PAR[n] is None and n!='root':
        p=BN[n]['parent'];PAR[n]=keepof(p) if p else None
ORD=sorted(KEEP,key=lambda n:(lambda d:d)(sum(1 for _ in iter(lambda q=[n]:(q.__setitem__(0,PAR[q[0]]) or q[0]),None))) if n!='root' else 0)
def reduceW(f):
    R=np.zeros((NB,len(KEEP)))
    for i,n in enumerate(f.names):R[:,KI[keepof(n)]]+=f.W[:,i]
    return R/np.maximum(R.sum(1,keepdims=True),1e-9)
EXP={'blinkL':dict(eye_left_closure=.86),'blinkR':dict(eye_right_closure=.86),'smile':dict(mouth_corner_puller=.85,mouth_part_later=.12),'open':dict(mouth_open=.62),'round':dict(mouth_pursing=.75,mouth_protusion=.55),'wide':dict(mouth_retraction=.6,mouth_part_later=.35),'sad':dict(mouth_depression=.55,eyebrows_left_inner_up=.7,eyebrows_right_inner_up=.7),'browUp':dict(eyebrows_left_up=.8,eyebrows_right_up=.8,eye_left_opened_up=.25,eye_right_opened_up=.25),'browDown':dict(eyebrows_left_down=.7,eyebrows_right_down=.7)}
def innermouth():                         # the pieces of the skin that are neither head nor body: inside of the mouth and behind the eyes
    TT=tris(F0[~HEADF],U0[~HEADF]);uvt=TT[:,:,1];p=np.arange(uvt.max()+1)
    def find(a):
        while p[a]!=a:p[a]=p[p[a]];a=p[a]
        return a
    for a,b,c in uvt:
        x,y,z=find(a),find(b),find(c);p[y]=x;p[find(z)]=x
    rt=np.array([find(a) for a in uvt[:,0]]);yv=P0[TT[:,:,0]][:,:,1];lim=joint(P0,'neck02____head')[1];bad=np.zeros(len(TT),bool)
    for q in np.unique(rt):
        k=rt==q
        if yv[k].min()>lim-.25:bad|=k
    return bad
def top4(W):
    i=np.argsort(-W,1)[:,:4];w=np.take_along_axis(W,i,1);w=w/np.maximum(w.sum(1,keepdims=True),1e-9);q=np.floor(w*255+.5).astype(int);q[:,0]+=255-q.sum(1);return i.astype(np.uint8),np.clip(q,0,255).astype(np.uint8)
def export(c,out):
    k=C[c];P=rest(body(c),c);f=Fit(P);RW=reduceW(f);L=outfit(c,f);cover=np.maximum.reduce([a for a,*_ in L]);Nb=normals(P[:NB],f.T);lo,hi=headuv();male=k['par']['g']>.5;parts=[]
    Pm={n:express(P.copy(),c,**w) for n,w in EXP.items()}
    hm,ha,hV=proxy('hair_'+k['hair'],P);q=P[:NB];sk=np.zeros(len(P));hh=np.where(q[:,1]>joint(P,'head____head')[1])[0];hfv,hfu,hfn=faces(ha);hT=tris(hfv,hfu,hfn)[:,:,0];hS=np.concatenate([hV,hV[hT].mean(1),(hV[hT[:,0]]+hV[hT[:,1]])/2,(hV[hT[:,1]]+hV[hT[:,2]])/2]);d_=np.array([np.min(((hS-q[i])**2).sum(1)) for i in hh])**.5;eyc=eyeball(P,'L')[0]
    sk[hh]=(1-ss(.04,.12,np.maximum(dmask('ears/l-ear-scale-incr'),dmask('ears/r-ear-scale-incr'))[hh]))*ss(.34,.16,d_)*np.maximum(ss(.62,.95,q[hh,1]-eyc[1]),ss(f.j('head')[2]+.15,f.j('head')[2]-.15,q[hh,2]));sk[:NB]=(sk[:NB]+f.avg(sk[:NB][:,None])[:,0])/2
    tex,T,uv=facepaint(c,P,scalp=sk);Image.fromarray((tex*255).astype(np.uint8)).save(f'{out}/{c}-face.webp',quality=88,method=6)
    def put(name,v,n,t,W,uv=None,col=None,morph=None,mat=None,tex=None,b=None):parts.append(dict(name=name,v=v,n=nrm(n),t=t,W=W,uv=uv,col=col,morph=morph,mat=mat or name,tex=tex,b=b))
    v,u,t,s=split(P,(UV0-lo)/(hi-lo),T);put('head',v,Nb[s],t,RW[s],uv=u,morph={n:Pm[n][s]-P[s] for n in EXP},tex='face')
    # the rest of the skin, without what is under clothes; the inside of the mouth apart
    Ta=tris(F0[~HEADF],U0[~HEADF])[:,:,0];inner=innermouth();Tb=Ta[~inner];fc=.2-cover;fc=np.minimum(fc,(f.y-(f.an[1]-.18))*3 if c!='nil' else 9);Tb=Tb[(fc[Tb]>0).any(1)];t,(v,n,w),_=clip(Tb,fc,[P[:NB],Nb,RW]);tone=np.array(k['tone']);nail=np.ones((len(v),3))*tone;put('skin',v,n,t,w,col=nail)
    Ti=Ta[inner];us,inv=np.unique(Ti,return_inverse=True);put('mouth',P[us],Nb[us],inv.reshape(-1,3),RW[us],col=np.ones((len(us),3))*np.array([.42,.12,.13]),morph={n:Pm[n][us]-P[us] for n in EXP})
    def prox(name,fn,texname,res=1024,sel=None,bone=None,morph=False,mat=None,col=None,W=None,mv=None):
        m,a,V=proxy(fn,P);fv,fu,n=faces(a);TT=tris(fv,fu,n)
        if sel is not None:TT=TT[sel(V,TT[:,:,0])]
        V0_=V;V=mv(V) if mv else V
        v,u,t,s=split(V,a['uvs'].reshape(-1,2),TT);r=a['refs'].reshape(-1,3);w_=np.abs(a['weights'].reshape(-1,3));w_=w_/np.maximum(w_.sum(1,keepdims=True),1e-9);RR=np.vstack([RW,np.zeros((len(P)-NB,len(KEEP)))])
        Wp=(RR[r]*w_[:,:,None]).sum(1)
        if bone:Wp=np.zeros_like(Wp);Wp[:,KI[bone]]=1
        for i in np.where(Wp.sum(1)<.6)[0]:Wp[i]=RW[np.argmin(((P[:NB]-V[i])**2).sum(1))]
        if W is not None:Wp=W(V0_,Wp)
        mo=None
        if morph:mo={n:(proxy(fn,Pm[n])[2]-V)[s] for n in EXP}
        put(name,v,nsplit(V,TT[:,:,0],s),t,Wp[s],uv=u,morph=mo,tex=texname,mat=mat,col=None if col is None else np.ones((len(v),3))*col);return V
    if not male:prox('lashes','eyelashes_eyelashes0'+('4' if not male else '1'),'lash',morph=True)
    prox('teeth','teeth_teeth_base','teeth',morph=True,bone='head')
    hi_=hood(c,f,hV);sel=None
    if c=='chad':
        ct,axx=f.capline
        def sel(V,T):z=V[T].mean(1);h=(z-ct)@axx;return(h<.06)|((z[:,2]>ct[2]+.75)&(h<.10)&(np.abs(z[:,0])<.60))
    Wh=None;tj=None;LIFT_=np.array([.06,.42,-.02])
    if c=='bestie':
        back=f.P[(f.y>eyc[1]+.2)][:,2].min();base=hV[(hV[:,2]<back-.05)];top=base[base[:,1]>np.quantile(base[:,1],.9)].mean(0);low=base[base[:,1]<np.quantile(base[:,1],.05)].mean(0);tj=[top+LIFT_,top+(low-top)*.33*1.15+LIFT_,top+(low-top)*.68*1.15+LIFT_]
        def Wh(V,W):
            u=(V-top)@(low-top)/((low-top)@(low-top));m=ss(back+.10,back-.12,V[:,2])*ss(-.25,.02,u);Z=np.zeros_like(W);a=np.clip(u*3,0,2.999);i=a.astype(int);fr=a-i;ii=np.arange(len(V));Z[:,KI['head']]=1;Y=np.zeros_like(W);b=[KI['tail1'],KI['tail2'],KI['tail3']]
            for q in range(3):Y[ii,b[q]]=np.clip(1-np.abs(np.clip(u*3-.5,0,2)-q),0,1)
            Y/=np.maximum(Y.sum(1,keepdims=True),1e-9);return Z*(1-m[:,None])+Y*m[:,None]
        mask=lambda V:(ss(back+.02,back-.10,V[:,2])*ss(-.30,.0,(V-top)@(low-top)/((low-top)@(low-top))))[:,None]
        arch=lambda V:np.sin(np.pi*np.clip(((V-top)@(low-top)/((low-top)@(low-top))+.02)/.62,0,1))[:,None]*np.array([.10,.40,-.42])
        mvb=lambda V:V+((V-top)*[1.9,.10,1.6]+LIFT_+arch(V))*mask(V)
        uu=(hV-top)@(low-top)/((low-top)@(low-top));near=mvb(hV)[(uu>-.02)&(uu<.14)&(mask(hV)[:,0]>.6)];root=near.mean(0);tj=[root,root+(low-top)*.36,root+(low-top)*.72]
        a_=np.linspace(0,2*np.pi,30,False);ax=nrm(low-top);b1=nrm(np.cross(ax,[1.,0,0]));b2=np.cross(ax,b1);cc=root;rad_=np.quantile(np.linalg.norm((near-root)-((near-root)@ax)[:,None]*ax,axis=1),.75);hi_.append(solid([tube(np.array([cc+(b1*np.cos(t)+b2*np.sin(t))*(rad_+.04+.03*np.cos(t*9)) for t in a_]),.11,True,10)],'velour',sr('#ffb3dc'),'head'))
    prox('hair','hair_'+k['hair'],'hair',sel=sel,bone='head',W=Wh,mv=(lambda V:mvb(V)) if c=='bestie' else None);hairtex(c,hm['material'].get('dye') or hm['material']['diffuse'],f'h_{c}.png');Image.open(TMP+f'h_{c}.png').save(f'{out}/{c}-hair.webp',quality=82,method=6,alpha_quality=90)
    sc={'ates':(1,.98,.96),'defne':(1,.80,.22),'mujgan':(1,.72,.82),'chad':(1,.99,.97),'bestie':(1,.99,1)}.get(c)
    if sc:prox('shoes','shoes_shoes05','shoe',sel=lambda V,T:V[T][:,:,1].max(1)<f.an[1]+(.12 if c in('defne','mujgan','bestie') else 9),col=np.array(sc))
    for fd,V,mat,col in L:q=cloth(f,fd,V,mat,col);W=np.zeros((len(q['w']),len(KEEP)));[W.__setitem__((slice(None),KI[keepof(n)]),W[:,KI[keepof(n)]]+q['w'][:,i]) for i,n in enumerate(f.names)];put(mat,q['v'],q['n'],q['t'],W,col=q['c'],mat=mat,b=q['b'])
    for q in hi_:W=np.zeros((len(q['v']),len(KEEP)));W[:,KI[q['bone']]]=1;put(q['mat'],q['v'],q['n'],q['t'],W,col=q['c'],mat=q['mat'],b=q['b'])
    # bones
    js={}
    for n in KEEP:
        if n.startswith('eye'):js[n]=eyeball(P,n[-1])[0]
        elif n.startswith('toe'):js[n]=joint(P,'toe2-1.'+n[-1]+'____head')
        elif n.startswith('tail'):js[n]=(tj or [f.j('head')]*3)[int(n[4])-1]
        else:js[n]=joint(P,n+'____head')
    tips={s_:[float(x) for x in joint(P,'finger3-3.'+s_+'____tail')] for s_ in 'LR'};ground=float(P[:NB,1].min())-(.16 if sc else .02)
    buf=b'';meta=dict(bones=[[n,PAR[n],[round(float(x),4) for x in js[n]]] for n in KEEP],eye=[float(eyeball(P,'L')[1]),k['iris']],ground=ground,top=float(P[:NB,1].max()),tips=tips,ball=[round(float(x),3) for x in joint(P,'toe2-3.L____tail')],morphs=list(EXP),parts=[])
    def add_(a):
        nonlocal buf
        buf+=b'\0'*(-len(buf)%4);o=len(buf);buf+=np.ascontiguousarray(a).tobytes();return o
    for q in parts:
        v=q['v'];lo_=v.min(0);sc_=max((v.max(0)-lo_).max(),1e-6)/65535;e=dict(name=q['name'],mat=q['mat'],n=len(v),lo=[round(float(x),5) for x in lo_],sc=float(sc_),tex=q['tex'])
        e['p']=add_(np.concatenate([np.round((v-lo_)/sc_).astype(np.uint16),np.zeros((len(v),1),np.uint16)],1));e['nn']=add_(np.concatenate([np.round(q['n']*127).astype(np.int8),np.zeros((len(v),1),np.int8)],1));i4,w4=top4(q['W']);e['si']=add_(i4);e['sw']=add_(w4);t=q['t'].astype(np.uint32);e['i32']=int(len(v)>65535);e['i']=add_(t if e['i32'] else t.astype(np.uint16));e['ni']=int(t.size)
        if q['uv'] is not None:e['uv']=add_(np.round(np.clip(q['uv'],0,1)*65535).astype(np.uint16))
        if q['col'] is not None:e['c']=add_(np.concatenate([np.round(np.clip(q['col'],0,1)*255).astype(np.uint8),np.full((len(v),1),255,np.uint8)],1))
        if q['morph']:
            mm=max(float(np.abs(x).max()) for x in q['morph'].values());e['ms']=mm/127;e['m']=add_(np.concatenate([np.concatenate([np.round(q['morph'][n]/mm*127).astype(np.int8),np.zeros((len(v),1),np.int8)],1) for n in EXP]))
        meta['parts'].append(e)
    h=json.dumps(meta,separators=(',',':')).encode();h+=b' '*(-len(h)%4);open(f'{out}/{c}.bin','wb').write(b'DIDT'+struct.pack('<I',len(h))+h+buf);print(c,'triangles',sum(q['t'].shape[0] for q in parts),'KB',(len(h)+len(buf))//1024,flush=True)
if __name__ == '__main__':
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    for c in sys.argv[2:] or C: export(c, out)
    im=Image.open(TEX+'outfit_shoes05.jpg').convert('RGB').resize((512,512),Image.LANCZOS);l=np.asarray(im).astype(float).mean(-1)/255;l=np.clip((l-l.mean())*1.05+.80,.16,1);Image.fromarray((l*255).astype(np.uint8)).convert('RGB').save(out+'/shoe.webp',quality=85)
    Image.open(TEX+[x for x in sorted(os.listdir(TEX)) if x.startswith('teeth')][0]).convert('RGB').resize((256,256)).point(lambda v:min(255,int(v*1.28))).save(out+'/teeth.webp',quality=80)
    la=Image.open(TEX+'eyelashes_eyelashes04.png').convert('RGBA').resize((512,512),Image.LANCZOS).split()[3];Image.merge('RGBA',[Image.new('L',la.size,v) for v in(20,12,12)]+[la]).save(out+'/lash.webp',quality=80,exact=True)
