# Executed in duel_fighters.py's generation context. All measurements in metres.
choices={
 'Rama':'Sunshot HunterStep Earthbreaker',
 'Ravana':'KingsCut ReturnCut RoyalAdvance WarGuard Earthbreaker',
 'Hanuman':'WindGuard WindStep WindLeap GadaArc GadaReturn MountainFall',
 'Kumbhakarna':'TitanGuard TitanClout TitanSlam IronFist IronGuard',
 'Lakshmana':'PrinceGuard PrinceStep PrinceCut Sunshot',
 'Meghnad':'ShadeGuard ShadeCut SnareCast Sunshot'}
def secondary_joint(label,parent,point):
    parent_id=bone(parent)
    i=len(n)
    local=np.linalg.inv(world(parent_id))@np.array([*point,1])
    n.append({'name':'mixamorig:'+label,'translation':local[:3].tolist()})
    n[parent_id].setdefault('children',[]).append(i)
    parents[i]=parent_id
    j.append(i)
    skin=d['skins'][0]
    inv=read(skin['inverseBindMatrices']).copy().tolist()
    inv.append(np.linalg.inv(world(i)).T.flatten().tolist())
    skin['inverseBindMatrices']=put(inv,'MAT4')
    return i

def gear(gold,red,cloth,leather):
    if hero in ('Rama','Ravana'):return
    titan=hero=='Kumbhakarna'
    wind=hero=='Hanuman'
    prince=hero=='Lakshmana'
    shade=hero=='Meghnad'
    def palette(mat,color):
        d['materials'][mat]['pbrMetallicRoughness']['baseColorFactor']=[*color,1]
    palette(cloth,{'Lakshmana':(.04,.32,.22),'Meghnad':(.12,.032,.22),'Hanuman':(.83,.117,.009),'Kumbhakarna':(.34,.013,.009)}[hero])
    palette(leather,(.022,.019,.052) if shade else (.118,.045,.013))
    def ell(mat,loc,r,label,flutes=0):
        def vertex(t,k):
            a=tau*k
            rr=sin(pi*t)*(1+.045*cos(flutes*a))
            return tuple(loc[l]+r[l]*q for l,q in enumerate((rr*sin(a),cos(pi*t),rr*cos(a)))),{label:1}
        surface(mat,12,32,vertex)
    # Reinforce hero silhouettes independently of material variation.
    points=read(mesh[0]['attributes']['POSITION'])
    if titan:
        del mesh[1:]
        points[:,0]*=1+.20*np.exp(-((points[:,1]-1.44)/.33)**2)*np.exp(-(points[:,0]/.51)**4)
        points[:,2]+=.112*np.exp(-((points[:,1]-1.37)/.28)**2)*np.clip(points[:,2]*14,0,1)
    if wind or shade:
        points[:,0]*=1+.115*np.exp(-((points[:,1]-1.36)/.20)**2)*np.exp(-(points[:,0]/.32)**4)
    if prince:
        points[:,0]*=1-.08*np.exp(-((points[:,1]-1.64)/.12)**2)
    # Layered lamellar shoulder pads with gilded rolled edges.
    for side,sign in [('Left',1),('Right',-1)]:
        joint=side+'Arm'
        anchor=Vector(world(bone(joint))[:3,3])
        for tier in range(1 if prince else 3):
            r=(.152 if titan else .116)-tier*.012
            def pad(t,k,bias=0):
                a=tau*k
                arc=.18+1.64*t
                q=r+.004*cos(12*a)+bias
                return anchor+Vector((sign*(.044+tier*.041)+q*sin(arc)*sin(a),.02-tier*.013+q*cos(arc),q*sin(arc)*cos(a))),{joint:1}
            surface(gold if wind else leather,9,44,pad)
            surface(gold,2,44,lambda t,k:pad(.87+.13*t,k,.004))
        mid=Vector(world(bone(side+'ForeArm'))[:3,3])
        hand=Vector(world(bone(side+'Hand'))[:3,3])
        for t in (.55,.66,.80):
            tube(gold,mid.lerp(hand,t),mid.lerp(hand,t+.06),.066 if titan else .053,side+'ForeArm',28)
    # Hammered metal circlet, peaked diadem and cabochon.
    cy=1.982 if titan else 1.739
    cz=-.051 if titan else .005
    radius=.139 if titan else .111
    def circlet(t,k,bias=0):
        a=tau*k
        rise=.094 if prince or titan else .204
        r=radius*(1-(.55 if wind else .31)*t+.08*sin(t*3*pi))+.004*cos(20*a)+bias
        return (r*sin(a),cy+(.026*cos(6*a)+rise)*t,cz+r*1.07*cos(a)),{'Head':1}
    surface(gold if not shade else leather,18,72,circlet)
    for h in [0,.21,.78]:surface(gold,2,72,lambda t,k:circlet(h+.09*t,k,.003))
    ell(red,(0,cy+.043,cz+radius*1.14),(.024,.035,.013),'Head')
    if not titan:
        # Each torso panel follows the chest, waist and hip, not a rigid breastplate.
        for row in range(5 if shade else 2):
            def panel(t,k,bias=0):
                a=(k-.5)*2.75
                h=(row+t)*.062
                r=.20+.055*h+.005*cos(15*a)+bias
                return (r*sin(a),1.17+h+.064*abs(sin(a)),.031+.71*r*cos(a)),{'Spine1':1-h*2,'Spine2':h*2}
            surface(leather if shade else cloth,5,42,panel)
            surface(gold,2,42,lambda t,k:panel(t*.12,k,.004))
    if titan:
        for side in [-1,1]:
            ell(gold,(side*.147,1.884,-.043),(.038,.061,.028),'Head',9)
        for layer in range(3):
            surface(cloth,7,70,lambda t,k:(((.268+.025*t)*sin(tau*k),1.16-.078*layer+.098*t+.061*sin(tau*k),.02+.237*cos(tau*k)),{'Hips':1}))
    if wind:
        ell(gold,(0,1.951,0),(.049,.049,.049),'Head',14)
        # Muzzle, cheek ruffs, ears and nose.
        for side in [-1,1]:
            ell(leather,(side*.084,1.655,.017),(.046,.086,.084),'Head',10)
            ell(red,(side*.118,1.677,.009),(.037,.046,.028),'Head')
        ell(cloth,(0,1.615,.104),(.082,.048,.053),'Head')
        ell(leather,(0,1.65,.142),(.037,.017,.022),'Head')
        tube(leather,(-.038,1.61,.15),(.038,1.61,.15),.004,'Head')
        path=[(0,1.08,-.09),(0,.93,-.30),(.04,.88,-.51),(.09,1.,-.71),(.11,1.21,-.76),(.09,1.38,-.70),(.07,1.39,-.57)]
        for i,(a,z) in enumerate(zip(path,path[1:])):
            label='Tail'+str(i)
            secondary_joint(label,'Hips' if not i else 'Tail'+str(i-1),a)
            tube(leather,a,z,.036-i*.003,label,18)
            ell(leather,a,(.036-i*.003,)*3,label)
            if i in (1,4):tube(gold,a,Vector(a).lerp(Vector(z),.15),.041-i*.003,label,18)
        ell(leather,path[-1],(.044,.061,.052),label,10)
        # Gada is bound to the palm. Its shaft runs across the curled fingers.
        palm=Vector(world(bone('RightHand'))[:3,3]).lerp(Vector(world(bone('RightHandMiddle1'))[:3,3]),.78)
        axis=Vector((0,0,1))
        tube(gold,palm-axis*.23,palm+axis*.855,.022,'RightHand',24)
        for i in range(7):
            tube(leather,palm-axis*(.21-.05*i),palm-axis*(.184-.05*i),.024,'RightHand')
        for h,r in [(-.228,.044),(.605,.049),(.766,.149),(.924,.036)]:
            ell(gold,palm+axis*h,(r,r*1.09,r),'RightHand',16)
        tube(red,palm+axis*.746,palm+axis*.78,.155,'RightHand',40)

def sway():
    for anim in d['animations']:
        duration=max(d['accessors'][s['input']]['max'][0] for s in anim['samplers'])
        steps=max(8,round(duration*15))
        for i in range(6 if hero=='Hanuman' else 9 if hero=='Ravana' else 0):
            joint=bone(('Tail' if hero=='Hanuman' else 'Crest')+str(i))
            axis=Vector((0,0,1)) if hero=='Hanuman' else Vector((0,1,0))
            vals=[]
            for t in np.linspace(0,1,steps+1):
                q=Quaternion(axis,(.083 if hero=='Hanuman' else .056)*sin(t*tau+i*.83))
                vals.append([q.x,q.y,q.z,q.w])
            anim['channels'].append(dict(sampler=len(anim['samplers']),target=dict(node=joint,path='rotation')))
            anim['samplers'].append(dict(input=put(np.linspace(0,duration,steps+1),'SCALAR'),output=put(vals,'VEC4'),interpolation='LINEAR'))
