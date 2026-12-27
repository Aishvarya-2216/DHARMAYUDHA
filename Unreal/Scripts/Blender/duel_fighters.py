from pathlib import Path
import struct,json,numpy as np,sys
import os,bpy,bmesh,math
from mathutils import Matrix,Vector,Quaternion
from math import sin,cos,pi,tau
os.chdir(Path(__file__).resolve().parents[2])
sys.path.insert(0,str(Path.cwd()/'Scripts'))
from prepare_fighters import transform
def load(name):
 global d,b,n,j,parents,mesh
 raw=Path('Intermediate/Fighters/'+name+'.glb').read_bytes()
 l=struct.unpack_from('<I',raw,12)[0]
 d=json.loads(raw[20:20+l]);b=bytearray(raw[28+l:])
 n=d['nodes'];j=d['skins'][0]['joints'];parents={c:i for i,node in enumerate(n) for c in node.get('children',[])}
 mesh=d['meshes'][next(v['mesh'] for v in n if 'mesh' in v)]['primitives']
def read(i):
 a=d['accessors'][i];v=d['bufferViews'][a['bufferView']];ty={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']];k={'VEC3':3,'VEC2':2,'VEC4':4,'SCALAR':1,'MAT4':16}[a['type']]
 return np.ndarray((a['count'],k),ty,b,v.get('byteOffset',0)+a.get('byteOffset',0), (v.get('byteStride',k*np.dtype(ty).itemsize),np.dtype(ty).itemsize))
def world(i):
 return world(parents[i])@transform(n[i]) if i in parents else transform(n[i])
def put(values,kind,ty=5126):
    arr=np.array(values,dtype={5126:'<f4',5123:'<u2',5125:'<u4'}[ty])
    b.extend(bytes(-len(b)%4))
    view=len(d['bufferViews'])
    d['bufferViews'].append(dict(buffer=0,byteOffset=len(b),byteLength=arr.nbytes))
    b.extend(arr.tobytes())
    acc=dict(bufferView=view,componentType=ty,count=len(arr),type=kind)
    if ty==5126:
        acc.update(min=arr.reshape(len(arr),-1).min(0).tolist(),max=arr.reshape(len(arr),-1).max(0).tolist())
    d['accessors'].append(acc)
    return len(d['accessors'])-1

def bone(label):
    return next(i for i in j if n[i]['name']=='mixamorig:'+label)

def add_motion():
    # Convert the UE component-space orientation into GLB axes. Align actual
    # child directions before solving local rotations to retain target proportions.
    data=json.load(open('Build/MeleeMotion.json'))
    ref=data.pop('bind')
    extra=json.load(open('Build/FabMotion.json'))
    labels=choices[hero].split()
    data.update({k:extra[k] for k in labels})
    def point(f,k):
        x,y,z=f[k][:3]
        return Vector((x,z,y))*.01
    def rot(f,k):
        x,y,z,w=f[k][3:]
        return Quaternion((w,-x,-z,-y)).normalized()
    mapping={'Hips':'pelvis','Spine':'spine_01','Spine1':'spine_02','Spine2':'spine_03','Neck':'neck_01','Head':'head'}
    links={}
    for side,letter in [('Left','l'),('Right','r')]:
        for group in [[('UpLeg','thigh'),('Leg','calf'),('Foot','foot'),('ToeBase','ball')],[('Shoulder','clavicle'),('Arm','upperarm'),('ForeArm','lowerarm'),('Hand','hand'),('HandMiddle1','middle_01')]]:
            for a,c in group:mapping[side+a]=c+'_'+letter
            for a,c in zip(group,group[1:]):links[side+a[0]]=side+c[0]
    nodes={k:bone(k) for k in mapping}
    bind={k:Matrix(world(i)) for k,i in nodes.items()}
    offsets={}
    for label,src in mapping.items():
        q=bind[label].to_quaternion()
        if label in links:
            child=links[label]
            q=(bind[child].translation-bind[label].translation).rotation_difference(point(ref,mapping[child])-point(ref,src)) @ q
        offsets[label]=rot(ref,src).inverted()@q
    hip=nodes['Hips']
    root=Matrix(world(parents[hip]))
    base=bind['Hips'].translation.y
    for title,frames in data.items():
        if title not in labels and not title.startswith('Protector') and hero!='Ravana':continue
        if 'Zweihander' in title:
            frames=frames[:63]
            title='Zweihander_Cleave'
        if title=='GreatSword_Attack05':continue
        tracks={i:[] for i in nodes.values()}
        shifts=[]
        for frame in frames:
            rotations={i:rot(frame,mapping[k])@offsets[k] for k,i in nodes.items()}
            positions={hip:Vector((0,0,0))}
            for label,i in nodes.items():
                parent=parents[i]
                q=rotations.get(parent,root.to_quaternion())
                if i!=hip:
                    offset=bind[label].translation-Matrix(world(parent)).translation
                    positions[i]=positions[parent]+(q@Matrix(world(parent)).to_quaternion().inverted())@offset
                local=q.inverted()@rotations[i]
                xyz=[local.x,local.y,local.z,local.w]
                if tracks[i] and np.dot(tracks[i][-1],xyz)<0:xyz=[-v for v in xyz]
                tracks[i].append(xyz)
            target=point(frame,'pelvis')
            if title in labels:
                target.x=max(-.08,min(.08,target.x))
                target.z=max(-.14,min(.14,target.z))
            y=base*target.y/point(ref,'pelvis').y
            floor=min(positions[nodes[side+'ToeBase']].y for side in ('Right','Left'))
            if 'Dodge' not in title or min(point(frame,k).y for k in ('ball_r','ball_l'))<.08:y=.018-floor
            shifts.append(list(root.inverted()@Vector((target.x,y,target.z))))
        anim=dict(name=title,samplers=[],channels=[])
        times=put(np.arange(len(frames))/30,'SCALAR')
        def channel(i,key,values,kind):
            anim['channels'].append(dict(sampler=len(anim['samplers']),target=dict(node=i,path=key)))
            anim['samplers'].append(dict(input=times,output=put(values,kind),interpolation='LINEAR'))
        for i,values in tracks.items():channel(i,'rotation',values,'VEC4')
        channel(hip,'translation',shifts,'VEC3')
        for i in j:
            if 'Visibility' in n[i]['name'] or 'Kodanda_String' in n[i]['name']:
                visible=title=='Sunshot' and 'Bow_Visibility' in n[i]['name']
                channel(i,'scale',[[1 if visible else .0001]*3]*len(frames),'VEC3')
        d['animations'].append(anim)

def material(title,color,metal=.0,rough=.55):
    d['materials'].append(dict(name=title,doubleSided=True,pbrMetallicRoughness=dict(baseColorFactor=[*color,1],metallicFactor=metal,roughnessFactor=rough)))
    return len(d['materials'])-1

def surface(mat,rows,cols,fn,wrap=True):
    start=len(verts[mat])
    for a in range(rows+1):
        for k in range(cols+1):
            pos,weights=fn(a/rows,k/cols)
            verts[mat].append((pos,weights,(k/cols,a/rows)))
            if a and k:
                i=start+a*(cols+1)+k
                faces[mat].append((i-cols-2,i-cols-1,i,i-1))

def tube(mat,a,z,rad,label,segments=16):
    origin=Vector(a)
    axis=Vector(z)-origin
    u=axis.orthogonal().normalized()
    v=axis.normalized().cross(u)
    surface(mat,1,segments,lambda t,k:(origin+t*axis+(cos(tau*k)*u+sin(tau*k)*v)*rad,{label:1}))

def sculpt():
    gold=material('ChasedGold',(.94,.49,.084),.7,.26)
    red=material('Garnet',(.39,.014,.008),.34,.26)
    cloth=material('TurmericSilk',(.98,.244,.012),0,.61)
    leather=material('EmbossedLeather',(.115,.026,.009),0,.56)
    for m in (gold,red,cloth,leather):verts[m]=[];faces[m]=[]
    if name=='Rama':
        # The two draped panels share skin weights at the hip crease.
        def pleat(t,k):
            h=.35+.78*t
            leg=side+'UpLeg'
            thigh=min(1,max(0,(1.12-h)/.23))
            calf=min(1,max(0,(.7-h)/.18))
            a=(k-.5)*tau
            ripple=.009*cos(12*a+4*sin(5*t)+2*t)+.0035*cos(21*a-6*t)+.006*cos(4*a+18*t)
            r=.076+.045*sin(pi*t)**.65+ripple
            spread=.184-.103*t
            x=sign*(spread+sin(a)*r)
            z=(-.055+.11*t)+cos(a)*(r+.012)
            y=h+.038*cos(a*2+5*t)*sin(pi*t)
            return (x,y,z),{'Hips':1-thigh,leg:thigh-calf,side+'Leg':calf}
        for side,sign in [('Left',1),('Right',-1)]:
            surface(cloth,32,80,pleat)
            for height in (.01,.045):
                def hem(t,k):
                    (x,y,z),w=pleat(height+.018*t,k)
                    return (x+.004*sign*sin((k-.5)*tau),y,z+.004*cos((k-.5)*tau)),w
                surface(gold,2,80,hem)
            for x,rad,limb in [(.31,.065,'Arm'),(.34,.064,'Arm'),(.68,.041,'ForeArm'),(.71,.040,'ForeArm')]:
                def cuff(t,k):
                    radius=rad+.004*sin(pi*t)
                    return (sign*(x+t*.02),1.43+radius*cos(tau*k),.01+.10*(x-.25)+radius*sin(tau*k)),{side+limb:1}
                surface(gold,5,40,cuff)
        # Overlapping central pleats drape over the left thigh and tuck into the hip.
        def drape(t,k):
            angle=(k-.5)*2.3
            x=.065*(1-t)+.105*sin(angle)*(.72+.28*t)
            y=.645+.454*t+.043*sin(k*pi)*(1-t)
            z=.173+.018*cos(7*pi*k+.6*sin(6*t))+.026*sin(t*pi)-.035*(k-.5)**2
            blend=max(0,min(1,(1-t)*1.25))
            return (x,y,z),{'Hips':1-blend,'LeftUpLeg':blend}
        surface(cloth,26,52,drape)
        for h in (.012,.062):
            def piping(t,k):
                (x,y,z),w=drape(h+t*.022,k)
                return (x,y,z+.003),w
            surface(gold,2,52,piping)
        # Bias-cut outer wrap. Let each side follow its own thigh below the waist.
        def wrap(t,k,lift=0):
            a=tau*(1.12*k-.09)
            fold=.008*cos(18*a+3*t)+.004*cos(31*a-2*t)
            radius=.17+.061*(1-t)+fold+lift
            drop=.089*(1-t)*cos(a-.65)
            blend=(1-t)**2*.8
            left=.5+.5*max(-1,min(1,5*sin(a)))
            return (radius*sin(a),.895+.196*t-drop,.037+.78*radius*cos(a)),{
                'Hips':1-blend,'LeftUpLeg':blend*left,'RightUpLeg':blend*(1-left)}
        surface(cloth,16,112,wrap)
        for h in (.025,.105):
            surface(gold,2,112,lambda t,k:wrap(h+.024*t,k,.003))
        # Raised woven chevrons and a folded edge on the front panel.
        def chevron(t,k):
            (x,y,z),weights=drape(.125+.035*abs(sin(13*pi*k))+.018*t,k)
            return (x,y,z+.003),weights
        surface(gold,2,156,chevron)
        def turn(t,k):
            (x,y,z),weights=drape(0,k)
            return (x,y-.004*sin(pi*t),z-.004*(1-cos(pi*t))),weights
        surface(cloth,4,52,turn)
        # Rudraksha beads sit along the inner necklace.
        for i in range(-10,11):
            a=i*.106
            def bead(t,k):
                r=.0095*(1+.10*cos(6*tau*k))*sin(pi*t)
                return (.136*sin(a)+r*sin(tau*k),1.52-.146*cos(a)+.01*cos(pi*t),
                        .026+.153*cos(a)+r*cos(tau*k)),{'Spine2':1}
            surface(leather if i%5 else gold,6,12,bead)
        def sash(t,k):
            a=k*tau
            r=.176+.012*sin(t*pi)+.003*cos(28*a)
            return (r*sin(a),1.048+t*.077+.024*sin(a),.048+.77*r*cos(a)),{'Hips':1}
        surface(gold,8,96,sash)
        def inlay(t,k):
            (x,y,z),weights=sash(t,k)
            return (x*1.012,y,.048+(z-.048)*1.012),weights
        for h in (.12,.8):surface(red,1,96,lambda t,k:inlay(h+t*.075,k))
        for scale in (1,.81):
            surface(gold,6,64,lambda t,k:((.148*scale*sin(tau*k),1.526-.156*scale*max(0,cos(tau*k))+.014*t,.017+.15*cos(tau*k)),{'Spine2':1}))
        # Shaped lacquered back quiver, lip bands and feathered shafts.
        a=Vector((.14,1.075,-.142));z=Vector((-.225,1.55,-.158))
        u=(z-a).normalized();v=Vector((u.y,-u.x,0));w=Vector((0,0,1))
        def quiver(t,k):
            r=.047+.033*t+.004*cos(12*tau*k)
            return a.lerp(z,t)+r*(cos(tau*k)*v+sin(tau*k)*w),{'Spine2':1}
        surface(leather,12,48,quiver)
        for h in (0,.1,.88,.97):surface(gold,2,48,lambda t,k:quiver(h+t*.035,k))
        for i in range(7):
            base=z+.05*(v*cos(tau*i/7)+w*sin(tau*i/7))
            tip=base+u*(.148+.028*cos(i*5))+.019*v*(i-3)
            tube(gold,base-u*.09,tip,.005,'Spine2',8)
            surface(red if i%2 else gold,4,2,lambda t,k:(tip-u*(.01+t*.075)+v*((k-.5)*.038*sin(t*pi)**.5),{'Spine2':1}))
    elif hero=='Ravana':
        # Keep the nine original textured heads and their head-joint weights.
        # Stagger two tiers in depth, with a clear lane for the primary face.
        attrs=mesh[1]['attributes']
        x=read(attrs['POSITION']).copy()
        normals=read(attrs['NORMAL']).copy()
        slots=[(-1,0),(1,0),(-2,0),(2,0),(-.5,1),(.5,1),(-1.5,1),(1.5,1),(0,2)]
        bounds=[]
        for points,ns,(slot,tier) in zip(np.split(x,9),np.split(normals,9),slots):
            center=(points.min(0)+points.max(0))*.5
            size=(.88,.80,.77)[tier]
            cx=.194*slot
            cy=(1.957,2.158,2.349)[tier]-.028*abs(slot)
            cz=(-.095,-.176,-.216)[tier]-.047*abs(slot)
            angle=.24*slot
            rotation=np.array([[cos(angle),0,sin(angle)],[0,1,0],[-sin(angle),0,cos(angle)]])
            points[:]=(points-center)@rotation.T*size+[cx,cy,cz]
            ns[:]=ns@rotation.T
            bounds.append((points.min(0),points.max(0)))
            label='Crest'+str(len(bounds)-1)
            secondary_joint(label,'Head',(cx,cy,cz))
            ids=np.split(read(attrs['JOINTS_0']),9)[len(bounds)-1]
            ids[:]=j.index(bone(label))
            def local(dx,dy,dz):
                return (cx+dx*cos(angle)+dz*sin(angle),cy+dy,cz+dz*cos(angle)-dx*sin(angle)),{label:1}
            def collar(t,k):
                a=tau*k
                r=.043+.028*(1-t)**2+.004*cos(12*a)
                return local(r*sin(a),-.144+.086*t,r*cos(a)-.013)
            surface(leather,6,24,collar)
            def diadem(t,k):
                theta=k*tau
                r=(.069-.032*t+.004*cos(16*theta)+.005*sin(pi*3*t))*size/.87
                return local(r*sin(theta),(.047+.046*t+.011*cos(8*theta)*t)*size/.87,.014+r*cos(theta))
            surface(gold,9,48,diadem)
            surface(red,8,12,lambda t,k:local(.012*sin(pi*t)*cos(tau*k),.061+.017*cos(pi*t),.082*size/.87+.01*sin(pi*t)*sin(tau*k)))
        read(attrs['POSITION'])[:]=x
        read(attrs['NORMAL'])[:]=normals
        for i,(lo,hi) in enumerate(bounds):
            for other_lo,other_hi in bounds[:i]:
                assert np.any(hi<other_lo) or np.any(other_hi<lo), 'Secondary head bounds intersect'
        acc=d['accessors'][attrs['POSITION']]
        acc.update(min=x.min(0).tolist(),max=x.max(0).tolist())
        # A continuous fluted gorget replaces the radial support rods.
        for width,base,top,depth in [(.435,1.53,1.88,-.184),(.329,1.81,2.07,-.22),(.105,2.01,2.245,-.23)]:
            def mantle(t,k,lift=0):
                a=tau*k
                r=.054+.015*sin(pi*t)+.006*cos(22*a)+lift
                return (width*(.68+.32*t)*sin(a),base+(top-base)*t-.05*sin(a)**2,
                        depth+r*cos(a)+.061*(1-t)),{'Head':1}
            surface(leather,10,84,mantle)
            for h in (.15,.83):
                surface(gold,3,84,lambda t,k:mantle(h+.065*t,k,.003))
        # Remove the hidden prototype sword triangles. The gameplay blade is a socket component.
        del mesh[2:]
    gear(gold,red,cloth,leather)
    for mat,vs in verts.items():
        if not vs:continue
        geo=bpy.data.meshes.new(d['materials'][mat]['name'])
        geo.from_pydata([v[0] for v in vs],[],faces[mat])
        geo.update()
        bm=bmesh.new();bm.from_mesh(geo)
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
        bm.to_mesh(geo);bm.free()
        geo.calc_loop_triangles()
        weights=[];ids=[]
        for _,w,_ in vs:
            ids.append(([j.index(bone(k)) for k in w]+[0]*4)[:4])
            weights.append((list(w.values())+[0]*4)[:4])
        attrs=dict(POSITION=put([v.co[:] for v in geo.vertices],'VEC3'),NORMAL=put([v.normal[:] for v in geo.vertices],'VEC3'),TEXCOORD_0=put([v[2] for v in vs],'VEC2'),JOINTS_0=put(ids,'VEC4',5123),WEIGHTS_0=put(weights,'VEC4'))
        mesh.append(dict(attributes=attrs,material=mat,indices=put([i for tri in geo.loop_triangles for i in tri.vertices],'SCALAR',5125)))
exec(Path('Scripts/Blender/royal_gear.py').read_text(encoding='utf-8-sig'))
for hero in choices:
    name='Ravana' if hero in ('Kumbhakarna','Ravana') else 'Rama'
    load(name)
    n[65]['name']=hero
    if hero=='Hanuman':
        del mesh[1:]
    verts={};faces={}
    sculpt()
    if '--check-geometry' in sys.argv:
        for primitive in mesh:
            attrs=primitive['attributes']
            positions=read(attrs['POSITION'])
            weights=read(attrs['WEIGHTS_0'])
            assert np.isfinite(positions).all() and np.isfinite(read(attrs['NORMAL'])).all()
            assert np.allclose(weights.sum(axis=1),1,atol=1e-4) and weights.min()>=0
            assert read(attrs['JOINTS_0']).max()<len(j)
            assert read(primitive['indices']).max()<len(positions)
        print('Geometry OK',hero,sum(len(read(p['attributes']['POSITION'])) for p in mesh),'vertices')
        continue
    # Recenter travelling Mixamo tracks, since Duel owns world-space movement.
    for anim in d['animations']:
        for c in anim['channels']:
            if c['target']==dict(node=64,path='translation'):
                v=read(anim['samplers'][c['sampler']]['output'])
                v[:,:2]=n[64]['translation'][:2]
    add_motion()
    sway()
    print('GENERATED',hero,len(j),len(d['animations']),flush=True)
    b.extend(bytes(-len(b)%4))
    d['buffers'][0]['byteLength']=len(b)
    header=json.dumps(d,separators=(',',':')).encode()
    header+=b' '*(-len(header)%4)
    Path('Build/'+hero+'Royal.glb').write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(header)+len(b),len(header),b'JSON')+header+struct.pack('<I4s',len(b),b'BIN\0')+b)
