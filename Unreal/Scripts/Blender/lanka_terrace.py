"""Build the Lanka parapet, pierced bronze tracery and lotus floor inlay in cm."""
from pathlib import Path
from math import sin, cos, pi, tau
import bpy
bpy.ops.wm.read_factory_settings(use_empty=True)
out = Path(__file__).resolve().parents[2] / 'Build' / 'Terrace'
out.mkdir(exist_ok=True)
verts, faces = [], []

def strip(a,b):
    start = len(verts)
    for x,y in zip(a,b):
        verts.extend([x,y])
    for i in range(start,len(verts)-2,2):
        faces.append((i,i+2,i+3,i+1))

def export(name,bevel=0):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(v/100 for v in p) for p in verts],[],faces)
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    obj.select_set(True)
    if bevel:
        m=obj.modifiers.new('Dressed edges','BEVEL')
        m.width=bevel/100
        m.segments=2
        m.limit_method='ANGLE'
        bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.uv.cube_project(cube_size=1.6,scale_to_bounds=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.export_scene.fbx(filepath=str(out/(name+'.fbx')),use_selection=True,bake_anim=False,
        apply_scale_options='FBX_SCALE_UNITS',mesh_smooth_type='FACE')
    obj.select_set(False)
    verts.clear()
    faces.clear()

def block(x,z,w,d,h):
    i=len(verts)
    verts.extend((x+a*w/2,b*d/2,z+c*h) for c in (0,1) for a,b in ((-1,-1),(1,-1),(1,1),(-1,1)))
    for f in [(3,2,1,0),(4,5,6,7)]+[(j,(j+1)%4,4+(j+1)%4,4+j) for j in range(4)]:
        faces.append(tuple(i+k for k in f))

block(0,-8,149.5,149.5,8)
export('TerraceSlab',0.7)
for z,d,h in [(0,32,9),(9,28,5),(14,24,12),(26,29,4),(30,24,4),(73,25,4),(77,31,6)]:
    block(0,z,119.9,d,h)
for x in (-60,0):
    for z,w,d,h in [(0,32,40,13),(13,26,35,6),(19,21,31,58),(77,26,36,7),(84,30,40,5),(89,23,34,5),(94,16,25,5)]:
        block(x,z,w,d,h)
export('LionCourtRail',0.75)

def ribbon(points,r,vertical=False):
    edges=[[],[]]
    for i,(x,y) in enumerate(points):
        a,b=points[max(0,i-1)],points[min(len(points)-1,i+1)]
        dx,dy=b[0]-a[0],b[1]-a[1]
        k=r/max(1e-6,(dx*dx+dy*dy)**.5)
        for edge,sign in zip(edges,(1,-1)):
            u,v=x-sign*dy*k,y+sign*dx*k
            edge.append((u,16.1,v) if vertical else (u,v,.28))
    strip(*edges)

for x in (-30,30):
    for i in range(8):
        t=i*pi/4
        points=[]
        for j in range(21):
            a=tau*j/20
            l=11+8.5*cos(a)
            w=3.7*sin(a)
            points.append((x+l*cos(t)-w*sin(t),53.5+l*sin(t)+w*cos(t)))
        ribbon(points,1.36,True)
    for r in (3.8,19.8):
        ribbon([(x+r*cos(a*pi/32),53.5+r*sin(a*pi/32)) for a in range(65)],1.2,True)
for x in (-60,0):
    for sign in (-1,1):
        ribbon([(x+sign*7,23),(x+sign*7,72)],.8,True)
    for z in (32,48,64):
        ribbon([(x+5*cos(i*pi/2),z+7*sin(i*pi/2)) for i in range(5)],.95,True)
export('LotusJali')
for r,w in [(27,1),(34,.6),(97,1),(105,2),(208,1.5),(214,.6),(251,1),(258,2),(324,.7),(329,1.5)]:
    ribbon([(r*cos(i*pi/144),r*sin(i*pi/144)) for i in range(289)],w)
for n,base,length,width,weight in [(12,37,57,10,1.5),(24,109,96,15,1.5),(48,218,30,9,1),(48,262,59,9,.85)]:
    for i in range(n):
        t=tau*i/n
        for side in (-1,1):
            pts=[]
            for j in range(17):
                u=j/16
                x=base+length*u
                y=side*width*sin(pi*u)*(1.45-.95*u)
                pts.append((x*cos(t)-y*sin(t),x*sin(t)+y*cos(t)))
            ribbon(pts,weight)
export('SuryaInlay')

# Turned oil lamps with a scalloped bowl, chased stem and stepped foot.
def lathe(profile):
    previous=None
    for z,r,flute in profile:
        ring=[]
        for j in range(129):
            theta=tau*j/128
            radius=r+flute*(.5+.5*cos(16*theta))
            ring.append((radius*cos(theta),radius*sin(theta),z))
        if previous:
            strip(previous,ring)
        previous=ring

lathe([(0,27,0),(2,30,0),(5,30,0),(6,25,0),(8,24,0),(10,25,0),
       (13,22,0),(17,16,2),(22,13,2),(24,14,0),(26,17,0),(28,17,0),
       (29,12,0),(34,10,0),(39,9,2),(63,7,2),(69,9,1),(71,13,0),
       (73,13,0),(76,9,0),(80,11,2),(86,13,3),(91,11,1),(93,15,0),
       (95,15,0),(97,11,0),(100,13,1),(104,20,2),(110,24,3),(115,28,3),
       (117,31,0),(118,33,0),(120,33,0),(121,29,0),(119,28,0),
       (112,21,0),(109,14,0),(109,.1,0)])
export('Deepam')
