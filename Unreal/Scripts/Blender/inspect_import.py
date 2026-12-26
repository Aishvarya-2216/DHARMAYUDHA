import bpy, sys

argv = sys.argv[sys.argv.index('--') + 1:]
path = argv[0]
bpy.ops.wm.read_factory_settings(use_empty=True)
print('PRE_OBJECTS', len(bpy.data.objects), [o.name for o in bpy.data.objects])
bpy.ops.import_scene.gltf(filepath=path)
print('POST_OBJECTS', len(bpy.data.objects))
for o in bpy.data.objects:
    print('OBJ', o.name, o.type, 'data', o.data.name if o.data else None, 'parent', o.parent.name if o.parent else None)
print('MESHES', [m.name for m in bpy.data.meshes])
print('CAMERAS', [c.name for c in bpy.data.cameras])
print('LIGHTS', [l.name for l in bpy.data.lights])