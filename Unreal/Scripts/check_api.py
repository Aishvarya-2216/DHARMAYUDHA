import unreal

# Check available IK Retargeter classes
for name in dir(unreal):
    if 'retarget' in name.lower() or 'ikrig' in name.lower() or 'ik_' in name.lower():
        print(f"unreal.{name}")

print("---")
# Check IKRetargeter class
try:
    rtg = unreal.IKRetargeter
    print(f"IKRetargeter: {rtg}")
    print(f"Methods: {[m for m in dir(rtg) if not m.startswith('_')]}")
except Exception as e:
    print(f"IKRetargeter not found: {e}")

print("---")
# Check for batch operation
try:
    batch = unreal.IKRetargetBatchOperation
    print(f"IKRetargetBatchOperation: {batch}")
    print(f"Methods: {[m for m in dir(batch) if not m.startswith('_')]}")
except Exception as e:
    print(f"IKRetargetBatchOperation not found: {e}")