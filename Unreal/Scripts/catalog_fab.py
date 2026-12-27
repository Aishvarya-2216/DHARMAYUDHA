"""Build an inventory from the local Fab cache and the UE asset registry. No raw content leaves disk."""
from pathlib import Path
import collections, json, os, re
p=Path(__file__).resolve().parents[1]
cache=Path(os.environ['LOCALAPPDATA'])/'com.epicgames.eglv2/FabLibrary'
catalog=json.loads((p/'Build/Library.json').read_text())
deps=json.loads((p/'Build/LibraryDeps.json').read_text())
rows=[]
for folder in sorted(cache.iterdir()):
    if not folder.is_dir():continue
    count=collections.Counter(x.suffix.lower() for x in folder.rglob('*') if x.is_file())
    rows.append((re.sub('-[a-f0-9]{8}$','',folder.name),dict(count)))
(p/'Build/FabFormats.json').write_text(json.dumps(rows,indent=2))
body=['# Local resource integration manifest','',f'Found {len(rows)} Fab products. Counts below come from the project asset registry. The full file inventory, asset paths and package dependency lists remain in Build/FabFormats.json, Library.json and LibraryDeps.json.','',
'| Project folder | Sequences | Montages | Skeletons | Niagara | Static meshes | Distinct package references |','|---|---:|---:|---:|---:|---:|---:|']
for k,v in sorted(catalog.items()):
    if k.startswith('__'):continue
    counts=[len(v.get(x,[])) for x in ('AnimSequence','AnimMontage','Skeleton','NiagaraSystem','StaticMesh')]
    unique={d for group in v.values() for name in group for d in deps.get(name,[])}
    body.append('| '+' | '.join(map(str,[k,*counts,len(unique)]))+' |')
body+=['','## Cache inventory','','| Product | Files |','|---|---:|']
for name,count in rows:body.append(f'| {name} | {sum(count.values())} |')
(p/'ResourceInventory.md').write_text('\n'.join(body)+'\n',encoding='utf-8')
