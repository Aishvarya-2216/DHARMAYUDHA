"""Catalog locally installed game assets without loading packs into memory."""
import unreal as u, json, collections
from pathlib import Path
root=Path(u.Paths.convert_relative_path_to_full(u.Paths.project_dir()))/'Build'
registry=u.AssetRegistryHelpers.get_asset_registry()
registry.search_all_assets(True)
opts=u.AssetRegistryDependencyOptions(include_hard_package_references=True,include_soft_package_references=True)
packs=collections.defaultdict(lambda:collections.defaultdict(list))
deps={}
for a in registry.get_assets_by_path('/Game',recursive=True):
    p=str(a.package_name)
    key=p.split('/')[2]
    kind=str(a.asset_class_path.asset_name)
    packs[key][kind].append(p)
    if kind in ('AnimSequence','AnimMontage','NiagaraSystem','SkeletalMesh','IKRigDefinition','IKRetargeter'):
        deps[p]=[str(x) for x in registry.get_dependencies(a.package_name,opts) or []]
(root/'Library.json').write_text(json.dumps(packs))
(root/'LibraryDeps.json').write_text(json.dumps(deps))
print('Catalogued',len(packs),len(deps))
