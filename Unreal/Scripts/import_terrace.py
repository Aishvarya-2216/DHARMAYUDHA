from pathlib import Path
import unreal as ue
project=Path(ue.Paths.convert_relative_path_to_full(ue.Paths.project_dir()))
# Reuse the project's existing scanned stone and material graph helpers only.
source=(project/'Scripts/import_content.py').read_text(encoding='utf-8-sig')
exec(source[:source.index('def matte(')])
for path in (project/'Build/Terrace').glob('*.fbx'):
    imported=import_asset(path,'/Game/Lanka/Terrace',path.stem)
    for obj in imported:
        if isinstance(obj,ue.StaticMesh):
            ue.log('TERRACE '+obj.get_path_name()+' '+str(obj.get_bounds().box_extent))
material('CourtSlate',(0,0,0),.36,floor=True,tint=(.28,.32,.40),tiling=(.8,.8))
material('CarvedBasalt',(0,0,0),.55,floor=True,tint=(.39,.27,.20),tiling=(1.6,1.6))
material('BurnishedBrass',(.68,.365,.105),.33,.55)
brass=library.load_asset('/Game/Lanka/Materials/BurnishedBrass')
brass.set_editor_property('two_sided',True)
library.save_loaded_asset(brass)
material('TempleBronze',(.42,.185,.047),.28,.66)
# A small unlit additive material on crossed planes. Time is independent of Duel.
name='LivingFlame'
folder='/Game/Lanka/Materials'
path=folder+'/'+name
fire=library.load_asset(path) if library.does_asset_exist(path) else assets.create_asset(name,folder,ue.Material,ue.MaterialFactoryNew())
edit=ue.MaterialEditingLibrary
edit.delete_all_material_expressions(fire)
fire.set_editor_property('two_sided',True)
fire.set_editor_property('used_with_instanced_static_meshes',True)
fire.set_editor_property('blend_mode',ue.BlendMode.BLEND_ADDITIVE)
fire.set_editor_property('shading_model',ue.MaterialShadingModel.MSM_UNLIT)
node=edit.create_material_expression(fire,ue.MaterialExpressionCustom,-420,0)
node.set_editor_property('output_type',ue.CustomMaterialOutputType.CMOT_FLOAT3)
inputs=[]
for key in ['UV','Clock','Seed']:
    inp=ue.CustomInput()
    inp.set_editor_property('input_name',key)
    inputs.append(inp)
node.set_editor_property('inputs',inputs)
node.set_editor_property('code',r"""
float t=Clock*1.55+Seed*17.0;
float2 p=float2(UV.x*2-1,1-UV.y);
float h=saturate(p.y);
float x=p.x + h*(.12*sin(t*3.7-h*8)+.08*cos(h*11-t*5));
float2 q=float2(x*3.4,h*4.8-t*2.2);
float n=0;
float amp=.54;
[unroll] for(int k=0;k<4;k++){
    float2 b=floor(q), f=frac(q);
    f=f*f*(3.-2.*f);
    float4 d=dot(b,float2(127.1,311.7))+float4(0,127.1,311.7,438.8);
    float4 a=frac(sin(d)*43758.5453);
    n+=amp*lerp(lerp(a.x,a.y,f.x),lerp(a.z,a.w,f.x),f.y);
    q=q*2.07+float2(5.4,t*.37);
    amp*=.51;
}
float v=saturate((n*1.15+.31-h*.93-abs(x)*(.87+h)) * 1.8);
float falloff=smoothstep(0,.14,h)*(1.-smoothstep(.72,.99,h))*(1.-smoothstep(.68,.97,abs(x)));
float3 colour=lerp(float3(1.4,.075,.008),float3(4.5,1.6,.09),smoothstep(.22,.89,v));
colour+=float3(1.6,1.65,1.05)*smoothstep(.86,1.,v);
return colour * v*v*falloff;
""")
for i,(label,kind) in enumerate([('UV',ue.MaterialExpressionTextureCoordinate),('Clock',ue.MaterialExpressionTime),('Seed',ue.MaterialExpressionPerInstanceRandom)]):
    source_node=edit.create_material_expression(fire,kind,-850,i*180)
    assert edit.connect_material_expressions(source_node,'',node,label),label
assert edit.connect_material_property(node,'',ue.MaterialProperty.MP_EMISSIVE_COLOR)
library.save_loaded_asset(fire)
