"""Create local analytic light sprites for the Lanka duel."""
import unreal as u
ed=u.MaterialEditingLibrary
lib=u.EditorAssetLibrary
folder='/Game/Lanka/Materials'
for name,color in [('SolarVeil','1.0,.34,.055'),('MoonVeil','.06,.52,1.'),('CrimsonVeil','1.,.055,.013'),('SolarSeal','1.,.45,.095'),('MoonSeal','.06,.60,1.'),('CrimsonSeal','1.,.09,.023')]:
    path=folder+'/'+name
    mat=lib.load_asset(path) if lib.does_asset_exist(path) else u.AssetToolsHelpers.get_asset_tools().create_asset(name,folder,u.Material,u.MaterialFactoryNew())
    ed.delete_all_material_expressions(mat)
    mat.set_editor_property('blend_mode',u.BlendMode.BLEND_ADDITIVE)
    mat.set_editor_property('shading_model',u.MaterialShadingModel.MSM_UNLIT)
    mat.set_editor_property('two_sided',True)
    ed.set_material_usage(mat,u.MaterialUsage.MATUSAGE_INSTANCED_STATIC_MESHES)
    n=ed.create_material_expression(mat,u.MaterialExpressionCustom,-400,0)
    inputs=[]
    for label in ['Coord','Clock']:
        item=u.CustomInput()
        item.set_editor_property('input_name',label)
        inputs.append(item)
    n.set_editor_property('inputs',inputs)
    n.set_editor_property('output_type',u.CustomMaterialOutputType.CMOT_FLOAT3)
    code="""float2 v=2.*Coord-1.;
float r=length(v);
float a=atan2(v.y,v.x+.00001);
float3 tint=float3(COLOR);
""".replace('COLOR',color)
    if name.endswith('Seal'):
        code+="""
float angle=a+Clock*.52;
float strokeWidth=max(.002,fwidth(r)*.65);
float arc=abs(r-.814);
float petals=abs(r-.595-.163*cos(12.*angle));
float arc2=abs(r-.89);
float k=exp(-arc/strokeWidth)+exp(-arc2/strokeWidth)*(.24+.76*pow(abs(cos(36.*angle)),10.));
k+=.85*exp(-petals/strokeWidth)+.45*exp(-abs(r-.485-.073*cos(12.*angle))/strokeWidth);
k+=.85*exp(-abs(r-.84)/.045)*pow(abs(cos(a*9.-Clock)),22.);
return tint*(1.65*k+.15*exp(-arc*17.))*saturate((1.-r)*12.);
"""
    else:
        code+="""
float halo=exp(-6.*r*r)*.16+exp(-7.*r)*1.3;
float rays=pow(abs(sin(a*4.+Clock*.33)),38.)*exp(-10.*r);
return (tint*(halo+.84*rays)+float3(1.,.85,.56)*exp(-90.*r*r))*saturate(1.-r*r);
"""
    n.set_editor_property('code',code)
    for i,(label,kind) in enumerate([('Coord',u.MaterialExpressionTextureCoordinate),('Clock',u.MaterialExpressionTime)]):
        assert ed.connect_material_expressions(ed.create_material_expression(mat,kind,-700,200*i),'',n,label)
    assert ed.connect_material_property(n,'',u.MaterialProperty.MP_EMISSIVE_COLOR)
    assert lib.save_loaded_asset(mat,False)
