"""Focused provenance, packaged-file and decoded-signal checks; never plays audio."""
from pathlib import Path
import array,hashlib,json,math,re,subprocess,sys
ROOT=Path(__file__).resolve().parents[1]
recipe=json.loads((ROOT/'tools/audio/v140_recorded_recipe.json').read_text(encoding='utf-8'))
manifest=json.loads((ROOT/'assets/sfx/curated/manifest.json').read_text(encoding='utf-8'))
catalog=(ROOT/'assets/sfx/curated/catalog.gd').read_text(encoding='utf-8')
ffmpeg=str(Path(sys.argv[1]).resolve())
rows=[];checks=0;seen=set()
def expect(ok,message):
 global checks
 checks+=1
 if not ok:raise AssertionError(message)
for event,variants in recipe['events'].items():
 entries=[r for r in manifest if r['event']==event]
 expect(len(entries)==len(variants),'all recorded variants in manifest: '+event)
 match=re.search(r'&"'+event+r'": (\[[^\n]+\])',catalog)
 paths=json.loads(match[1])
 expect(len(paths)==len(variants),'only recorded variants in runtime catalog: '+event)
 for idx,(entry,variant) in enumerate(zip(entries,variants),1):
  path=ROOT/paths[idx-1].removeprefix('res://')
  expect(path.name==f'{event}_{idx:02d}.ogg','matching runtime variant')
  expect(entry['source_kind']=='recorded_foley' and entry['license']=='CC0-1.0','recording license')
  digest=hashlib.sha256(path.read_bytes()).hexdigest()
  expect(digest==entry['sha256'] and digest not in seen,'valid unique output hash')
  seen.add(digest)
  for layer,plan in zip(entry['layers'],variant['layers']):
   source=recipe['sources'][plan['source']]
   expect(layer['sha256']==source['sha256'] and layer['url']==source['url'],'source hash and page retained')
   expect(layer['download_url'].startswith('https://cdn.freesound.org/previews/'),'public preview provenance')
   expect(layer['trim_start']==plan['start'] and layer['length']==plan['length'],'exact cuts retained')
  raw=subprocess.check_output([ffmpeg,'-v','error','-i',str(path),'-ac','1','-ar','24000','-f','f32le','-'])
  values=array.array('f');values.frombytes(raw)
  peak=max(abs(v) for v in values);rms=math.sqrt(sum(v*v for v in values)/len(values))
  # FFmpeg removes ~11 ms of Vorbis codec padding; Godot header length is
  # independently checked by sfx_assets_test. Compare within one codec frame.
  duration=len(values)/24000
  expect(.14<=duration<=.85 and abs(duration-entry['seconds'])<.025,'short bounded clip: '+path.name)
  expect(.001<rms and peak<.8,'non-silent without clipping')
  rows.append(dict(event=event,file=path.name,bytes=path.stat().st_size,seconds=len(values)/24000,peak=peak,rms_db=20*math.log10(rms)))
expect(sum(r['bytes'] for r in rows)<120000,'web audio size budget')
print('RECORDED_SFX_OK:',checks,'checks,',len(recipe['events']),'events,',len(rows),'clips,',sum(r['bytes'] for r in rows),'bytes')
if len(sys.argv)>2:Path(sys.argv[2]).write_text(json.dumps(rows,indent=2)+'\n',encoding='utf-8')
