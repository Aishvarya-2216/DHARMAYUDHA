"""Debug: dump TextureParameterValues items multiple ways."""
import unreal as ue

library = ue.EditorAssetLibrary
mi = library.load_asset("/Game/Fighters/Rama/Rama/Materials/Rama_Physically_Based_Surface")
print("class:", mi.get_class().get_name())
vals = mi.get_editor_property("TextureParameterValues")
print("count:", len(vals) if vals else 0)
for i, p in enumerate(vals or []):
    print("--- item", i, "---")
    print("  type:", type(p))
    try:
        print("  str:", str(p))
    except Exception as e:
        print("  str error:", e)
    try:
        print("  repr:", repr(p))
    except Exception as e:
        print("  repr error:", e)
    try:
        print("  dir:", [a for a in dir(p) if not a.startswith("__")])
    except Exception as e:
        print("  dir error:", e)
    for attr in ("ParameterName", "TextureValue"):
        try:
            print("  get_editor_property(%s):" % attr, p.get_editor_property(attr))
        except Exception as e:
            print("  get_editor_property(%s) error: %s" % (attr, e))
        try:
            print("  direct %s:" % attr, getattr(p, attr))
        except Exception as e:
            print("  direct %s error: %s" % (attr, e))
