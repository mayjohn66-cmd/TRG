"""Original short achievement chime, reproducible PCM -> mono 24 kHz Vorbis.
All oscillators/envelopes authored for TRG; no external recordings. CC0-1.0.
Usage: python tools/audio/build_achievement_chime.py path/to/ffmpeg.exe
"""
from pathlib import Path
import math, array, subprocess, hashlib, json, sys
root=Path(__file__).resolve().parents[2]
rate=24000
samples=[]
for i in range(int(rate*.78)):
    t=i/rate
    v=0.0
    for start,freq,amp in [(0,659.255,.63),(.11,830.609,.55),(.22,1108.731,.48)]:
        age=t-start
        if age>=0:
            envelope=min(age/.006,1)*math.exp(-age*9.0)
            v+=amp*envelope*(math.sin(math.tau*freq*age)+.16*math.sin(math.tau*freq*2.76*age)*math.exp(-age*14))
    v*=min(max((.78-t)/.07,0),1)
    samples.append(v)
rms=math.sqrt(sum(x*x for x in samples)/len(samples))
gain=min(10**(-23/20)/rms,.42/max(abs(x) for x in samples))
pcm=array.array('f',(v*gain for v in samples)).tobytes()
out=root/'assets/sfx/curated/achievement_unlock_01.ogg'
subprocess.run([sys.argv[1],'-v','error','-y','-f','f32le','-ar',str(rate),'-ac','1','-i','-','-c:a','libvorbis','-q:a','1',str(out)],input=pcm,check=True)
manifest=root/'assets/sfx/curated/manifest.json'
rows=json.loads(manifest.read_text(encoding='utf-8'))
rows=[r for r in rows if r.get('file')!=out.name]
rows.append(dict(event='achievement_unlock',file=out.name,source='procedural:tools/audio/build_achievement_chime.py',author='TRG project original synthesis',license='CC0-1.0',source_sha256=hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),sha256=hashlib.sha256(out.read_bytes()).hexdigest(),seconds=.78,sample_rate=rate,channels=1,quality=1,target_rms_db=-23,peak_ceiling=.42))
manifest.write_text(json.dumps(rows,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
print(f'{out.name}: {out.stat().st_size} bytes, .78s mono 24kHz')
