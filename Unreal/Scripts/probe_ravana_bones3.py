import unreal as ue, json

library = ue.EditorAssetLibrary
mesh = library.load_asset("/Game/Fighters/Ravana/Ravana/SkeletalMeshes/Ravana")
sk = mesh.get_editor_property("skeleton")
tree = sk.get_editor_property("bone_tree")
n0 = tree[0]
d = n0.to_dict()
print("BONE NODE to_dict keys:", list(d.keys()))
print("BONE NODE to_dict:", json.dumps(d, default=str)[:800])

def names_of(nodes):
    out = []
    for n in nodes or []:
        dd = n.to_dict() if hasattr(n, "to_dict") else {}
        nm = ""
        for k in ("Name", "name", "BoneName", "bone_name"):
            if k in dd and dd[k]:
                nm = str(dd[k]); break
        out.append(nm)
        kids = dd.get("Children") or dd.get("children") or []
        out.extend(names_of(kids))
    return out

allnames = names_of(tree)
named = [x for x in allnames if x.strip()]
print("TOTAL:", len(allnames), "NAMED:", len(named))
print("--- hits ---")
for x in named:
    if any(k in x.lower() for k in ("head", "crown", "tenhead", "fan", "ravana")):
        print("HIT:", x)
print("--- first 15 ---")
print("\n".join(named[:15]))
print("--- last 15 ---")
print("\n".join(named[-15:]))
