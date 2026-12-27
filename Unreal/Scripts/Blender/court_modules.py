"""Generate bounded-cost court modules from local Fab GLBs. Never edit source files."""
import bpy
from pathlib import Path
root=Path('../../source')
out=Path('Build/CourtModules')
out.mkdir(exist_ok=True)
for key,pattern,height in [('Gaja','fluted-granite-pillar-with-elephant-corbel',4.7),('Vimana','chalukyan-lathe-turned-pillar',4.15),('Jali','stone-lattice-jali-window',1.35)]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(next(root.glob(pattern+'*.glb')).resolve()))
    mesh,=[ob for ob in bpy.context.scene.objects if ob.type=='MESH']
    mesh.name=mesh.data.name=key
    bpy.context.view_layer.objects.active=mesh
    bpy.ops.object.select_all(action='DESELECT')
    mesh.select_set(True)
    bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
    bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY',center='BOUNDS')
    mesh.scale*=height/mesh.dimensions.z
    mesh.location=(0,0,height/2)
    bpy.ops.object.transform_apply()
    mod=mesh.modifiers.new('Distance budget','DECIMATE')
    mod.ratio=min(1.,22000/max(1,len(mesh.data.polygons)))
    bpy.ops.object.modifier_apply(modifier=mod.name)
    for i,mat in enumerate(mesh.data.materials):mat.name=key+'Stone'+str(i)
    for i,im in enumerate(bpy.data.images):im.name=key+'Map'+str(i)
    print('Court mesh',key,len(mesh.data.polygons),mesh.dimensions[:])
    bpy.ops.export_scene.gltf(filepath=str((out/(key+'.glb')).resolve()),use_selection=True,export_format='GLB',export_animations=False)
