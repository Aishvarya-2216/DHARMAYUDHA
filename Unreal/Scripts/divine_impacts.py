import unreal as ue,json
from pathlib import Path
project=Path(ue.Paths.convert_relative_path_to_full(ue.Paths.project_dir()))
source=(project/'Scripts/import_content.py').read_text(encoding='utf-8-sig')
exec(source[:source.index('def matte(')])
for file in sorted((project/'Build/Divine').glob('Crest*.fbx')):
    assert import_asset(file,'/Game/Lanka/Divine',file.stem)
material('CrownFinish',(.4,.26,.14),.48,.18)
m=library.load_asset('/Game/Lanka/Materials/CrownFinish')
ed=ue.MaterialEditingLibrary
coord=ed.create_material_expression(m,ue.MaterialExpressionTextureCoordinate,-1150,0)
tex=ed.create_material_expression(m,ue.MaterialExpressionTextureSample,-860,0)
tex.set_editor_property('texture',library.load_asset('/Game/Champions/RavanaRoyal/Textures/warrior_king_3d_model_basecolor'))
custom=ed.create_material_expression(m,ue.MaterialExpressionCustom,-340,0)
pins=[]
for label in ('FaceColor','UV'):
    pin=ue.CustomInput()
    pin.set_editor_property('input_name',label)
    pins.append(pin)
custom.set_editor_property('inputs',pins)
custom.set_editor_property('output_type',ue.CustomMaterialOutputType.CMOT_FLOAT3)
custom.set_editor_property('code','return UV.x<1.5 ? FaceColor : UV.x<3. ? float3(.8,.38,.056) : UV.x<4. ? float3(.36,.012,.018) : float3(.14,.054,.019);')
assert ed.connect_material_expressions(tex,'RGB',custom,'FaceColor')
assert ed.connect_material_expressions(coord,'',custom,'UV')
assert ed.connect_material_property(custom,'',ue.MaterialProperty.MP_BASE_COLOR)
m.set_editor_property('two_sided',True)
library.save_loaded_asset(m,False)
catalog=json.loads((project/'Build/Library.json').read_text())
for pack,title,label in [('Free_Spells','NS_Free_Spells_Shockwave','GadaImpact'),('Free_Spells','NS_Free_Spells_Buff_Lightning','ThunderImpact'),('Free_Magic','NS_Free_Magic_Hit2','BindImpact'),('Fire_EXP_Vol01_Free','NS_Sub_EXP_Small_002','SolarImpact'),('NiagaraExamples','NS_Impact_Concrete','ShulaImpact')]:
    dest='/Game/Lanka/Production/'+label
    src,=[s for s in catalog[pack]['NiagaraSystem'] if s.endswith('/'+title)]
    obj=library.load_asset(dest) if library.does_asset_exist(dest) else library.duplicate_asset(src,dest)
    assert obj and library.save_loaded_asset(obj,False)
    ue.log_warning('EFFECT '+label)
