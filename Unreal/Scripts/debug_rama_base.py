"""Debug: list texture samples in Rama base materials."""
import unreal as ue

library = ue.EditorAssetLibrary
edit = ue.MaterialEditingLibrary

for path in [
    "/Game/Fighters/Rama/Rama/Materials/Rama_Physically_Based_Surface",
    "/Game/Fighters/Rama/Rama/Materials/blinn1",
    "/Game/Fighters/Rama/Rama/Materials/blinn2",
]:
    mi = library.load_asset(path)
    print("=== %s (%s) ===" % (path, mi.get_class().get_name()))
    cur = mi
    seen = set()
    while cur is not None and cur.get_class().get_name() != "Material":
        assert cur.get_path_name() not in seen
        seen.add(cur.get_path_name())
        cur = cur.get_editor_property("Parent")
    base = cur
    print("  base:", base.get_path_name() if base else None)
    if base is None:
        continue
    for expr in edit.get_material_expressions(base):
        cls = expr.get_class().get_name()
        if cls not in ("MaterialExpressionTextureSample", "MaterialExpressionTextureSampleParameter", "MaterialExpressionTextureSampleParameter2D"):
            continue
        tex = expr.get_editor_property("texture")
        pname = ""
        try:
            pname = str(expr.get_editor_property("ParameterName"))
        except Exception:
            pname = "?"
        # find connected properties
        props = []
        for out in expr.Outputs:
            try:
                for conn in out.ConnectedItems:
                    inp = conn.Input
                    if inp is not None:
                        props.append(inp.Property.GetName())
            except Exception:
                pass
        print("  %s '%s' tex=%s -> %s" % (cls, pname, tex.get_path_name() if tex else "None", props))
