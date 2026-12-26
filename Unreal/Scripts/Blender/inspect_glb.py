import bpy, sys

argv = sys.argv[sys.argv.index('--') + 1:]
path = argv[0]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=path)
print('FILE', path)
print('OBJECTS', len(bpy.data.objects))
for o in bpy.data.objects:
    print('OBJ', o.name, o.type, 'hide_render', o.hide_render, 'hide_viewport', o.hide_viewport)
print('COLLECTIONS')
for c in bpy.data.collections:
    print('COLL', c.name, 'objects', [o.name for o in c.objects])
print('MESHES_WITH_ICOSPHARE_NAME', [m.name for m in bpy.data.meshes if 'Icosphere' in m.name])
print('SCENE_OBJECTS', [o.name for o in bpy.context.scene.objects])