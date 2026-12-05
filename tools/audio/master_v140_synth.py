"""Master the exact project-authored v1.4 fallback sounds as small curated OGGs.
First run export_v140_synth.gd with V140_SYNTH_OUT. No external samples; CC0-1.0.
"""
from pathlib import Path
import wave,array,math,sys,subprocess,hashlib,json
root=Path(__file__).resolve().parents[2]
source=Path(sys.argv[1]); ffmpeg=sys.argv[2]
manifest=root/'assets/sfx/curated/manifest.json'
rows=json.loads(manifest.read_text(encoding='utf-8'))
catalog=root/'assets/sfx/curated/catalog.gd';text=catalog.read_text(encoding='utf-8')
for event in (sys.argv[3:] or ['augment_snap', 'mobilize_call', 'stopwatch_hide', 'paper_unfold', 'cover_rip', 'trpg_slash', 'trpg_fireball', 'trpg_arrow', 'trpg_stealth', 'icecream_snap', 'rashomon_slam', 'rashomon_deflect', 'giga_drill_charge', 'giga_drill_rise', 'giga_drill_break']):
 if any(r.get('event')==event and r.get('source_kind')=='recorded_foley' for r in rows):
  print('Preserving recorded foley:',event)
  continue
 src=source/(event+'.wav')
 with wave.open(str(src),'rb') as w:
  assert w.getsampwidth()==2 and w.getnchannels()==1
  rate=w.getframerate(); samples=array.array('h',w.readframes(w.getnframes()))
 values=[x/32768 for x in samples];rms=math.sqrt(sum(x*x for x in values)/len(values));peak=max(abs(x) for x in values)
 gain=min(10**(-23/20)/rms,.55/peak)
 out=root/'assets/sfx/curated'/f'{event}_01.ogg'
 subprocess.run([ffmpeg,'-v','error','-y','-i',str(src),'-af',f'apad=whole_dur=0.16,volume={gain},afade=t=out:st={max(0,len(values)/rate-.012)}:d=0.012','-ac','1','-ar','24000','-c:a','libvorbis','-q:a','1',str(out)],check=True)
 rows=[r for r in rows if r.get('file')!=out.name]
 rows.append(dict(event=event,file=out.name,source='project synthesis: scenes/sfx.gd SYNTH, exported by tools/audio/export_v140_synth.gd',author='TRG project original synthesis',license='CC0-1.0',source_sha256=hashlib.sha256(src.read_bytes()).hexdigest(),sha256=hashlib.sha256(out.read_bytes()).hexdigest(),seconds=max(.16,len(values)/rate),sample_rate=24000,channels=1,quality=1,target_rms_db=-23,peak_ceiling=.55))
 entry='\t&"'+event+'": ["res://assets/sfx/curated/'+out.name+'"],'
 if f'&"{event}":' not in text:text=text.rstrip().removesuffix('}')+entry+'\n}\n'
 print(out.name,out.stat().st_size,'bytes',round(len(values)/rate,3),'s')
manifest.write_text(json.dumps(rows,ensure_ascii=False,indent=2)+'\n',encoding='utf-8');catalog.write_text(text,encoding='utf-8')
