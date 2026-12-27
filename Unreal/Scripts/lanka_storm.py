"""Build the terrace and combat materials in the existing UE project."""
import unreal as u
ed=u.MaterialEditingLibrary
lib=u.EditorAssetLibrary
folder='/Game/Lanka/Materials'
def create(name,fx=True):
    path=folder+'/'+name
    m=lib.load_asset(path) if lib.does_asset_exist(path) else u.AssetToolsHelpers.get_asset_tools().create_asset(name,folder,u.Material,u.MaterialFactoryNew())
    ed.delete_all_material_expressions(m)
    if fx:
        m.set_editor_property('blend_mode',u.BlendMode.BLEND_ADDITIVE)
        m.set_editor_property('shading_model',u.MaterialShadingModel.MSM_UNLIT)
        m.set_editor_property('two_sided',True)
    ed.set_material_usage(m,u.MaterialUsage.MATUSAGE_INSTANCED_STATIC_MESHES)
    return m
def custom(prop,code,pins,kind,y):
    node=ed.create_material_expression(m,u.MaterialExpressionCustom,-360,y)
    inputs=[]
    for key,_,_ in pins:
        item=u.CustomInput()
        item.set_editor_property('input_name',key)
        inputs.append(item)
    node.set_editor_property('inputs',inputs)
    node.set_editor_property('output_type',kind)
    node.set_editor_property('code',code)
    for key,src,pin in pins:
        assert ed.connect_material_expressions(src,pin,node,key)
    assert ed.connect_material_property(node,'',prop)
vec=u.CustomMaterialOutputType.CMOT_FLOAT3
scalar=u.CustomMaterialOutputType.CMOT_FLOAT1
mp=u.MaterialProperty
m=create('RainSlate',False)
uv=ed.create_material_expression(m,u.MaterialExpressionTextureCoordinate,-1200,0)
for key in ['u_tiling','v_tiling']:uv.set_editor_property(key,.63)
def scan(name,normal,y):
    node=ed.create_material_expression(m,u.MaterialExpressionTextureSample,-870,y)
    node.set_editor_property('texture',lib.load_asset('/Game/Lanka/Textures/'+name))
    node.set_editor_property('sampler_type',u.MaterialSamplerType.SAMPLERTYPE_NORMAL if normal else u.MaterialSamplerType.SAMPLERTYPE_COLOR)
    assert ed.connect_material_expressions(uv,'',node,'UVs')
    return node
diffuse=scan('StoneDiffuse',False,0)
normal=scan('StoneNormal',True,380)
pins=[('Albedo',diffuse,'RGB')]
custom(mp.MP_BASE_COLOR,'return Albedo*float3(.18,.22,.285);',pins,vec,0)
custom(mp.MP_ROUGHNESS,'return lerp(.44,.13,smoothstep(.065,.19,dot(Albedo,float3(.3,.55,.15))));',pins,scalar,220)
custom(mp.MP_NORMAL,'return normalize(float3(Nrm.xy*.82,Nrm.z));',[('Nrm',normal,'RGB')],vec,440)
assert lib.save_loaded_asset(m,False)
for prefix,tint in [('Solar','1.,.365,.042'),('Moon','.025,.48,1.'),('Crimson','1.,.045,.008')]:
    for shape in ['Wake','Burst']:
        m=create(prefix+shape)
        uv=ed.create_material_expression(m,u.MaterialExpressionTextureCoordinate,-800,0)
        time=ed.create_material_expression(m,u.MaterialExpressionTime,-800,180)
        code='float3 tint=float3('+tint+'); float2 p=UV*2.-1.;\n'
        if shape=='Wake':
            code+="""
float x=saturate(UV.x), y=p.y;
float t=Clock*9.;
float wave=sin(x*16.+t)*.13+sin(x*35.+t*1.7)*.055;
float f=0.;
[unroll] for(int i=0;i<5;i++){
 float h=(1.-x*x)*(.24*sin(x*11.-t+1.42*i)+wave+.15*(i-2));
 float d=abs(y-h);
 f+=exp(-d*75.)+.16*exp(-d*15.);
}
float core=exp(-abs(y)*68.)*x;
float mist=exp(-abs(y)*5.)*(.35+.23*sin(x*13.+t+y*17.));
return 4.5*(tint*(f+mist)+float3(1.,.84,.58)*core*3.)*smoothstep(0.,.48,x)*saturate((1.-abs(y))*8.)*saturate((1.-x)*50.);
"""
        else:
            code+="""
float r=length(p);
float a=atan2(p.y,p.x+.0001);
float spokes=pow(abs(cos(9.*a+.42*sin(a*13.+Clock*2.))),36.);
float d=abs(p.y-.19*p.x);
float beam=exp(-d*100.)*exp(-abs(p.x)*2.);
float flare=spokes*exp(-4.*r)*5.+exp(-r*6.);
return (tint*(flare+beam*1.8)+float3(1.,.8,.49)*exp(-r*17.)*7.)*saturate(1.-r*r);
"""
        custom(mp.MP_EMISSIVE_COLOR,code,[('UV',uv,''),('Clock',time,'')],vec,0)
        assert lib.save_loaded_asset(m,False)

# Layered smoke cards use moving breakup at two frequencies, with a soft perimeter.
for name in ['AmberSmoke','StairMist','SunShaft','CinderFan']:
    m=create(name)
    uv=ed.create_material_expression(m,u.MaterialExpressionTextureCoordinate,-800,0)
    time=ed.create_material_expression(m,u.MaterialExpressionTime,-800,180)
    code="""
float2 p=UV*2.-1.;
float y=1.-UV.y;
float2 q=float2(UV.x,UV.y);
float fade=smoothstep(0.,.18,y)*smoothstep(0.,.18,1.-y)*saturate((1.-abs(p.x))*6.);
"""
    if name=='SunShaft':
        code+="""
float x=(p.x-.38*p.y)/(1.15-.44*y);
float b=saturate(1.-abs(x));
float bands=pow(.5+.5*sin(x*16.+Clock*.23),5.)+.34*pow(.5+.5*sin(x*72.+Clock*.32),4.);
return float3(1.,.64,.29)*fade*b*b*(.035+.105*bands)*(.4+y);
"""
    elif name=='CinderFan':
        code+="""
float r=length(p);
float a=atan2(p.y,p.x+.00001);
float k=0.;
[unroll]for(int i=0;i<3;i++){
 float b=a+Clock*(.54+.17*i)+i*2.094;
 float d=abs(r-.67-.11*sin(3.*b+Clock)-.045*cos(8.*b));
 float f=pow(.5+.5*cos(b),4.);
 k+=f*(exp(-d*66.)+.3*exp(-d*17.));
}
float sparks=pow(abs(cos(67.*a+r*4.+Clock*.72)),72.)*exp(-abs(r-.8-.065*sin(a*23.+Clock))*62.);
return float3(1.,.41,.08)*(k*3.6+sparks*5.)*saturate((1.-r)*10.);
"""
    else:
        code+=('q.y+=Clock*.18; q.x+=.045*sin(y*8.+Clock);' if name=='AmberSmoke' else 'q.x+=Clock*.036; q.y+=.03*sin(q.x*8.+Clock*.4);')
        code+="""
q*=float2(5.,4.);
float cloud=0.;
[unroll]for(int i=0;i<4;i++){
 float2 g=floor(q), h=frac(q);
 h=h*h*(3.-2.*h);
 float4 hash4=frac(sin(dot(g,float2(37.,113.))+float4(0.,37.,113.,150.))*4375.545);
 cloud+=lerp(lerp(hash4.x,hash4.y,h.x),lerp(hash4.z,hash4.w,h.x),h.y)*exp2(-1.-i);
 q=q*2.1+float2(.21,.34);
}
"""
        if name=='AmberSmoke':
            code+="""
float plume=exp(-p.x*p.x*5./(.22+y))*smoothstep(.22,.82,cloud);
return lerp(float3(.92,.29,.055),float3(.11,.09,.08),y)*plume*fade*.95;
"""
        else:
            code+="""
return float3(.15,.19,.28)*fade*smoothstep(.12,.78,cloud)*exp(-p.y*p.y*3.)*.57;
"""
    custom(mp.MP_EMISSIVE_COLOR,code,[('UV',uv,''),('Clock',time,'')],vec,0)
    assert lib.save_loaded_asset(m,False)
