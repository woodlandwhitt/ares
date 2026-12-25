"""Boot soles were cut wider than the boots. Pulls each one in to just outside the boot above it. python3 tools/art/soles.py game/models/crew/*.glb"""
import json,struct,sys,numpy as np
T={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}; C={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
for path in sys.argv[1:]:
    raw=bytearray(open(path,'rb').read()); n=struct.unpack('<I',raw[12:16])[0]; j=json.loads(raw[20:20+n]); base=20+n+8
    for m in j['meshes']:
        if not m['name'].startswith('suit'): continue
        for p in m['primitives']:
            a=j['accessors'][p['attributes']['POSITION']]; v=j['bufferViews'][a['bufferView']]; o=base+v.get('byteOffset',0)+a.get('byteOffset',0)
            P=np.frombuffer(raw,'<f4',a['count']*3,o).reshape(-1,3).copy(); moved=0; worst=0
            for s in (1,-1):
                side=P[:,0]*s>0; sole=side&(P[:,1]<.034); up=side&(P[:,1]>.036)&(P[:,1]<.085)
                if sole.sum()<8 or up.sum()<20: print(path,'no sole',sole.sum(),up.sum()); continue
                B=P[up][:,[0,2]]; c=(B.min(0)+B.max(0))/2; d=B-c; th=np.arctan2(d[:,1],d[:,0]); r=np.hypot(*d.T)
                g=np.linspace(-np.pi,np.pi,73); R=np.array([max([q for q,t in zip(r,th) if abs((t-k+np.pi)%(2*np.pi)-np.pi)<.16] or [0]) for k in g])
                R=np.where(R==0,np.interp(g,g[R>0],R[R>0]),R)
                i=np.where(sole)[0]; e=P[i][:,[0,2]]-c; q=np.hypot(*e.T); t=np.arctan2(e[:,1],e[:,0]); lim=np.interp(t,g,R)*.985-.001
                k=np.minimum(1,lim/np.maximum(q,1e-6)); moved+=(k<.999).sum(); worst=max(worst,(q-lim).max()); P[i,0]=c[0]+e[:,0]*k; P[i,2]=c[1]+e[:,1]*k
            raw[o:o+P.nbytes]=P.astype('<f4').tobytes(); print(path,'moved',moved,'furthest %.3f m'%worst)
    open(path,'wb').write(raw)
