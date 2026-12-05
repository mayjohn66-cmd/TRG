"""Master licensed recorded foley, preserving source provenance and scene timing.

python master_v140_recorded.py <source cache folder> <ffmpeg> [--download]
Source downloads are public HQ previews. No account, original-download login or
access restriction is bypassed. Cache MP3s stay outside the runtime repository.
"""
from pathlib import Path
import array,hashlib,json,math,re,subprocess,sys,urllib.request
ROOT=Path(__file__).resolve().parents[2]
RATE=24000
def digest(data): return hashlib.sha256(data).hexdigest()
def main():
 cache=Path(sys.argv[1]);cache.mkdir(parents=True,exist_ok=True)
 ffmpeg=str(Path(sys.argv[2]).resolve())
 recipe=json.loads(Path(__file__).with_name('v140_recorded_recipe.json').read_text(encoding='utf-8'))
 decoded={}
 for name,source in recipe['sources'].items():
  path=cache/(name+'.mp3')
  if not path.exists() and '--download' in sys.argv[3:]:
   req=urllib.request.Request(source['download_url'],headers={'User-Agent':'Mozilla/5.0'})
   path.write_bytes(urllib.request.urlopen(req,timeout=60).read())
  data=path.read_bytes()
  if digest(data)!=source['sha256']:raise ValueError('Source hash mismatch: '+name)
  samples=array.array('f')
  samples.frombytes(subprocess.check_output([ffmpeg,'-v','error','-i',str(path),'-ac','1','-ar',str(RATE),'-af','highpass=f=70,lowpass=f=9500','-f','f32le','-']))
  decoded[name]=samples
 out=ROOT/'assets/sfx/curated'
 manifest=out/'manifest.json'
 rows=json.loads(manifest.read_text(encoding='utf-8'))
 catalog=out/'catalog.gd';catalog_text=catalog.read_text(encoding='utf-8')
 report=[]
 for event,variants in recipe['events'].items():
  rows=[row for row in rows if row.get('event')!=event]
  paths=[]
  for index,variant in enumerate(variants,1):
   seconds=variant['seconds'];mix=[0.0]*round(seconds*RATE)
   sources=[]
   for layer in variant['layers']:
    original=decoded[layer['source']]
    length=round(layer['length']*RATE);start=round(layer['start']*RATE)
    offset=round(layer.get('offset',0)*RATE);speed=layer.get('speed',1.0)
    samples=[]
    for i in range(length):
     pos=start+i*speed;left=int(pos);alpha=pos-left
     if left+1>=len(original):break
     sample=original[left]*(1-alpha)+original[left+1]*alpha
     fade=min(1.0,i/(RATE*.002),(length-1-i)/(RATE*.015))
     samples.append(sample*max(0,fade)*layer.get('gain',1.0))
    for i,sample in enumerate(samples):
     if offset+i<len(mix):mix[offset+i]+=sample
    source=recipe['sources'][layer['source']]
    sources.append(dict(name=layer['source'],**source,trim_start=layer['start'],length=layer['length'],offset=layer.get('offset',0),speed=speed,gain=layer.get('gain',1.0)))
   rms=math.sqrt(sum(x*x for x in mix)/len(mix));peak=max(abs(x) for x in mix)
   if rms<1e-5:raise ValueError('Silent selection: '+event)
   gain=min(10**(variant.get('rms_db',-23)/20)/rms,.55/peak)
   fade=round(variant.get('fade_out',.03)*RATE)
   for i in range(fade):mix[-fade+i]*=(fade-1-i)/max(1,fade-1)
   pcm=array.array('f',(x*gain for x in mix))
   target=out/f'{event}_{index:02d}.ogg'
   subprocess.run([ffmpeg,'-v','error','-y','-f','f32le','-ar',str(RATE),'-ac','1','-i','-','-c:a','libvorbis','-q:a','2',str(target)],input=pcm.tobytes(),check=True)
   paths.append('res://assets/sfx/curated/'+target.name)
   row=dict(event=event,file=target.name,source_kind='recorded_foley',source='Freesound public HQ preview excerpts; see layers',author=' / '.join(dict.fromkeys(s['author'] for s in sources)),url=sources[0]['url'],license='CC0-1.0',layers=sources,sha256=digest(target.read_bytes()),seconds=seconds,sample_rate=RATE,channels=1,quality=2,filters='highpass=70Hz,lowpass=9500Hz; 2ms layer fade-in/15ms layer fade-out; final fade-out',normalization_gain=gain,target_rms_db=variant.get('rms_db',-23),peak_ceiling=.55,license_verified_on='2026-12-05')
   rows.append(row)
   report.append(dict(event=event,file=target.name,bytes=target.stat().st_size,seconds=seconds,sha256=row['sha256']))
   print(target.name,target.stat().st_size,'bytes',seconds,'seconds')
  replacement='\t&"'+event+'": '+json.dumps(paths)+','
  catalog_text,count=re.subn(r'\t&"'+re.escape(event)+r'": \[[^\n]+\],',replacement,catalog_text)
  assert count==1,event
 manifest.write_text(json.dumps(rows,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
 catalog.write_text(catalog_text,encoding='utf-8')
 (cache/'mastered-report.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')
 print('RECORDED_FOLEY',len(recipe['events']),'events',len(report),'clips',sum(x['bytes'] for x in report),'bytes')
if __name__=='__main__':main()
