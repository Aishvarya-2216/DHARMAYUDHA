"""Read the active local Monolith editor index. No changes to the editor or its assets."""
import json, urllib.request
from pathlib import Path

out = Path(__file__).resolve().parents[1] / 'Build'

def query(path):
    args = dict(action='get_asset_details', params=dict(package_path=path))
    params = dict(name='project_query', arguments=args)
    data = json.dumps(dict(jsonrpc='2.0', id=1, method='tools/call', params=params)).encode()
    request = urllib.request.Request('http://127.0.0.1:9316/mcp', data=data,
                                     headers={'Content-Type':'application/json'})
    with urllib.request.urlopen(request, timeout=15) as response:
        result = json.load(response)
    if 'error' in result:
        raise RuntimeError(result['error'])
    return json.loads(result['result']['content'][0]['text'])

if __name__ == '__main__':
    paths = {r['package']:r['type'] for r in json.loads((out/'ProductionSources.json').read_text())}
    paths['/Game/Lanka/Lanka'] = 'World'
    reports = {}
    for path, kind in paths.items():
        obj = query(path)
        asset = obj.get('asset', {})
        reports[path] = dict(match=asset.get('asset_class') == kind and asset.get('package_path') == path,
                             expected=kind, actual=asset.get('asset_class'), error=obj.get('error'))
    (out/'MonolithSources.json').write_text(json.dumps(reports, indent=2))
    print(sum(r['match'] for r in reports.values()), 'of', len(paths), 'unique packages match')
    if not all(r['match'] for r in reports.values()):
        raise SystemExit('Monolith index incomplete')
