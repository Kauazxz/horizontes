"""Generate the player-facing catalog from the shipped data."""
import json
from pathlib import Path

root = Path(__file__).resolve().parents[1]
def read(name):
    return json.loads((root / 'data' / f'{name}.json').read_text(encoding='utf-8-sig'))
eras, units, buildings, technologies, civilizations = [read(name) for name in ['eras', 'units', 'buildings', 'technologies', 'civilizations']]
def price(cost):
    return ' + '.join(f'{value:g} {resource}' for resource, value in cost.items()) or 'Sem custo'
lines = ['# Catálogo do Horizontes 0.5', '', 'Valores básicos do modo Padrão, antes de bônus e melhorias. As tropas anteriores continuam existindo; modernize suas linhas nos edifícios militares. As imagens de várias unidades compartilham modelos.', '']
for era in eras:
    lines += [f"## {era['id']+1:02d}. {era['name']}", '', era['theme'], '', f"Avanço: {price(era['cost'])}; {era['time']} segundos. Resistência dos edifícios: ×{era['building_strength']:g}.", '', '| Unidade desbloqueada | Produção | Custo básico | Moderniza para |', '|---|---|---|---|']
    for key, unit in units.items():
        if unit['era'] == era['id']:
            successor = units.get(unit.get('upgrade_to'), {}).get('name', '—')
            lines.append(f"| {unit['name']} | {buildings[unit['building']]['name']} | {price(unit['cost'])} | {successor} |")
    lines += ['', 'Construções liberadas: ' + ', '.join(item['name'] for item in buildings.values() if item['era'] == era['id']) + '.', '', 'Pesquisas liberadas: ' + (', '.join(item['name'] for item in technologies.values() if item['era'] == era['id']) or 'Nenhuma pesquisa adicional') + '.', '']
lines += ['## Civilizações', '', 'A árvore principal é compartilhada. Consulte os bônus detalhados em Civilizações e bônus no menu.', '']
lines += ['- ' + value['name'] for value in civilizations.values()]
(root / 'docs' / 'catalogo-0.5.md').write_text('\n'.join(lines) + '\n', encoding='utf-8')
print('Catalogo atualizado: docs/catalogo-0.5.md')
