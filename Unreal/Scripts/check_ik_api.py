"""Check IK Rig Definition Python API for manual chain setup."""
import unreal as ue

# Check what methods IKRigDefinition exposes
rig_def = ue.IKRigDefinition
methods = [m for m in dir(rig_def) if not m.startswith('_')]
ue.log(f"IKRigDefinition methods: {methods}")

# Check IKRetargeter
retargeter = ue.IKRetargeter
rt_methods = [m for m in dir(retargeter) if not m.startswith('_')]
ue.log(f"IKRetargeter methods: {rt_methods}")

# Check IKRetargeterController
controller = ue.IKRetargeterController
ctrl_methods = [m for m in dir(controller) if not m.startswith('_')]
ue.log(f"IKRetargeterController methods: {ctrl_methods}")

ue.log("DHARMA IK API CHECK COMPLETE")
