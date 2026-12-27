"""Build a portable A/B viewer using original Shipping screenshots, unchanged."""
from pathlib import Path
import argparse,shutil,struct,json
parser=argparse.ArgumentParser()
parser.add_argument("previous",type=Path)
parser.add_argument("current",type=Path)
parser.add_argument("output",type=Path)
args=parser.parse_args()
args.output.mkdir(parents=True,exist_ok=True)
labels={'WideLanka':'Lanka courtyard','RamaBrahmastra':'Solar charge','BrahmastraRelease':'Projectile wake','RavanaUltimate':'Crimson seal','NightfallSlash':'Nightfall','PunchImpact':'Close combat'}
for name in labels:
    for tag,folder in [('before',args.previous),('after',args.current)]:
        source=folder/(name+'.png')
        with source.open('rb') as f:
            if struct.unpack('>II',f.read(24)[16:])!=(1920,1080):raise ValueError(source)
        shutil.copyfile(source,args.output/(name+'-'+tag+'.png'))
page="""<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Lanka | Lighting study</title>
<style>
body{margin:0;background:#101115;color:#e7dbc7;font:16px system-ui}main{max-width:1440px;margin:auto;padding:2vw}
h1{font:normal clamp(26px,4vw,54px) Georgia;margin:12px 0}small{letter-spacing:3px;color:#eca967}
nav,footer{display:flex;gap:10px;flex-wrap:wrap;align-items:center;margin:15px 0}
button,a{background:transparent;border:1px solid #665b50;color:#eee1ce;text-decoration:none;border-radius:4px;padding:8px 14px;font:inherit;cursor:pointer}
button[aria-pressed=true]{color:#231912;background:#f4c891}
figure{position:relative;margin:0;aspect-ratio:16/9;overflow:hidden;--cut:35%}img{position:absolute;width:100%}
#old{clip-path:inset(0 calc(100% - var(--cut)) 0 0)}
i{position:absolute;top:0;bottom:0;width:2px;background:#ffe7be;left:var(--cut)}
input{flex:1;accent-color:#f9bc7b;cursor:ew-resize}p{color:#beb5ae}
</style>
<main><small>DHARMAYUDHA &nbsp; / &nbsp; SHIPPING · 1080P</small><h1>Lanka lighting study</h1>
<nav></nav><figure><img id="fresh" alt="Current scene"><img id="old" alt="Previous scene"><i></i></figure>
<footer><a id="prev">Before</a><input type="range" aria-label="Before and after split" value="35"><a id="next">After</a></footer>
<p>Move the slider to compare. Open either image at full resolution with Before or After. Captured in the game using scripted poses. Fire, particles and idle poses can differ between frames.</p></main>
<script>
const labels=LABELS, q=s=>document.querySelector(s);
function select(key){
 q('#old').src=q('#prev').href=key+'-before.png';
 q('#fresh').src=q('#next').href=key+'-after.png';
 for(const b of document.querySelectorAll('button'))b.setAttribute('aria-pressed',b.value===key);
}
for(const [key,title] of Object.entries(labels)){
 const b=document.createElement('button');b.textContent=title;b.value=key;b.onclick=()=>select(key);q('nav').append(b);
}
q('input').oninput=e=>q('figure').style.setProperty('--cut',e.target.value+'%');
select(Object.keys(labels)[0]);
</script></html>"""
(args.output/'index.html').write_text(page.replace('LABELS',json.dumps(labels)),encoding='utf8')
