import bpy, bmesh, math, os, sys
from mathutils import Vector

OUT_DIR = r'C:\Users\aish1\dypc\DHARMAYUDHA\Unreal\Build\Phase1Assets\Upgrade'
os.makedirs(OUT_DIR, exist_ok=True)

def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def delete_icosphere():
    for o in list(bpy.data.objects):
        if 'Icosphere' in o.name:
            bpy.data.objects.remove(o, do_unlink=True)

def make_material(name, base, metallic=0.0, roughness=0.5, emission=None):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get('Principled BSDF')
    b.inputs['Base Color'].default_value = (*base, 1)
    b.inputs['Metallic'].default_value = metallic
    b.inputs['Roughness'].default_value = roughness
    if emission:
        b.inputs['Emission Color'].default_value = (*emission, 1)
        b.inputs['Emission Strength'].default_value = 1.0
    return m

def weighted_obj(name, verts, faces, weights, material, armature):
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    if material:
        ob.data.materials.append(material)
    for v in me.vertices:
        for gname, w in weights(v.co):
            g = ob.vertex_groups.get(gname) or ob.vertex_groups.new(name=gname)
            g.add([v.index], w, 'REPLACE')
    mod = ob.modifiers.new('Armature', 'ARMATURE')
    mod.object = armature
    return ob

def add_cylinder(name, radius, depth, location, material, armature, vertices=32, weights_fn=None):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices, radius=radius, depth=depth, location=location)
    ob = bpy.context.active_object
    ob.name = name
    if weights_fn is None:
        weights_fn = lambda co: [('mixamorig:Hips', 1.0)]
    bpy.ops.object.shade_smooth()
    out = weighted_obj(name, [v.co.copy() for v in ob.data.vertices], [p.vertices[:] for p in ob.data.polygons],
                       weights_fn, material, armature)
    bpy.data.objects.remove(ob, do_unlink=True)
    out.name = name
    return out

def add_torus(name, major, minor, location, rotation, material, armature, weights_fn=None):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor, location=location, rotation=rotation)
    ob = bpy.context.active_object
    ob.name = name
    if weights_fn is None:
        weights_fn = lambda co: [('mixamorig:Hips', 1.0)]
    bpy.ops.object.shade_smooth()
    out = weighted_obj(name, [v.co.copy() for v in ob.data.vertices], [p.vertices[:] for p in ob.data.polygons],
                       weights_fn, material, armature)
    bpy.data.objects.remove(ob, do_unlink=True)
    out.name = name
    return out

def add_cone(name, radius, depth, location, rotation, material, armature, weights_fn=None):
    bpy.ops.mesh.primitive_cone_add(vertices=16, radius1=radius, radius2=0.0, depth=depth, location=location, rotation=rotation)
    ob = bpy.context.active_object
    ob.name = name
    if weights_fn is None:
        weights_fn = lambda co: [('mixamorig:Head', 1.0)]
    bpy.ops.object.shade_smooth()
    out = weighted_obj(name, [v.co.copy() for v in ob.data.vertices], [p.vertices[:] for p in ob.data.polygons],
                       weights_fn, material, armature)
    bpy.data.objects.remove(ob, do_unlink=True)
    out.name = name
    return out

def apply_subsurf(ob, levels=1):
    mod = ob.modifiers.new('Subdivision', 'SUBSURF')
    mod.levels = levels
    mod.render_levels = levels
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.modifier_apply(modifier=mod.name)

def setup_render(path_prefix):
    scene = bpy.context.scene
    scene.render.engine = 'BLENDER_EEVEE'
    scene.render.resolution_x = 960
    scene.render.resolution_y = 540
    scene.render.film_transparent = False
    if scene.world is None:
        scene.world = bpy.data.worlds.new('ShowcaseWorld')
    scene.world.color = (0.05, 0.05, 0.06)
    key = bpy.data.lights.new('Key', 'AREA'); key.energy = 900; key.size = 4
    key_obj = bpy.data.objects.new('Key', key); scene.collection.objects.link(key_obj)
    key_obj.location = (2.5, -3.0, 3.5)
    fill = bpy.data.lights.new('Fill', 'AREA'); fill.energy = 350; fill.size = 5
    fill_obj = bpy.data.objects.new('Fill', fill); scene.collection.objects.link(fill_obj)
    fill_obj.location = (-3.0, -1.5, 2.0)
    rim = bpy.data.lights.new('Rim', 'AREA'); rim.energy = 1200; rim.size = 3
    rim_obj = bpy.data.objects.new('Rim', rim); scene.collection.objects.link(rim_obj)
    rim_obj.location = (0.0, 3.0, 3.0)
    cam_data = bpy.data.cameras.new('Cam')
    cam = bpy.data.objects.new('Cam', cam_data); scene.collection.objects.link(cam)
    scene.camera = cam

def look_at(obj, target):
    d = Vector(target) - obj.location
    obj.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()

def render_views(prefix, height, target_z):
    setup_render(prefix)
    cam = bpy.context.scene.camera
    views = {
        'front': (0, -height * 1.8, target_z + 0.15),
        'side': (height * 1.8, 0, target_z + 0.15),
        'rear': (0, height * 1.8, target_z + 0.15),
        'face': (0, -height * 0.45, target_z + height * 0.32),
    }
    for name, loc in views.items():
        cam.location = loc
        look_at(cam, (0, 0, target_z))
        bpy.context.scene.camera.data.lens = 70 if name != 'face' else 110
        bpy.context.scene.render.filepath = os.path.join(OUT_DIR, f'{prefix}_{name}.png')
        bpy.ops.render.render(write_still=True)

def upgrade_rama(glb_in, glb_out):
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=glb_in)
    delete_icosphere()
    body = bpy.data.objects.get('Rama_Textured') or next(o for o in bpy.data.objects if o.type == 'MESH' and o.name == 'Rama_Textured')
    apply_subsurf(body, 1)
    delete_icosphere()
    fabric = make_material('Rama_Fabric', (0.62, 0.18, 0.05), 0.0, 0.82)
    gold = make_material('Rama_Gold', (0.95, 0.68, 0.20), 1.0, 0.22)
    skin = make_material('Rama_Skin', (0.35, 0.55, 0.80), 0.0, 0.45)
    arm = bpy.data.objects['Rama_Skeleton']
    dhoti = add_cylinder('Rama_Dhoti', 0.25, 0.42, (0, 0, 0.98), fabric, arm,
                        vertices=48, weights_fn=lambda co: [('mixamorig:Hips', 0.75), ('mixamorig:LeftUpLeg', 0.125), ('mixamorig:RightUpLeg', 0.125)])
    # subtle folds via a simple displace modifier on the dhoti
    tex = bpy.data.textures.new('DhotiFolds', 'CLOUDS'); tex.noise_scale = 0.08
    disp = dhoti.modifiers.new('Folds', 'DISPLACE'); disp.texture = tex; disp.strength = 0.015; disp.mid_level = 0.5
    bpy.context.view_layer.objects.active = dhoti
    bpy.ops.object.modifier_apply(modifier=disp.name)
    add_torus('Rama_Belt', 0.255, 0.022, (0, 0, 1.12), (0, 0, 0), gold, arm)
    add_torus('Rama_LeftBangle', 0.095, 0.010, (0.18, -0.10, 1.42), (math.radians(90), 0, 0), gold, arm,
             lambda co: [('mixamorig:LeftForeArm', 1.0)])
    add_torus('Rama_RightBangle', 0.095, 0.010, (-0.18, -0.10, 1.42), (math.radians(90), 0, 0), gold, arm,
             lambda co: [('mixamorig:RightForeArm', 1.0)])
    bpy.ops.export_scene.gltf(filepath=glb_out, export_format='GLB', export_animations=True,
                             export_animation_mode='ACTIONS', export_skins=True, export_yup=True)
    return {'body_verts': len(body.data.vertices), 'objects': len(bpy.data.objects)}

def upgrade_ravana(glb_in, glb_out):
    clear_scene()
    bpy.ops.import_scene.gltf(filepath=glb_in)
    delete_icosphere()
    body = bpy.data.objects.get('Ravana_Textured')
    apply_subsurf(body, 1)
    delete_icosphere()
    fabric = make_material('Ravana_Fabric', (0.22, 0.02, 0.06), 0.0, 0.85)
    gold = make_material('Ravana_Gold', (0.90, 0.62, 0.18), 1.0, 0.20)
    black_metal = make_material('Ravana_Armour', (0.035, 0.03, 0.04), 0.85, 0.32)
    arm = bpy.data.objects['Ravana_Skeleton']
    # chest plate
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 1.45))
    plate = bpy.context.active_object; plate.name = 'Ravana_ChestPlate'
    plate.scale = (0.30, 0.12, 0.42)
    bpy.ops.object.transform_apply(scale=True)
    bevel = plate.modifiers.new('Bevel', 'BEVEL'); bevel.width = 0.035; bevel.segments = 3
    bpy.context.view_layer.objects.active = plate
    bpy.ops.object.modifier_apply(modifier=bevel.name)
    weighted_obj('Ravana_ChestPlate', [v.co.copy() for v in plate.data.vertices], [p.vertices[:] for p in plate.data.polygons],
                lambda co: [('mixamorig:Spine', 0.4), ('mixamorig:Spine1', 0.4), ('mixamorig:Spine2', 0.2)],
                black_metal, arm)
    bpy.data.objects.remove(plate, do_unlink=True)
    plate_out = bpy.data.objects.get('Ravana_ChestPlate.001') or bpy.data.objects.get('Ravana_ChestPlate')
    if plate_out:
        plate_out.name = 'Ravana_ChestPlate'
    # crown with seven points
    add_torus('Ravana_CrownBase', 0.20, 0.035, (0, 0, 1.93), (0, 0, 0), gold, arm,
             lambda co: [('mixamorig:Head', 1.0)])
    for i in range(7):
        ang = math.radians(i * 360 / 7)
        add_cone(f'Ravana_CrownSpike_{i}', 0.045, 0.30,
                 (0.20 * math.cos(ang), 0.20 * math.sin(ang), 2.08),
                 (math.radians(90), 0, ang), gold, arm,
                 lambda co: [('mixamorig:Head', 1.0)])
    bpy.ops.export_scene.gltf(filepath=glb_out, export_format='GLB', export_animations=True,
                             export_animation_mode='ACTIONS', export_skins=True, export_yup=True)
    return {'body_verts': len(body.data.vertices), 'objects': len(bpy.data.objects)}

if __name__ == '__main__':
    base = r'C:\Users\aish1\dypc\DHARMAYUDHA'
    r = upgrade_rama(os.path.join(base, 'originals/Rama_Kodanda_Arrow_Mobile.glb'), os.path.join(OUT_DIR, 'Rama_Upgraded.glb'))
    v = upgrade_ravana(os.path.join(base, 'Unreal/Build/Phase1Assets/Ravana/Ravana_Fixed.glb'), os.path.join(OUT_DIR, 'Ravana_Upgraded.glb'))
    setup_render('rama')
    render_views('rama', 1.7, 0.95)
    setup_render('ravana')
    render_views('ravana', 1.95, 1.05)
    print('RAMA', r)
    print('RAVANA', v)