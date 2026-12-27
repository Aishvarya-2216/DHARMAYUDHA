"""Extract only reusable weapon and diadem geometry into local static meshes."""
from pathlib import Path
import bpy,struct,json,numpy as np
from math import pi,cos,sin
folder=Path(__file__).resolve().parents[2]/'Build'
out=folder/'Divine'
out.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
def source(hero):
    global doc,buf,prims
    with (folder/(hero+'Royal.glb')).open('rb') as f:
        f.seek(12); size=struct.unpack('<I',f.read(4))[0];f.read(4)
        doc=json.loads(f.read(size)); f.read(8);buf=f.read()
    prims=doc['meshes'][0]['primitives']
def read(i):
    a=doc['accessors'][i];v=doc['bufferViews'][a['bufferView']]
    n=1 if a['type']=='SCALAR' else int(a['type'][-1])
    return np.frombuffer(buf,dtype={5126:'f',5123:'H',5125:'I',5121:'B'}[a['componentType']],count=a['count']*n,offset=v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(a['count'],n)
def extract(ids,filter_bone=None):
    vs=[];fs=[];uv=[]
    for i in ids:
        p=prims[i];a=p['attributes']
        verts=read(a['POSITION'])
        tris=read(p['indices']).reshape(-1,3).astype(int)
        if filter_bone:
            names=[doc['nodes'][x]['name'] for x in doc['skins'][0]['joints']]
            chosen=np.array([filter_bone in names[j] for j in read(a['JOINTS_0'])[:,0]])
            tris=tris[chosen[tris].all(1)]
        used,indices=np.unique(tris,return_inverse=True)
        fs.extend(indices.reshape(-1,3)+len(vs))
        vs.extend(verts[used])
        if 'TEXCOORD_0' in a:
            tex=read(a['TEXCOORD_0'])[used].copy()
            if filter_bone and filter_bone.startswith('Crest') and i>=2:tex[:,0]+=i
            uv.extend(tex)
    return np.array(vs),fs,uv
def save(name,vs,fs,tex=None):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(x) for x in vs],[],[tuple(x) for x in fs])
    mesh.update()
    if tex is not None and len(tex)==len(vs):
        layer=mesh.uv_layers.new()
        for k,loop in enumerate(mesh.loops):
            u,v=tex[loop.vertex_index];layer.data[k].uv=(u,1-v)
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.export_scene.fbx(filepath=str(out/(name+'.fbx')),use_selection=True,apply_scale_options='FBX_SCALE_UNITS',bake_anim=False,mesh_smooth_type='FACE')
    obj.select_set(False)
    print('DIVINE',name,len(fs),tuple(obj.dimensions))
source('Rama')
v,f,uv=extract([2,3,4])
axes=np.linalg.eigh(np.cov(v.T))[1]
v=(v-v.mean(0))@axes
if v[np.abs(v[:,2])>.64,1].mean()>v[np.abs(v[:,2])<.09,1].mean():v[:,1]*=-1
v-=np.median(v[np.abs(v[:,2])<.065],axis=0)
save('Kodanda',v[:,[1,0,2]],f,uv)
print('TIPS',v[v[:,2].argmax()],v[v[:,2].argmin()])
v,f,uv=extract(range(5,13))
v[:,0]-=.94
save('DivineArrow',v,f,uv)
source('Hanuman')
v,f,uv=extract([1,2,4],'RightHand')
v-=np.array([-.845,1.445,0.])
save('Gada',v,f)
source('Ravana')
for i in range(9):
    v,f,uv=extract([1,2,3,4],'Crest'+str(i))
    v-=np.array([0,1.91,0])
    save('Crest'+str(i),np.column_stack([v[:,0],-v[:,2],v[:,1]]),f,uv)
# Forge a faceted leaf spike and curved crescent blade around the grip origin.
for name in ['Shula','Chandrahasa']:
    vs=[];fs=[]
    def lathe(rows,n=32):
        first=len(vs)
        for z,r in rows:
            for k in range(n):
                t=k*2*pi/n
                vs.append((r*cos(t),r*sin(t),z))
        for i in range(len(rows)-1):
            for k in range(n):
                a=first+i*n+k;b=first+i*n+(k+1)%n
                fs.append((a,b,b+n,a+n))
    end=1.02 if name=='Shula' else .17
    start=-.76 if name=='Shula' else -.21
    lathe([(start-.05,.002),(start,.046),(start+.04,.029),(end-.06,.025),(end-.04,.053),(end,.042),(end+.04,.056)])
    for i in range(14):
        z=-.136+i*.019
        lathe([(z,.026),(z+.005,.031),(z+.014,.026)])
    if name=='Shula':
        for i in range(5):lathe([(.72+.05*i,.026),(.74+.05*i,.037),(.76+.05*i,.026)])
    else: lathe([(.14,.034),(.155,.125),(.17,.112),(.19,.04)])
    a=len(vs)
    for i in range(33):
        t=i/32
        x=.31*t**3 if name!='Shula' else 0.
        w=(.036+.055*t if name!='Shula' else .032+.093*sin(pi*t**.55))*(1-t**7)+.001
        z=end+t*(.77 if name=='Shula' else 1.08)
        for dx,dy in [(w,0),(0,.025*(1-t)),(-w,0),(0,-.025*(1-t))]:vs.append((x+dx,dy,z))
        if i:
            j=a+4*i
            for k in range(4):fs.append((j+k-4,j+(k+1)%4-4,j+(k+1)%4,j+k))
    save(name,vs,fs)
