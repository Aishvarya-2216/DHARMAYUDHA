import unreal, os

out = r'C:\Users\aish1\AppData\Local\Temp\kilo\verify_results.txt'
lines = []
reg = unreal.AssetRegistryHelpers.get_asset_registry()
fighters = reg.get_assets_by_path('/Game/Fighters', True, False)
lines.append('FIGHTERS_ASSETS %d' % len(fighters))
for m in fighters[:100]:
    lines.append('F ' + str(m.package_name))
all_assets = reg.get_all_assets()
hits = [a for a in all_assets if 'Rama' in str(a.package_name) or 'Ravana' in str(a.package_name)]
lines.append('ALL_HITS %d' % len(hits))
for a in hits[:100]:
    lines.append('HIT ' + str(a.package_name) + ' class=' + str(a.asset_class))
with open(out, 'w', encoding='utf-8') as f:
    f.write('\n'.join(lines) + '\n')
print('WROTE', out)