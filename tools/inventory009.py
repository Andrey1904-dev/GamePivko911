"""Static inventory for GLB surfaces, embedded images and procedural material calls."""
from pathlib import Path
import struct,json,re,collections
from PIL import Image
rows=[]
for path in sorted(Path('assets/glb').glob('*.glb')):
    with path.open('rb') as f:
        f.seek(12)
        length,kind=struct.unpack('<I4s',f.read(8))
        assert kind==b'JSON'
        model=json.loads(f.read(length))
    mats=model.get('materials',[])
    rows.append({'model':path.name,'materials':[{'name':m.get('name'),'roughness':m['pbrMetallicRoughness'].get('roughnessFactor',1),'metallic':m['pbrMetallicRoughness'].get('metallicFactor',1),'albedo_texture':m['pbrMetallicRoughness'].get('baseColorTexture'),'normal':m.get('normalTexture')} for m in mats], 'images':model.get('images',[]),'primitives_with_uv':sum('TEXCOORD_0' in p['attributes'] for m in model['meshes'] for p in m['primitives'])})
files={}
for p in sorted(Path('assets/materials').glob('*')):
    if p.suffix in ('.png','.jpg'):
        with Image.open(p) as im: files[p.name]=[im.size,p.stat().st_size]
palette={}
for p in sorted(Path('scenes').rglob('*.gd'))+list(Path('scripts/interaction').glob('*.gd')):
    palette[str(p)]=sorted(set(re.findall(r'"([0-9a-f]{6}(?:[0-9a-f]{2})?|oak|wash|cement|wall|tile)"',p.read_text())))
Path('docs/MATERIALS009.json').write_text(json.dumps({'files':files,'models':rows,'scene_palette_literals':palette},ensure_ascii=False,indent=1)+'\n')
print(len(rows),sum(len(row['materials']) for row in rows),len(files))
