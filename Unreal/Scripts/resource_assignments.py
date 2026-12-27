"""Read-only local inventory. Registry paths stay in Build, no asset migration."""
from collections import Counter
from pathlib import Path
import csv,json,os,re
project=Path(__file__).resolve().parents[1]
out=project/'Build'
out.mkdir(exist_ok=True)
cache=Path(os.environ['LOCALAPPDATA'])/'com.epicgames.eglv2/FabLibrary'
sources={
 'Rama': 'Greystone Sparrow', 'Lakshmana': 'FengMao Sparrow',
 'Hanuman':'SunWukong', 'Ravana':'Kwang Greystone',
 'Meghnad':'Sevarog Sparrow Gideon', 'Kumbhakarna':'Rampage Crunch Steel'}
tasks=[
 ('nightsky','Frame data, combos, buffer and hitbox evaluation'),
 ('motioncombatsystem','Targeting, transitions and warp targets'),
 ('unreal-melee','Melee weapons, defence and contact effects'),
 ('gaspals','Locomotion and transition samples'),
 ('katana|combatgameplay','Mechanics evaluation only, permissions pending'),
 ('tumourlove','Monolith editor automation'),
 ('animation sample','Pose Search locomotion reference'),
 ('lyra','Modular multiplayer reference'),
 ('agora|monolith environment|soul','Architecture and material detail candidates'),
 ('desert','Desert arena'),
 ('coastal','Lanka coastline'),
 ('forest|vegetation|grass|woodsorrel','Forest terrain and foliage'),
 ('blade|sword|frostheart','Weapon variants and attachment tests'),
 ('mountain|snow|ice cliff','Himalayan terrain'),
 ('torch','Brazier fire'),('flame|fire|explosion','Ultimate and destruction effects'),
 ('niagara|magic|spell','Divine projectiles and impacts'),
 ('temple|ruins|^source$','Lanka stonework and courtyard details'),
 ('khs','Architectural material studies'),('^dy$','Unreal resource staging'),
 ('dharmayudha','Production project, validation and local builds'),
 ('kilo','Workspace settings only')]
def allocation(name):
    alias=re.sub('[^a-z0-9]','',name.lower()).removeprefix('paragon')
    if alias=='wukong':alias='sunwukong'
    roles=[h for h,packs in sources.items() if alias in packs.lower().split()]
    if roles:return ', '.join(roles)+' / motion and effect candidates'
    for regex,task in tasks:
        if re.search(regex,name,re.I):return task
    if name.startswith('Paragon'):return 'Reserve animation and VFX library'
    return 'Review'
errors=[]
with (out/'ResourceTree.csv').open('w',newline='',encoding='utf-8-sig') as f:
    w=csv.writer(f)
    w.writerow(['source','folder','direct_files','types','notices'])
    summary=[]
    for label,base in [('Fab',cache),('Workspace',project.parents[1])]:
        for top in sorted(base.iterdir()):
            if not top.is_dir():continue
            count=0
            for folder,dirs,files in os.walk(top,onerror=lambda e:errors.append(str(e))):
                count+=len(files)
                notices=[n for n in files if re.search('licen[sc]e|terms|copying|copyright|notice',n,re.I)]
                w.writerow([label,Path(folder).relative_to(base),len(files),json.dumps(Counter(Path(n).suffix.lower() for n in files)),','.join(notices)])
            name=re.sub('-[a-f0-9]{8}$','',top.name)
            summary.append([label,name,count,allocation(name)])
(out/'ResourceScanErrors.txt').write_text('\n'.join(errors))
catalog=json.loads((out/'Library.json').read_text())
deps=json.loads((out/'LibraryDeps.json').read_text())
def table(name,header,rows):
    with (out/name).open('w',encoding='utf-8-sig',newline='') as f:
        writer=csv.writer(f)
        writer.writerow(header)
        writer.writerows(rows)
table('ResourceAssignments.csv',['source','product','files','candidate_use'],summary)
tags={'defence':'guard|block|defen|parry','dodge':'evade|dodge|roll|dash|sidestep',
      'reaction':'hitreact|hit_react|knock|stun|flinch|hurt|death','execution':'execut|finish|takedown',
      'attack':'attack|primary|melee|swing|strike|shoot|fire|combo','movement':'idle|locomo|walk|run|jog|turn|jump|land|strafe|pivot|sprint',
      'ability':'ability|cast|spell|ultimat'}
clips=[]
fx=[]
for pack,types in sorted(catalog.items()):
    for kind in ['NiagaraSystem','ParticleSystem']:
        for path in types.get(kind,[]):fx.append([pack,kind,path,len(deps.get(path,[]))])
    if not pack.startswith('Paragon'):continue
    for kind in ['AnimSequence','AnimMontage']:
        for path in sorted(types.get(kind,[])):
            name=path.split('/')[-1]
            labels=[k for k,v in tags.items() if re.search(v,name,re.I)]
            skeletons=[d for d in deps.get(path,[]) if 'skeleton' in d.lower()]
            clips.append([pack,kind,'|'.join(labels) or 'review',name,path,'|'.join(skeletons),allocation(pack)])
table('MotionLibrary.csv',['pack','type','candidate_tags','name','package','skeleton_dependency','intended_use'],clips)
table('EffectsLibrary.csv',['pack','type','package','direct_dependencies'],fx)
print(len(summary),'roots,',len(clips),'motion assets,',len(fx),'effects,',len(errors),'errors')
print([row[1] for row in summary if row[-1]=='Review'])
