"""Local Shipping gallery. Original captures remain untouched."""
from pathlib import Path
import csv,json,re,sys,shutil,zipfile,subprocess
root=Path(__file__).resolve().parents[1]/'Build'
dest=root/'FighterEvidence/DivineDuel'
dest.mkdir(exist_ok=True)
text=Path(sys.argv[1]).read_text(encoding='utf-16')
times=sys.argv[sys.argv.index('--frames')+1:] if '--frames' in sys.argv else []
if times and len(times)!=6:
    raise SystemExit('Provide one timestamp in seconds for each of the six heroes or omit all timestamps.')
rows=[]
for i,(hero,rig,ability) in enumerate([
    ('Rama','Original Rama','Brahmastra'),('Ravana','Original Ravana',"Dashanana’s Wrath"),
    ('Hanuman','Sun Wukong','Pavan Putra Mahaprahar'),('Kumbhakarna','Steel','Pralaya Mahaprahar'),
    ('Lakshmana','Feng Mao','Aindrastra'),('Meghnad','Gideon','Nagapasha')]):
    def evidence(mode):
        matches=re.findall(mode+r'-Q2[\\/](\d{8}-\d{6}-\d{3}-hero'+str(i)+r')\b',text)
        return root/'FighterEvidence'/(mode+'-Q2')/matches[-1] if matches else None
    folder=evidence('Screens')
    if not folder or len(list(folder.glob('*.png')))!=18:continue
    item=dict(hero=hero,rig=rig,ability=ability)
    for label,shot in [('stance','WideLanka'),('charge','RamaBrahmastra'),('release','BrahmastraRelease')]:
        filename=hero+'-'+label+'.png'
        shutil.copyfile(folder/(shot+'.png'),dest/filename)
        item[label]=filename
    previous=root/'FighterEvidence/ParagonSix'/(['Greystone','Kwang','Wukong','Steel','FengMao','Gideon'][i]+'-stance.png')
    if previous.exists():
        shutil.copyfile(previous,dest/(hero+'-source.png'))
        item['source']=hero+'-source.png'
    measure=evidence('Measure')
    if measure and (measure/'DuelBenchmark.txt').exists():
        report=(measure/'DuelBenchmark.txt').read_text()
        matches=re.findall(r'cast=(\d+) hits=(\d+) shots=(\d+)',report)
        perf=dict(re.findall(r'(\w+)=([.\d]+)',report.splitlines()[-1]))
        peak=max(int(a['AdapterMiB']) for a in csv.DictReader((measure/'adapter.csv').open()))
        item['metrics']=dict(casts=len(matches),hits=sum(int(m[1]) for m in matches),peak=peak,**perf)
        print(hero,item['metrics']['casts'],item['metrics']['hits'],perf['mean_fps'],perf['p99_ms'],peak)
    video=evidence('Video')
    if video and (video/'Lanka.mp4').exists():
        item['video']='../Video-Q2/'+video.name+'/Lanka.mp4'
        if '--frames' in sys.argv:
            ff=next((root/'VideoTools/imageio_ffmpeg/binaries').glob('ffmpeg*.exe'))
            item['live']=hero+'-gameplay.png'
            frame=dest/item['live']
            frame.unlink(missing_ok=True)
            subprocess.run([ff,'-loglevel','error','-xerror','-ss',times[i] if times else '5.0','-i',video/'Lanka.mp4',
                            '-frames:v','1','-y',frame],check=True)
            if not frame.is_file():raise ValueError('No frame at requested time for '+hero)
    rows.append(item)
(dest/'results.json').write_text(json.dumps(rows,indent=2))
page="""<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>DHARMAYUDHA · Lanka</title><style>
body{background:#100f13;color:#f2e6d6;font:16px system-ui;margin:0}main{margin:auto;max-width:1440px;padding:2vw}
h1{font:normal 38px Georgia;margin:15px 0}h2{font:normal 24px Georgia;color:#e6b875;margin:14px 0}nav,header{display:flex;flex-wrap:wrap;gap:7px}
button,a{background:#211e23;color:#eee0cc;border:1px solid #534538;border-radius:3px;padding:10px 15px;cursor:pointer;font:inherit;text-decoration:none}
button[aria-pressed=true]{background:#efc58b;color:#241604}img,video{width:100%;display:block;margin:14px 0;aspect-ratio:16/9;background:#070608}
small{color:#d8a66c;letter-spacing:2px}p{line-height:1.55;color:#ccbfae}b{color:#f3c587}
</style><main><small>DHARMAYUDHA &nbsp; / &nbsp; LANKA</small><h1>Ramayana roster</h1><header></header><h2></h2><nav></nav><div id="media"></div><div id="numbers"></div>
<p>Shipping · 1920 × 1080 · Quality 2. Still frames use scripted poses. The silent videos show repeated Special inputs in training. Frame times come from a separate capped run. Memory is the highest sampled GPU-wide value.</p></main>
<script>
const rows=DATA, q=s=>document.querySelector(s);
function button(target,title,fn){const b=document.createElement('button');b.textContent=title;b.onclick=()=>{for(const other of target.children)other.setAttribute('aria-pressed',other===b);fn()};target.append(b);return b}
for(const r of rows) button(q('header'),r.hero,()=>{
 q('h2').textContent=r.ability+'  /  '+r.rig;
 q('nav').replaceChildren();
 for(const [key,title] of Object.entries({source:'Earlier preview',stance:'New equipment',charge:'Charge',release:'Release',live:'Training frame',video:'Gameplay'})){
 if(!r[key])continue;const b=button(q('nav'),title,()=>{const v=document.createElement(key==='video'?'video':'img');v.src=r[key];v.controls=true;v.alt=r.hero+' '+title;q('#media').replaceChildren(v);if(key==='video')v.play()});if(key==='stance')b.click()}
 const m=r.metrics;q('#numbers').textContent=m?[m.casts+' casts',m.hits+' hits',m.mean_fps+' FPS average',m.p99_ms+' ms P99',m.max_ms+' ms worst',m.peak+' MiB peak'].join('   ·   '):'';
});q('header').firstChild?.click();
</script></html>"""
(dest/'index.html').write_text(page.replace('DATA',json.dumps(rows)),encoding='utf8')
if len(rows)==6:
    with zipfile.ZipFile(dest/'SixFighters.zip','w') as z:
        for row in rows:
            for k in ['stance','charge','release']:z.write(dest/row[k],row[k])
    if all('live' in row for row in rows):
        with zipfile.ZipFile(dest/'GameplayFrames.zip','w') as z:
            for row in rows:z.write(dest/row['live'],row['live'])
