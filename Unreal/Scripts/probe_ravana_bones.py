import unreal as ue

library = ue.EditorAssetLibrary
mesh = library.load_asset("/Game/Fighters/Ravana/Ravana/SkeletalMeshes/Ravana")
sk = mesh.get_editor_property("skeleton")
tree = sk.get_editor_property("bone_tree")
print("root bone_tree type:", type(tree), "len:", len(tree) if tree else 0)

def props(node):
    try:
        d = node.__dict__
    except Exception:
        d = {}
    return d

if tree:
    n0 = tree[0]
    print("node0 type:", type(n0))
    print("node0 dir:", [a for a in dir(n0) if not a.startswith("_")])
    for attr in ("bone_name", "name", "BoneName", "children"):
        try:
            print("  get_editor_property(%s):" % attr, n0.get_editor_property(attr))
        except Exception as e:
            print("  get_editor_property(%s) error:" % attr, e)
        try:
            print("  attr %s:" % attr, getattr(n0, attr))
        except Exception as e:
            print("  attr %s error:" % attr, e)

# Collect names by trying multiple property names
NAME_ATTRS = ["bone_name", "name", "BoneName", "bone"]
def get_name(node):
    for a in NAME_ATTRS:
        try:
            v = node.get_editor_property(a)
            if v:
                return str(v)
        except Exception:
            pass
        try:
            v = getattr(node, a)
            if v:
                return str(v)
        except Exception:
            pass
    return ""

def walk(nodes, depth=0, out=None):
    if out is None:
        out = []
    for n in nodes or []:
        nm = get_name(n)
        out.append(("  " * depth) + nm)
        try:
            kids = n.get_editor_property("children")
        except Exception:
            try:
                kids = getattr(n, "children")
            except Exception:
                kids = []
        walk(kids, depth + 1, out)
    return out

allnames = walk(tree)
print("TOTAL NODES:", len(allnames))
print("--- non-empty named nodes ---")
named = [x for x in allnames if x.strip()]
print("named count:", len(named))
for x in named:
    if any(k in x.lower() for k in ("head", "crown", "tenhead", "fan", "ravana_head")):
        print("HIT:", x)
print("--- last 15 ---")
for x in named[-15:]:
    print(x)
