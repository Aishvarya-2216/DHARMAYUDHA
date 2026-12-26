import bpy, sys

argv = sys.argv[sys.argv.index('--') + 1:]
src = argv[0]
dst = argv[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
print('BEFORE', len(bpy.data.objects), [o.name for o in bpy.data.objects if 'Icosphere' in o.name])
for o in list(bpy.data.objects):
    if 'Icosphere' in o.name:
        bpy.data.objects.remove(o, do_unlink=True)
print('AFTER', len(bpy.data.objects), [o.name for o in bpy.data.objects if 'Icosphere' in o.name])
print('COLLECTIONS_AFTER', [(c.name, [o.name for o in c.objects]) for c in bpy.data.collections])
bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', export_animations=False, export_skins=True, export_yup=True)
print('EXPORTED', dst)