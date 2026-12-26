import unreal as ue

library = ue.EditorAssetLibrary
path = "/Game/Fighters/Ravana/Ravana/SkeletalMeshes/Ravana"
mesh = library.load_asset(path)
print("MESH:", path, "class:", mesh.get_class().get_name() if mesh else None)
sk = mesh.get_editor_property("skeleton")
print("SKELETON:", sk.get_path_name() if sk else None)
if sk is None:
    raise SystemExit(1)

# try common bone enumeration
names = None
for meth in ("get_bone_names", "get_editor_property"):
    pass
try:
    names = sk.get_bone_names()
    print("get_bone_names count:", len(names))
except Exception as e:
    print("get_bone_names failed:", e)
    names = None

if names is None:
    tree = sk.get_editor_property("bone_tree")
    def walk(nodes, depth=0):
        out = []
        for n in nodes or []:
            try:
                nm = n.get_editor_property("bone_name")
            except Exception:
                nm = str(n)
            out.append("  " * depth + str(nm))
            try:
                kids = n.get_editor_property("children")
            except Exception:
                kids = []
            out.extend(walk(kids, depth + 1))
        return out
    names = walk(tree)
    print("bone_tree count:", len(names))

print("TOTAL BONES:", len(names))
print("--- HEAD/CROWN/HEADBONE related ---")
hits = [b for b in names if any(k in b.lower() for k in ("head", "crown", "tenhead", "fan", "jaw", "snout", "face"))]
for b in hits:
    print("   ", b)
print("--- last 25 bones ---")
for b in names[-25:]:
    print("   ", b)
