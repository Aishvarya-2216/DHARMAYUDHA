"""List texture parameters on Rama material instances."""
import unreal as ue

library = ue.EditorAssetLibrary
for path in [
    "/Game/Fighters/Rama/Rama/Materials/Rama_Physically_Based_Surface",
    "/Game/Fighters/Rama/Rama/Materials/blinn1",
    "/Game/Fighters/Rama/Rama/Materials/blinn2",
]:
    mi = library.load_asset(path)
    print("=== %s ===" % path)
    print("  class:", mi.get_class().get_name())
    try:
        params = mi.get_editor_property("TextureParameterValues")
        for p in params:
            name = p.get_editor_property("ParameterName")
            tex = p.get_editor_property("TextureValue")
            print("  texparam %s -> %s" % (name, tex.get_path_name() if tex is not None else "None"))
    except Exception as e:
        print("  TextureParameterValues error:", e)
    try:
        sm = mi.get_editor_property("ScalarParameterValues")
        for p in sm:
            print("  scalar %s = %s" % (p.get_editor_property("ParameterName"), p.get_editor_property("Value")))
    except Exception as e:
        print("  scalar error:", e)
