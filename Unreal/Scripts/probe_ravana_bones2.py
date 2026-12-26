import unreal as ue

library = ue.EditorAssetLibrary
mesh = library.load_asset("/Game/Fighters/Ravana/Ravana/SkeletalMeshes/Ravana")
sk = mesh.get_editor_property("skeleton")
tree = sk.get_editor_property("bone_tree")
print("bone_tree len:", len(tree))

def names_of(nodes):
    out = []
    for n in nodes or []:
        d = n.to_dict() if hasattr(n, "to_dict") else {}
        nm = d.get("Name") or d.get("name") or ""
        out.append(str(nm))
        kids = d.get("Children") or d.get("children") or []
        out.extend(names_of(kids))
    return out

allnames = names_of(tree)
print("TOTAL:", len(allnames))
named = [x for x in allnames if x.strip()]
print("NAMED:", len(named))
print("--- HEAD/CROWN/RAVANA_HEAK hits ---")
for x in named:
    if any(k in x.lower() for k in ("head", "crown", "tenhead", "fan", "ravana")):
        print("HIT:", x)
print("--- sample first 20 ---")
for x in named[:20]:
    print(x)
print("--- sample last 20 ---")
for x in named[-20:]:
    print(x)
