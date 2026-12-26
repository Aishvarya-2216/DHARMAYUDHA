from pathlib import Path
import unreal as ue
project=Path(ue.Paths.convert_relative_path_to_full(ue.Paths.project_dir()))
source=(project/'Scripts/import_content.py').read_text(encoding='utf-8-sig')
exec(source[:source.index('for name, required in')])
for texture in import_asset(project.parent/'LankaRoyalCourt.png','/Game/Lanka/Textures','LankaRoyalCourt'):
    if isinstance(texture,ue.Texture2D):
        texture.set_editor_property('srgb',True)
        library.save_loaded_asset(texture)
matte('RoyalCourtSkyline','LankaRoyalCourt',.88)
material('DampSlate',(0,0,0),.24,floor=True,tint=(.46,.47,.52),tiling=(.85,.85))
