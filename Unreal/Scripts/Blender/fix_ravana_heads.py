import bpy, bmesh, sys, json
from mathutils import Vector

src = sys.argv[sys.argv.index('--') + 1]
dst = sys.argv[sys.argv.index('--') + 2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)

arm = bpy.data.objects.get('Ravana_Skeleton')
if not arm:
    raise SystemExit('Ravana_Skeleton not found')
obj = None
for o in bpy.data.objects:
    if o.type == 'MESH' and 'Nine_Additional_Heads' in o.data.name:
        obj = o
        break
if not obj:
    raise SystemExit('Nine-head mesh not found')

world = obj.matrix_world.copy()
obj.parent = None
obj.matrix_world = world
obj.modifiers.clear()

removed = []
for o in list(bpy.data.objects):
    if 'Icosphere' in o.name:
        removed.append(o.name)
        bpy.data.objects.remove(o, do_unlink=True)
if 'Icosphere' in bpy.data.objects:
    removed.append('Icosphere')
    bpy.data.objects.remove(bpy.data.objects['Icosphere'], do_unlink=True)
print('REMOVED', removed)

bm = bmesh.new()
bm.from_mesh(obj.data)
parent = list(range(len(bm.verts)))
def find(i):
    while parent[i] != i:
        parent[i] = parent[parent[i]]
        i = parent[i]
    return i
def union(a, b):
    ra, rb = find(a), find(b)
    if ra != rb:
        parent[rb] = ra
for e in bm.edges:
    union(e.verts[0].index, e.verts[1].index)
components = {}
for v in bm.verts:
    components.setdefault(find(v.index), []).append(v.index)
bm.free()

bpy.context.view_layer.objects.active = arm
arm.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
eb = arm.data.edit_bones
head_name = 'mixamorig:Head'
if head_name not in eb:
    raise SystemExit('mixamorig:Head bone not found')
head_bone = eb[head_name]
existing = {b.name for b in eb}
comp_items = list(components.values())
centroids = []
for idxs in comp_items[:9]:
    centroids.append(sum((obj.matrix_world @ obj.data.vertices[v].co for v in idxs), Vector((0, 0, 0))) / len(idxs))
while len(centroids) < 9:
    centroids.append(Vector((0, 0, 0)))
assign = [0] * len(comp_items)
for _ in range(40):
    for j, idxs in enumerate(comp_items):
        c = sum((obj.matrix_world @ obj.data.vertices[v].co for v in idxs), Vector((0, 0, 0))) / len(idxs)
        assign[j] = min(range(9), key=lambda k: (c - centroids[k]).length)
    new_centroids = []
    for k in range(9):
        members = [comp_items[j] for j in range(len(comp_items)) if assign[j] == k]
        if members:
            new_centroids.append(sum((sum((obj.matrix_world @ obj.data.vertices[v].co for v in idxs), Vector((0, 0, 0))) / len(idxs) for idxs in members), Vector((0, 0, 0))) / len(members))
        else:
            new_centroids.append(centroids[k])
    centroids = new_centroids

created = []
for k in range(9):
    name = f'Ravana_Head_{k + 1}'
    if name in existing:
        continue
    bone = eb.new(name)
    bone.head = centroids[k]
    bone.tail = centroids[k] + Vector((0, 0, 0.12))
    bone.parent = head_bone
    bone.use_connect = False
    created.append(name)
bpy.ops.object.mode_set(mode='OBJECT')

for j, idxs in enumerate(comp_items):
    k = assign[j]
    g = obj.vertex_groups.new(name=f'Ravana_Head_{k + 1}')
    for v in idxs:
        g.add([v], 1.0, 'REPLACE')

mod = obj.modifiers.new('Armature', 'ARMATURE')
mod.object = arm
mod.use_deform_preserve_volume = True

bpy.ops.export_scene.gltf(filepath=dst, export_format='GLB', export_animations=True,
                          export_animation_mode='ACTIONS', export_skins=True, export_yup=True)

result = {'components': len(components), 'bones_created': created, 'object': obj.name,
          'vertex_groups': [g.name for g in obj.vertex_groups], 'modifiers': [m.type for m in obj.modifiers]}
print(json.dumps(result))