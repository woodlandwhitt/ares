#!/usr/bin/env python3
"""Off the Dial's voices: every line whose id starts "xo", into game/voice/<id>.ogg, with its lip-sync in game/voice/mouths.json.

The rest of ARES is voiced with VoxCPM2 (perform.py, judge.py, mix.py), which comes from huggingface.co. When that can't be
reached, this makes new lines out of the ones there already are:

  crew  A few takes of each line by Pocket TTS, prompted with that character's own recordings in the nearest mood; brought
        to their pitch and pace; then each moment of it swapped for the nearest moments of about two and a half minutes of
        their own recordings (kNN-VC). The best take has every word there and sounds the most like them.
        "again" is for the lines that came out weak: it also starts from clear Kokoro readings.
  city  Meridian's own people, the way Ashfall: Meridian voices them. WMRD and Free Radio are Piper's LibriTTS speakers 288
        and 380 through Ashfall's filters, and where Ashfall already has the line it's Ashfall's recording. Addie and the
        operator are Kokoro, with the blends Ashfall uses.
  mix   The chosen takes, with the top of the voice put back (kNN-VC stops at 8 kHz), at the game's loudness, and lip-sync
        from a CTC recogniser's letter times.

    crossover.py crew WHO TOOLS OUT [TAKES] [ids [again]]
    crossover.py city TOOLS OUT ASHFALL/godot/voice [ids]
    crossover.py mix  TOOLS OUT [ids]
TOOLS holds, each from its own GitHub release:
    pocket/   sherpa-onnx-pocket-tts-2026-01-26          (k2-fsa/sherpa-onnx, tts-models)
    ctc/      sherpa-onnx-nemo-parakeet_tdt_ctc_110m-en-36000-int8  (k2-fsa/sherpa-onnx, asr-models)
    wespeaker_en_voxceleb_resnet34_LM.onnx               (k2-fsa/sherpa-onnx, speaker-recongition-models)
    knnvc/    bshall/knn-vc's source, with WavLM-Large.pt and prematch_g_02500000.pt beside it
    kokoro/   kokoro-v1.0.onnx, voices-v1.0.bin          (thewh1teagle/kokoro-onnx, model-files-v1.0)
    piper/    en-us-libritts-high.onnx and .json         (rhasspy/piper, v0.0.2)
Needs: pip install sherpa-onnx torch torchaudio soundfile scipy kokoro-onnx piper-tts, and ffmpeg."""
import sys, os, json, re, io, glob, time, random, hashlib, difflib, subprocess, wave
import numpy as np, soundfile as sf
from math import gcd
from scipy.signal import resample_poly, hilbert, butter, sosfiltfilt
WHAT = sys.argv[1] if len(sys.argv) > 1 else ""
GAME = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/")
TOOLS = (sys.argv[3] if WHAT == "crew" else sys.argv[2]) + "/" if len(sys.argv) > 3 else ""
L = json.load(open(GAME + "data/lines.json"))

def pocket(threads=3):
	import sherpa_onnx as S; d=TOOLS+"pocket/"
	c=S.OfflineTtsConfig(model=S.OfflineTtsModelConfig(pocket=S.OfflineTtsPocketModelConfig(lm_flow=d+'lm_flow.onnx',lm_main=d+'lm_main.onnx',encoder=d+'encoder.onnx',decoder=d+'decoder.onnx',text_conditioner=d+'text_conditioner.onnx',vocab_json=d+'vocab.json',token_scores_json=d+'token_scores.json'),num_threads=threads))
	return S.OfflineTts(c)
def rec(i,sr=24000):
	a,s=sf.read(GAME+'voice/%s.ogg'%i,dtype='float32'); 
	if a.ndim>1: a=a.mean(1)
	g=gcd(sr,s); return resample_poly(a,sr//g,s//g).astype(np.float32)
_e=None
def emb(a,sr):
	global _e
	import sherpa_onnx as S
	if _e is None: _e=S.SpeakerEmbeddingExtractor(S.SpeakerEmbeddingExtractorConfig(model=TOOLS+'wespeaker_en_voxceleb_resnet34_LM.onnx',num_threads=2))
	st=_e.create_stream(); st.accept_waveform(sr,a); st.input_finished(); v=np.array(_e.compute(st)); return v/np.linalg.norm(v)
def f0(a,sr):
	a=a-a.mean(); fr=int(sr*.045); hop=int(sr*.01); o=[]
	pk=np.sqrt((a**2).mean())
	for i in range(0,len(a)-fr,hop):
		x=a[i:i+fr]
		if np.sqrt((x**2).mean())<pk*.6: continue
		c=np.fft.irfft(np.abs(np.fft.rfft(x*np.hanning(fr),2*fr))**2)[:fr]; lo=int(sr/520); hi=int(sr/45); k=lo+np.argmax(c[lo:hi]); 
		if c[k]>.45*c[0]: o.append(sr/k)
	return float(np.median(o)) if o else 0.
_r=None
def recog(a16):
	"""What was said, as [(token text, seconds)]"""
	global _r
	import sherpa_onnx as S
	if _r is None: _r=S.OfflineRecognizer.from_nemo_ctc(model=TOOLS+'ctc/model.int8.onnx',tokens=TOOLS+'ctc/tokens.txt',num_threads=2)
	st=_r.create_stream(); pad=np.zeros(4800,np.float32); st.accept_waveform(16000,np.concatenate([pad,a16.astype(np.float32),pad])); _r.decode_stream(st)
	r=st.result; return r.text.strip(),[(t,max(0.0,s-.3)) for t,s in zip(r.tokens,r.timestamps)]
def run(af,a,sr,out):
	p=subprocess.run(['ffmpeg','-loglevel','error','-f','f32le','-ar',str(sr),'-ac','1','-i','pipe:0','-af',af,'-ac','1','-ar',str(out),'-f','f32le','-'],input=a.astype(np.float32).tobytes(),capture_output=True); assert p.returncode==0,p.stderr; return np.frombuffer(p.stdout,np.float32).copy()
def knn():
	import torch
	K = TOOLS + "knnvc/"; sys.path.insert(0, K + "src")
	from hubconf import WavLM, WavLMConfig, HiFiGAN, AttrDict, KNeighborsVC
	h=AttrDict(json.load(open(K+'src/hifigan/config_v1_wavlm.json'))); g=HiFiGAN(h); g.load_state_dict(torch.load(K+'prematch_g_02500000.pt',map_location='cpu',weights_only=False)['generator']); g.eval(); g.remove_weight_norm()
	c=torch.load(K+'WavLM-Large.pt',map_location='cpu',weights_only=False); m=WavLM(WavLMConfig(c['cfg'])); m.load_state_dict(c['model']); m.eval()
	return KNeighborsVC(m,g,h,'cpu')

def crew(WHO, OUT, TAKES=9, ONLY=[], AGAIN=False):
	import torch, sherpa_onnx as S
	os.makedirs(OUT, exist_ok=True)
	AT={'ares':140,'buttons':108,'gary':84,'kepler':198,'nibs':350,'zebra':181,'reg':116}[WHO]          # about how high they are: nobody goes an octave from it
	def high(a,sr):
		a=a-a.mean(); fr=int(sr*.05); hop=int(sr*.01); o=[]; pk=np.sqrt((a**2).mean()); lo,hi=int(sr/(AT*1.8)),int(sr/(AT*.58))
		for i in range(0,len(a)-fr,hop):
			x=a[i:i+fr]
			if np.sqrt((x**2).mean())<pk*.6: continue
			c=np.fft.irfft(np.abs(np.fft.rfft(x*np.hanning(fr),2*fr))**2)[:fr]; k=lo+np.argmax(c[lo:hi])
			if c[k]>.35*c[0]: o.append(sr/k)
		return float(np.median(o)) if o else 0.
	NEAR={'flat':['flat','calm','sleepy','quiet','patient','tired'],'quiet':['quiet','hushed','sleepy','calm','patient'],'sleepy':['sleepy','tired','slow','quiet'],'calm':['calm','patient','sleepy','quiet'],'hushed':['hushed','whisper','quiet','sleepy'],
	 'whisper':['whisper','hushed','quiet','sleepy'],'tired':['tired','sleepy','slow'],'dreamy':['dreamy','awe','sleepy','quiet'],'awe':['awe','dreamy','awake','sleepy'],'awake':['awake','bright','sharp'],'slow':['slow','calm'],'sharp':['sharp','awake','flat','bright'],
	 'panic':['panic','afraid','scream'],'bright':['bright','glad'],'glad':['glad','bright','awake'],'shout':['shout','bright'],'patient':['patient','quiet','calm'],'plea':['plea','afraid']}
	PACE={'gary':2.4,'nibs':4.6,'buttons':2.9,'kepler':3.0,'reg':3.3,'ares':3.7,'zebra':3.6}[WHO]
	AT={'ares':140,'buttons':108,'gary':84,'kepler':198,'nibs':350,'zebra':181,'reg':116}[WHO]          # about how high they are: nobody goes an octave from it
	def high(a,sr):
		a=a-a.mean(); fr=int(sr*.05); hop=int(sr*.01); o=[]; pk=np.sqrt((a**2).mean()); lo,hi=int(sr/(AT*1.8)),int(sr/(AT*.58))
		for i in range(0,len(a)-fr,hop):
			x=a[i:i+fr]
			if np.sqrt((x**2).mean())<pk*.6: continue
			c=np.fft.irfft(np.abs(np.fft.rfft(x*np.hanning(fr),2*fr))**2)[:fr]; k=lo+np.argmax(c[lo:hi])
			if c[k]>.35*c[0]: o.append(sr/k)
		return float(np.median(o)) if o else 0.
	class Rec: pass
	own=[]
	for i,l in L.items():
		p=GAME+'voice/%s.ogg'%i
		if l['who']==WHO and not i.startswith('xo') and os.path.exists(p):
			r=Rec(); r.id=i; r.mood=l['mood']; r.text=l['text']; r.secs=sf.info(p).duration; r.words=len(l['text'].split()); own.append(r)
	def near(m): return NEAR.get(m,[m])+['*']
	def rank(m,r):
		n=near(m); return n.index(r.mood) if r.mood in n else len(n)
	moods=[]
	for i,l in L.items():
		if l['who']==WHO and i.startswith('xo') and l['mood'] not in moods: moods.append(l['mood'])
	rng=random.Random(7); kc=knn(); t0=time.time()
	# whose voice it is, and how high, in each mood
	def few(m,n=12): return sorted(own,key=lambda r:(rank(m,r),abs(r.secs-4.5)))[:n]
	F0={}; E=[]
	for m in moods:
		fs=[]
		for r in few(m):
			a=rec(r.id,16000); fs.append(high(a,16000)); E.append(emb(a,16000))
		F0[m]=float(np.median([f for f in fs if f>0]))
	if WHO=='nibs': F0={m:320. for m in F0}
	C=np.mean(E,0); C/=np.linalg.norm(C)
	# their own sounds: about two and a half minutes, mostly in the moods wanted
	pick=[]; secs=0
	for k in range(40):
		for m in moods:
			c=few(m,40)
			if k<len(c) and c[k] not in pick and secs<150: pick.append(c[k]); secs+=c[k].secs
	feats=[]
	with torch.inference_mode():
		for r in pick:
			a=rec(r.id,16000); feats.append(kc.get_features(torch.from_numpy(a)[None],vad_trigger_level=0))
	POOL=torch.cat(feats).cpu()
	print(WHO,'pool %.0fs'%secs,'moods',{m:round(f) for m,f in F0.items()},'own likeness %.2f'%np.mean([e@C for e in E]),'ready %.0fs'%(time.time()-t0),flush=True)
	CLEAR={'nibs':['am_puck','af_sky','am_eric','bf_lily'],'zebra':['bf_emma','bf_isabella','af_kore','bf_alice'],'kepler':['af_nicole','bf_lily','af_sky','am_adam'],'gary':['am_onyx','am_fenrir','bm_george','am_adam'],'ares':['am_michael','am_fenrir','am_onyx','am_puck'],'buttons':['bm_lewis','bm_george','bm_daniel','am_adam'],'reg':['bm_george','bm_fable','bm_lewis','am_michael']}[WHO]
	if AGAIN:
		from kokoro_onnx import Kokoro
		kk=Kokoro(TOOLS+'kokoro/kokoro-v1.0.onnx',TOOLS+'kokoro/voices-v1.0.bin')
	tts=pocket(1)
	SAY=[(r'\bReg\b','Redge'),(r'\bWMRD\b','W M R D'),(r'\bAres\b','Air-eez')]
	def norm(t):
		t=t.lower().replace('-',' '); t=re.sub(r"\bnineteen twenty three\b","1923",t); return re.findall(r"[a-z0-9']+",re.sub(r"'","",t))
	def right(text,heard):
		a,b=norm(text),norm(heard); s=difflib.SequenceMatcher(None,a,b,autojunk=False); ok=sum(x.size for x in s.get_matching_blocks())
		ja,jb=''.join(a),''.join(b); cs=difflib.SequenceMatcher(None,ja,jb,autojunk=False).ratio()          # it can't spell names; it can hear them
		return max(ok/max(len(a),len(b)),cs-.02)
	def ff(a,sr,af,out):
		p=subprocess.run(['ffmpeg','-loglevel','error','-f','f32le','-ar',str(sr),'-ac','1','-i','pipe:0','-af',af,'-ar',str(out),'-ac','1','-f','f32le','-'],input=a.astype(np.float32).tobytes(),capture_output=True); assert p.returncode==0,p.stderr; return np.frombuffer(p.stdout,np.float32).copy()
	def trim(a,sr):
		e=np.sqrt(np.convolve(a**2,np.ones(sr//50)/(sr//50),'same')); on=np.flatnonzero(e>max(.004,.04*e.max()))
		return a[max(0,on[0]-sr//20):on[-1]+sr//8] if len(on) else a
	res=json.load(open('%s/%s.json'%(OUT,WHO))) if os.path.exists('%s/%s.json'%(OUT,WHO)) and not ONLY else {}
	for i,l in L.items():
		if l['who']!=WHO or not i.startswith('xo') or (ONLY and i not in ONLY) or i in res: continue
		t1=time.time(); text=l['text']; said=text
		for x,y in SAY: said=re.sub(x,y,said)
		pr=[r for r in sorted(own,key=lambda r:(rank(l['mood'],r),rng.random())) if 2.6<r.secs<9.5 and '...' not in r.text][:max(TAKES,4)*2]; pr=pr[:TAKES+2]
		best=None; tried=[]
		for k in range(20,20+TAKES+len(CLEAR)) if AGAIN else range(TAKES):
			r=pr[(k+3)%len(pr)] if AGAIN else pr[k%len(pr)]; ref=rec(r.id,24000); clear=AGAIN and k<20+len(CLEAR)
			g=S.GenerationConfig(); g.reference_audio=ref; g.reference_sample_rate=24000; g.reference_text=r.text; g.num_steps=5; g.speed=1.0; g.extra={'max_reference_audio_len':'10.0','seed':str(k*97+11),'temperature':'0.65'}
			try:
				if clear:
					v=CLEAR[k-20]; q,qs=kk.create(re.sub(r'\bRedge\b','Redge',said),voice=v,speed={'gary':.8,'buttons':.9,'nibs':1.15}.get(WHO,1.0),lang='en-gb' if v[0]=='b' else 'en-us')
					class O: samples=q; sample_rate=qs
					o=O
				else: o=tts.generate(said,g)
			except Exception as e: print('  !',i,e,flush=True); continue
			a=trim(np.array(o.samples,np.float32),o.sample_rate); sr=o.sample_rate
			if len(a)<sr*.25: continue
			f=f0(a,sr); want=F0[l['mood']]; ratio=float(np.clip(want/f,.77,1.3)) if f>0 else 1.0
			secs_=len(a)/sr; n=len(text.split()); pace=n/secs_; stretch=float(np.clip(PACE*(.8 if n<4 else 1)/pace,.85,1.18)) if pace>0 else 1.0
			af=[]
			if abs(np.log2(ratio))>.04: af.append('asetrate=%d,aresample=%d,atempo=%.4f'%(int(sr*ratio),sr,max(.5,1/ratio)))
			if abs(stretch-1)>.06: af.append('atempo=%.3f'%stretch)
			src=ff(a,sr,','.join(af+['aresample=16000']),16000)
			with torch.inference_mode():
				q=kc.get_features(torch.from_numpy(src)[None],vad_trigger_level=0); out=kc.match(q,POOL,POOL,topk=4,tgt_loudness_db=None).cpu().numpy().astype(np.float32)
			out=trim(out,16000); hd,_=recog(out); rt=right(text,hd); e=emb(out,16000); like=float(e@C); f2=high(out,16000)
			sc=-7*(1-min(1,rt))+2.2*like-1.0*(max(0,abs(np.log2(f2/want))-.2) if f2>0 else .6)-.5*max(0,abs(np.log2(max(.4,n/(len(out)/16000))/PACE))-.5)
			tried.append((round(sc,2),round(rt,2),round(like,2),round(f2),hd)); 
			sf.write('%s/%s_%d.wav'%(OUT,i,k),out,16000)
			if best is None or sc>best[0]: best=(sc,k,rt,like,f2,hd)
			if k>=(24 if AGAIN else 3) and best[2]>=.97 and best[3]>.5: break
		if best: res[i]=dict(take=best[1],score=best[0],right=best[2],like=best[3],f0=best[4],heard=best[5],tried=tried)
		json.dump(res,open('%s/%s%s%s.json'%(OUT,WHO,'_'+ONLY[0] if ONLY else '','_again' if AGAIN else ''),'w'),indent=1)
		b=res.get(i,{}); print(i,l['mood'],'%.0fs'%(time.time()-t1),'take',b.get('take'),'right %.2f like %.2f f0 %.0f/%.0f'%(b['right'],b['like'],b['f0'],F0[l['mood']]) if b else 'none','|',b.get('heard',''),flush=True)

def city(OUT, A, ONLY=[]):
	os.makedirs(OUT, exist_ok=True)
	key=lambda t: hashlib.md5(re.sub(r"[^a-z0-9]","",t.lower()).encode()).hexdigest()[:16]
	AF_MOODS={"angry":[.9,.86,"asetrate=22050*1.03,aresample=22050,atempo=0.971,volume=1.3"],"sad":[1.13,.6,"asetrate=22050*0.965,aresample=22050,atempo=1.036,volume=0.85"],"glad":[.95,.8,"asetrate=22050*1.035,aresample=22050,atempo=0.966"],"calm":[1.0,.72,""]}
	FX={'wmrd':"highpass=f=380,lowpass=f=2900,acrusher=bits=11:mix=0.2,aecho=0.8:0.5:18:0.15,volume=1.5",'dj':"highpass=f=320,lowpass=f=3300,acrusher=bits=10:mix=0.25,volume=1.4",'operator':"highpass=f=420,lowpass=f=3100,acrusher=bits=12:mix=0.12",'addie':""}
	from piper import PiperVoice,SynthesisConfig
	pv=PiperVoice.load(TOOLS+'piper/en-us-libritts-high.onnx')
	from kokoro_onnx import Kokoro
	kk=Kokoro(TOOLS+'kokoro/kokoro-v1.0.onnx',TOOLS+'kokoro/voices-v1.0.bin')
	mix=lambda a,b,w: kk.get_voice_style(a)*w+kk.get_voice_style(b)*(1-w)
	ST={'addie':(mix('af_sky','af_nova',.55),1.08),'operator':(mix('af_bella','bf_emma',.55),1.0)}
	SAY=[(r'\bWMRD\b','W M R D'),(r'\bWMRD\'s\b',"W M R D's")]
	norm=lambda t: re.findall(r"[a-z0-9]+",t.lower().replace("'",'').replace('-',' '))
	def right(t,h): return difflib.SequenceMatcher(None,''.join(norm(t)),''.join(norm(h)),autojunk=False).ratio()
	rep={}
	for i,l in L.items():
		w=l['who']
		if not i.startswith('xo') or w not in FX or (ONLY and i not in ONLY): continue
		src=A+{'wmrd':'wmrd','dj':'radio'}.get(w,'-')+'/'+key(l['text'])+'.ogg'
		if os.path.exists(src):
			a,sr=sf.read(src,dtype='float32'); a=a if a.ndim==1 else a.mean(1); x=run('anull',a,sr,32000); how='Ashfall'
		else:
			t=l['text']
			for p,q in SAY: t=re.sub(p,q,t)
			best=None
			for k in range(14 if ONLY else 5):
				if w in ('wmrd','dj'):
					m=AF_MOODS['glad' if l['mood'] in ('glad',) else ('sad' if l['mood']=='quiet' else 'calm')]; buf=io.BytesIO()
					with wave.open(buf,'wb') as f: pv.synthesize_wav(re.sub(r'\bOkafor\b','Oh Kahfor',l['text']),f,syn_config=SynthesisConfig(speaker_id=288 if w=='wmrd' else 380,length_scale=(.92 if w=='wmrd' else .9)*m[0]*(.95 if l['mood']=='bright' else 1)*(1+.03*(k%5)),noise_scale=m[1],noise_w_scale=.85 if k<5 else .5))
					a,sr=sf.read(io.BytesIO(buf.getvalue()),dtype='float32'); af=[m[2]]
				else:
					st,sp=ST[w]; sp*={'sad':.9,'quiet':.92,'wonder':.98,'sleepy':.78}.get(l['mood'],1.0)*(1+.02*(k-1)); a,sr=kk.create(t,voice=st,speed=sp,lang='en-us'); a=np.asarray(a,np.float32); af=[{'sleepy':'volume=0.8'}.get(l['mood'],'')]
				x=run(','.join([f for f in af if f] or ['anull']),a,sr,32000)
				hd,_=recog(run('anull',x,32000,16000)); r=right(l['text'],hd); 
				if best is None or r>best[0]+.01: best=(r,x,hd,k)
				if r>.97: break
			x=run(FX[w] or 'anull',best[1],32000,32000); how='%.2f take %d %s'%(best[0],best[3],best[2] if best[0]<.97 else '')
		sf.write('%s/%s.wav'%(OUT,i),x,32000); rep[i]=how; print(i,w,'%.1fs'%(len(x)/32000),how,flush=True)

def mix(TK, ONLY=[]):
	CT=TK; OUT=32000
	pick={}
	for f in glob.glob(TK+'/*.json'):
		for i,r in json.load(open(f)).items():
			if i not in pick or r['score']>pick[i]['score']: pick[i]=r
	MASTER="highpass=f=60,acompressor=threshold=-22dB:ratio=2:attack=8:release=160,loudnorm=I=-17:TP=-1.5:LRA=11"
	CHAIN={"ares":"equalizer=f=130:t=q:w=0.9:g=2.5","gary":"equalizer=f=95:t=q:w=1:g=3","reg":"equalizer=f=160:t=q:w=1:g=1.5"}
	LOUD={"shout":1.2,"hushed":.8,"whisper":.72,"quiet":.82,"awe":.85,"sleepy":.9,"tired":.88,"sharp":1.1,"sad":.86}
	band=lambda a,lo,hi,sr: sosfiltfilt(butter(6,[lo,hi],'band',fs=sr,output='sos'),a)
	_top={}
	def top_of(w):
		"""How much of this one's voice is up where the conversion can't reach, against what's just under it."""
		if w not in _top:
			r=[]
			for i,l in L.items():
				if l['who']==w and not i.startswith('xo') and len(r)<14 and os.path.exists(GAME+'voice/%s.ogg'%i):
					a,sr=sf.read(GAME+'voice/%s.ogg'%i,dtype='float32'); r.append(np.sqrt((band(a,7800,12500,sr)**2).mean())/np.sqrt((band(a,4000,7600,sr)**2).mean()+1e-12))
			_top[w]=float(np.median(r))
		return _top[w]
	def lift(a16,w):
		"""16,000 a second up to 32,000, with the top put back: the band below it, moved up, following it."""
		a=resample_poly(a16,2,1).astype(np.float64); t=np.arange(len(a))/OUT; b=band(a,3900,7600,OUT); up=np.real(hilbert(b)*np.exp(2j*np.pi*3900*t)); up=band(up,7700,13500,OUT)
		k=top_of(w)*np.sqrt((b**2).mean())/(np.sqrt((band(up,7800,12500,OUT)**2).mean())+1e-12); return (a+up*min(k,3.0)).astype(np.float32)
	# ---- lips ------------------------------------------------------------------------------------------------------------------
	SHAPES=dict([("TH","T"),("SH","S"),("CH","S"),("PH","F"),("CK","K"),("NG","K"),("OO","W"),("OU","A"),("OW","O"),("EE","I"),("EA","I"),("AI","E"),("AY","E"),("AW","O"),("ER","R"),("IR","R"),("UR","R"),("QU","W"),("WH","W")])
	ONE=dict(zip("ABCDEFGHIJKLMNOPQRSTUVWXYZ","AMKTEFK-ASKLMTOMKRSTAFWSIS"))
	def letters(text): return re.sub(r"[^A-Z ]","",text.upper().replace("-"," ").replace("'","")).split()
	def align(a32,text):
		"""[(word,start,end,[(letter,start)])]: the letters heard, matched to the ones written, and the rest spread between them."""
		a16=resample_poly(a32,1,2).astype(np.float32); heard,tk=recog(a16); secs=len(a32)/OUT
		e=np.sqrt(np.convolve(a32**2,np.ones(640)/640,'same')); on=np.flatnonzero(e>max(.006,.07*e.max())); s0,s1=on[0]/OUT,on[-1]/OUT
		H=[]
		for n,(t,s) in enumerate(tk):
			c=[x for x in t.upper() if x.isalpha()]; e_=tk[n+1][1] if n+1<len(tk) else s1; e_=min(e_,s+.09*max(1,len(c))+.08)
			for j,x in enumerate(c): H.append((x,s+(e_-s)*j/max(1,len(c))))
		ws=letters(text); T=''.join(ws); tm=[None]*len(T)
		for b in difflib.SequenceMatcher(None,T,''.join(x for x,_ in H),autojunk=False).get_matching_blocks():
			if b.size>=2 or len(T)<6:
				for k in range(b.size): tm[b.a+k]=H[b.b+k][1]
		known=[(-1,max(0,s0))]+[(k,t) for k,t in enumerate(tm) if t is not None]+[(len(T),s1)]
		xs=[k for k,_ in known]; ys=np.maximum.accumulate([t for _,t in known]); full=np.interp(np.arange(len(T)+1),xs,ys); out=[]; p=0
		for w in ws:
			st=full[p]; en=min(full[p+len(w)],full[p+len(w)-1]+.16); out.append((w,st,max(en,st+.05),[(c,full[p+j]) for j,c in enumerate(w)])); p+=len(w)
		return out,heard
	def mouth(al,secs,mood):
		ev=[]
		for w,s,e,ls in al:
			i=0
			while i<len(ls):
				sh=SHAPES.get("".join(c for c,_ in ls[i:i+2]))
				if sh: ev.append((ls[i][1],sh)); i+=2; continue
				c=ls[i][0]
				if c=="E" and i==len(ls)-1 and len(ls)>2: i+=1; continue
				if c in ONE and ONE[c]!="-": ev.append((ls[i][1],ONE[c]))
				i+=1
			ev.append((e+.02,"-"))
		ev.sort(key=lambda x:x[0]); s=mood[0]; out=[]; t0=0.; cur="-"
		for t,sh in ev+[(secs,"-")]:
			t=max(t0,t-.04)
			if t>t0: out.append([cur,t-t0]); t0=t
			cur=sh
		carry=0.
		for sh,d in out:
			cs=d*100+carry; k=int(round(cs)); carry=cs-k
			while k>0: st=min(k,90); s+=sh+chr(35+st); k-=st
		return s
	def squeeze(a,sr,most=.75):
		"""No hole in the middle longer than a breath, and a little air at each end."""
		e=np.sqrt(np.convolve(a**2,np.ones(sr//50)/(sr//50),'same')); q=e>max(.004,.03*e.max()); on=np.flatnonzero(q); a=a[max(0,on[0]-sr//25):on[-1]+sr//7].copy(); q=q[max(0,on[0]-sr//25):on[-1]+sr//7]; out=[]; i=0; m=int(most*sr)
		while i<len(a):
			j=i
			while j<len(a) and q[j]==q[i]: j+=1
			if not q[i] and j-i>m: h=m//2; out+=[a[i:i+h],a[j-h:j]]
			else: out.append(a[i:j])
			i=j
		a=np.concatenate(out); n=sr//100; a[:n]*=np.linspace(0,1,n); a[-n:]*=np.linspace(1,0,n); return a
	mp=GAME+'voice/mouths.json'; M=json.load(open(mp)); n=0; bad=[]
	for i,l in L.items():
		if not i.startswith('xo') or (ONLY and i not in ONLY): continue
		w=l['who']
		if i in pick: a,sr=sf.read('%s/%s_%d.wav'%(TK,i,pick[i]['take']),dtype='float32'); x=lift(squeeze(a,sr,1.0 if w=='gary' else .75),w); af=CHAIN.get(w,'')
		elif os.path.exists('%s/%s.wav'%(CT,i)): a,sr=sf.read('%s/%s.wav'%(CT,i),dtype='float32'); x=squeeze(a,sr); af=''
		else: bad.append(i); continue
		d=LOUD.get(l['mood'],1.0); x=run(','.join(f for f in (af,MASTER,'volume=%.2f'%d) if f),x,OUT,OUT)
		e=np.sqrt(np.convolve(x**2,np.ones(1600)/1600,'same')); on=e>max(.004,.12*e.max()); g=-16.8+20*np.log10(d)-20*np.log10(np.sqrt((x[on]**2).mean())+1e-9)
		if abs(g)>1: x*=10**(np.clip(g,-4,7)/20); m=.84; big=np.abs(x)>m; x[big]=np.sign(x[big])*(m+(1-m)*.8*np.tanh((np.abs(x[big])-m)/(1-m)))
		pk=np.abs(x).max(); x*=min(1.0,.88/pk); lead={'gary':.35}.get(w,.04); x=np.concatenate([np.zeros(int(OUT*lead),np.float32),x])
		p=subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(OUT),'-ac','1','-i','pipe:0','-c:a','libvorbis','-q:a','5',GAME+'voice/%s.ogg'%i],input=x.astype(np.float32).tobytes()); assert p.returncode==0
		al,heard=align(x,l['text']); M[i]=mouth(al,len(x)/OUT,l['mood']); n+=1
	json.dump({k:M[k] for k in L if k in M},open(mp,'w'),indent=0,ensure_ascii=False)
	print('finished',n,'missing',bad)

if __name__ == "__main__":
	ids = lambda n: sys.argv[n].split(",") if len(sys.argv) > n else []
	if WHAT == "crew": crew(sys.argv[2], sys.argv[4], int(sys.argv[5]) if len(sys.argv) > 5 else 9, ids(6), "again" in sys.argv[7:])
	elif WHAT == "city": city(sys.argv[3], sys.argv[4] + "/", ids(5))
	elif WHAT == "mix": mix(sys.argv[3], ids(4))
	else: print(__doc__)
