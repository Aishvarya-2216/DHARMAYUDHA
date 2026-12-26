"""Check IKRigDefinition API for manual chain creation."""
import unreal as ue
import os

output_path = "C:/Users/aish1/dypc/DHARMAYUDHA/Unreal/Build/ikrig_api.txt"
if os.path.exists(output_path):
    os.remove(output_path)

with open(output_path, "w") as f:
    f.write("=== IKRigDefinition API ===\n")
    
    rig_def = getattr(ue, 'IKRigDefinition', None)
    if rig_def:
        methods = [m for m in dir(rig_def) if not m.startswith('_')]
        f.write(f"IKRigDefinition methods: {methods}\n")
    else:
        f.write("IKRigDefinition not found\n")
    
    f.write(f"\n=== IKRigDefinitionFactory ===\n")
    fac = getattr(ue, 'IKRigDefinitionFactory', None)
    if fac:
        methods = [m for m in dir(fac) if not m.startswith('_')]
        f.write(f"Factory methods: {methods}\n")
    else:
        f.write("IKRigDefinitionFactory not found\n")
    
    f.write(f"\n=== IKRigRigDefinition ===\n")
    rig_rig = getattr(ue, 'IKRigRigDefinition', None)
    if rig_rig:
        methods = [m for m in dir(rig_rig) if not m.startswith('_')]
        f.write(f"IKRigRigDefinition methods: {methods}\n")
    else:
        f.write("IKRigRigDefinition not found\n")

with open(output_path, "a") as f:
    f.write("\nDONE\n")
