"""Fetch licensed model files from their public, credited source pages."""
from pathlib import Path
from urllib.request import Request, urlopen
from concurrent.futures import ThreadPoolExecutor
import re, json

root=Path(__file__).resolve().parents[1]
assets={
 'town_early':('EEojbRn1eX','Quaternius','CC0 1.0'),
 'town_stone':('CoERW5nFdE','Quaternius','CC0 1.0'),
 'town_medieval':('cuQuFJEIfH','Quaternius','CC0 1.0'),
 'town_imperial':('76GTkSh4KM','Quaternius','CC0 1.0'),
 'temple_early':('HVg79yHQTm','Quaternius','CC0 1.0'),
 'temple_stone':('JsZnPztvRl','Quaternius','CC0 1.0'),
 'temple_medieval':('CE2Mn7lh6A','Quaternius','CC0 1.0'),
 'barracks_early':('a1C1L8gJTX','Quaternius','CC0 1.0'),
 'barracks_stone':('lnyADheSvA','Quaternius','CC0 1.0'),
 'barracks_medieval':('dvlksXgxWc','Quaternius','CC0 1.0'),
 'barracks_imperial':('UXCOwRBSxx','Quaternius','CC0 1.0'),
 'archery_early':('FD3GBkVOyX','Quaternius','CC0 1.0'),
 'archery_medieval':('XYe1bbeUv9','Quaternius','CC0 1.0'),
 'farm_dirt':('8BQFbUMOeC','Quaternius','CC0 1.0'),
 'crops':('Ro6K0Yg7mx','Quaternius','CC0 1.0'),
 'storage_early':('BsTn4bKSGb','Quaternius','CC0 1.0'),
 'storage_stone':('d2ZQWcuhwR','Quaternius','CC0 1.0'),
 'fortress_early':('cwWP6GkoJc','Quaternius','CC0 1.0'),
 'fortress_medieval':('3r6gq3ow6O','Quaternius','CC0 1.0'),
 'gate_early':('SiSjNL8GtO','Quaternius','CC0 1.0'),
 'gate_medieval':('tKTchdiQzV','Quaternius','CC0 1.0'),
 'tower_stone':('dJLAD6p90F','Quaternius','CC0 1.0'),
 'house_stone':('oJJIRwv6Bo','Quaternius','CC0 1.0'),
 'house_medieval':('YlADpCJU8U','Quaternius','CC0 1.0'),
 'monument':('QBTCfwOTsY','Quaternius','CC0 1.0'),
 'dock_medieval':('F7twMHWPXY','Quaternius','CC0 1.0'),
 'mech_assault':('D5wW2jDO42','Quaternius','CC0 1.0'),
 'mech_siege':('tLs9mFVCSU','Quaternius','CC0 1.0'),
 'robot_support':('QCm7qe9uNJ','Quaternius','CC0 1.0'),
 'helicopter':('eb7b31pjGtQ','jeremy','CC-BY 3.0'),
 'biplane':('6OgsLgd7vKM','vrlab development','CC-BY 3.0'),
 'cannon':('qIAvoaawib','Quaternius','CC0 1.0'),
 'catapult':('9ahVI0EijEi','Poly by Google','CC-BY 3.0'),
 'submarine':('7-3Vgg6rR4j','Poly by Google','CC-BY 3.0'),
 'future_long':('X8671Q8mNc','Quaternius','CC0 1.0'),
 'future_round':('VQF43DYGQO','Quaternius','CC0 1.0'),
 'future_house':('w8v6HfZzpE','Quaternius','CC0 1.0'),
 'future_pod':('npP0RG1MR3','Quaternius','CC0 1.0'),
 'future_large':('UyH95ZAeJ2','Quaternius','CC0 1.0'),
 'future_dome':('T7Ge6maWq4','Quaternius','CC0 1.0'),
 'radar':('V7XQDxF8JC','Quaternius','CC0 1.0'),
 'solar':('ah89Y79JdT','Quaternius','CC0 1.0'),
}
destination=root/'assets/models/epochs'
destination.mkdir(parents=True,exist_ok=True)
def fetch(item):
    name,(ident,author,license)=item
    page='https://poly.pizza/m/'+ident
    html=urlopen(Request(page,headers={'User-Agent':'Mozilla/5.0'}),timeout=30).read().decode()
    assert ('CC0' in html if license=='CC0 1.0' else 'Attribution' in html), f'License not found: {page}'
    model=re.search(r'https://static\.poly\.pizza/[^"<> &]+\.glb',html).group(0)
    target=destination/(name+'.glb')
    if not target.exists(): target.write_bytes(urlopen(model,timeout=45).read())
    assert target.read_bytes()[:4]==b'glTF', f'Not a model: {name}'
    print(name,target.stat().st_size,flush=True)
    return {'file':'models/epochs/'+name+'.glb','source':page,'author':author,'license':license,'changes':'Normalized size; reused in original unit and building compositions.'}
with ThreadPoolExecutor(max_workers=4) as pool: manifest=list(pool.map(fetch,assets.items()))
(root/'assets/epoch-art-sources.json').write_text(json.dumps(manifest,indent=2,ensure_ascii=False)+'\n',encoding='utf-8')
lines=['# Modelos adicionais das eras','', 'Licenças: CC0 1.0 https://creativecommons.org/publicdomain/zero/1.0/ ; CC-BY 3.0 https://creativecommons.org/licenses/by/3.0/ .','', 'Modelos normalizados em escala e usados em composições originais.','']
for item in manifest: lines.append(f"- {item['file']}: {item['author']}, {item['license']}. {item['source']}")
(root/'assets/LICENSE-epoch-art.md').write_text('\n'.join(lines)+'\n',encoding='utf-8')
