# 0.9.1 — Materiais, extratoras e energia: plano de implementação

**Objetivo:** tirar as jazidas avançadas do mapa da Terra e trocá-las por descoberta
na Universidade, extratoras com três níveis e um medidor de energia por território.

**Arquitetura:** as regras novas ficam num módulo próprio, `scripts/extraction_system.gd`
(funções estáticas que recebem a simulação, como o `aura_system.gd`), com os números em
`data/extraction.json`. O `expansion_simulation.gd` só delega: geração do mapa, tique de
um segundo, regra de construção, ordem de rede e IA.

**Base:** Godot 4.6, GDScript. Testes são scripts `SceneTree` em `tests/`, rodados por
`tools/test_release.ps1`. **Especificação:** `docs/PLANO-0.9.md`.

## Regras globais

- Números só em `data/extraction.json`; nenhum valor de regra fixo em script.
- `data/*.json` existentes são gerados por `tools/build_content.py` a partir da 0.4:
  não editar à mão. Ajustes de nome entram pelo `expansion_catalog.gd`.
- Energia nunca para um prédio; só a falta de comida para a extratora.
- Colônias mantêm jazidas e coleta à mão.
- Commits em nome de `Kauã Araujo de Souza <araujokaua8@gmail.com>`, sem linha de atribuição.

## Pontos de atenção na revisão

1. Extratora sem comida e depois com comida: tem de voltar sozinha, sem clique.
2. Era 8 com zero de carvão: nenhuma extratora pode parar por causa de energia.
3. Segunda extratora do mesmo material na mesma cidade: recusada, com motivo legível.
4. Partida salva com extratora de nível 2 e recarregada: nível e relógio preservados.
5. Cliente de rede melhora extratora: a ordem passa pela validação do anfitrião.

Cada ponto tem um teste em `tests/test_extraction09.gd`.

## Dados: `data/extraction.json`

```json
{
  "cycle": 20, "radius": 420, "dock_radius": 320,
  "yield": [8, 12, 16], "food_per_level": 4, "energy_per_extra_level": 1,
  "extractor_cost": {"madeira": 110, "pedra": 60},
  "level_costs": [{"madeira": 120, "pedra": 80}, {"madeira": 200, "ferro": 120, "ouro": 60}],
  "industry": {"era": 8, "energy": 2, "kinds": ["smelter", "refinery", "electronics", "factory", "cyber_factory"]},
  "generators": {
    "water_wheel": {"name": "Roda d'água", "era": 4, "output": 4, "shore": true, "cost": {"madeira": 140, "pedra": 40}},
    "windmill": {"name": "Moinho de vento", "era": 5, "output": 3, "cost": {"madeira": 160, "pedra": 60}},
    "coal_plant": {"name": "Usina a carvão", "era": 8, "output": 12, "burn": {"carvao": 4}, "cost": {"pedra": 200, "ferro": 150}},
    "solar_panel": {"name": "Placa solar", "era": 11, "output": 8, "cost": {"ferro": 120, "ouro": 80}}
  }
}
```

## Interfaces de `scripts/extraction_system.gd`

Todas `static`; `sim` é a `expansion_simulation`.

- `rules() -> Dictionary` — o JSON, lido uma vez.
- `install(sim) -> void` — cria os tipos `extract_<material>` (11, sem petróleo), marca
  `oil_platform` com `extracts="petroleo"`, cria os quatro geradores, renomeia a
  Academia para "Universidade" e move as pesquisas `identify_*` para ela.
- `is_extractor(sim, kind: String) -> bool` — inclui o `extractor` colonial.
- `place_reason(sim, kind: String, pos: Vector2, owner_id: int) -> String` — vazio se pode.
- `refresh_energy(sim) -> void` — grava `sim.energy_state[owner] = {"supply", "demand"}`.
- `powered(sim, owner_id: int) -> bool` — `supply >= demand`.
- `tick(sim) -> void` — chamado a cada segundo: geradores, energia, extratoras.
- `level_cost(sim, b: Dictionary) -> Dictionary` — vazio no nível 3.
- `level_up(sim, building_id: int) -> bool`.
- `status(sim, b: Dictionary) -> String` — linha para a interface.

Campos novos na entidade: `level` (1 a 3), `extract_clock`, `starved`, `city`,
`gen_clock`, `fueled`, `last_yield`.

## Tarefas

### 1. Versão e formato
- `project.godot`: versão `0.9.1.1`, nome "Horizontes 0.9", pasta de usuário `Horizontes-0.9`.
- `world_simulation.gd`: versão do salvamento 5 → 6 (gravar e ler).
- `match_network.gd`: `VERSION` 8 → 9, para a 0.8 não entrar em sala da 0.9.
- Teste: `test_version_notice` continua verde.

### 2. Mapa só com os cinco básicos; descoberta na Universidade
- `expansion_simulation.gd` `start()`: remover as duas gerações de jazida avançada na
  Terra; manter os cinco básicos nas ilhas.
- `identify_*`: `building = "academy"`, nome "Descobrir <material>".
- Testes: na Terra nenhuma jazida é de `Catalog.MATERIALS`; `identify_cobre` aparece
  em `available_techs` da Universidade e não na cidade.

### 3. Extratoras
- `available_buildings()`: `extract_X` só com o material descoberto.
- `build()`: recusa com `place_reason`; grava `city` na entidade nova.
- `tick`: ciclo de 20 s; cobra 4 de comida por nível; rende 8/12/16.
- Extrator colonial: mesma regra, limitado pelo que resta na jazida a 220.
- Testes: os pontos 1, 3 e 4 acima; rendimento exato por nível.

### 4. Energia
- Geradores somam `output`; a usina só soma se pagou o `burn` do ciclo.
- Pedem energia: extratora (nível − 1) e, com o dono na era 8 ou mais, cada prédio
  de `industry.kinds` (2).
- Sem energia: extratora rende como nível 1; `building_tick` de receita em
  `industry.kinds` anda na metade da velocidade.
- Testes: ponto 2; nível 2 rende 8 sem moinho e 12 com; usina sem carvão gera 0.

### 5. Petróleo e refino
- `oil_platform`: na água, terra a menos de 100, Porto próprio a até `dock_radius`,
  uma por Porto, petróleo descoberto. Sem exigir jazida.
- Estruturas de `Catalog.STRUCTURES` nascem com `repeat_production = true`.
- Testes: recusa sem Porto; aceita com Porto; segunda no mesmo Porto recusada.

### 6. Rede e IA
- `match_network.gd`: ordem `"level"` validada com `owns()`.
- `snapshot_for`/`apply_snapshot`: levar `energy_state` do espectador.
- IA: constrói extratora de cada material descoberto e geradores; melhora o nível
  quando paga e sobra energia; plataforma junto ao Porto. Para de mandar
  trabalhador a jazida avançada na Terra.
- Testes: ponto 5; IA com recursos tem ao menos uma extratora em 10 minutos simulados.

### 7. Interface mínima e modelos
O HUD novo é a etapa 0.9.2; aqui só o necessário para jogar.
- Extratora selecionada: linha de estado e botão "Melhorar para nível N".
- Cabeçalho: "Energia produzida / pedida" quando houver gerador ou pedido.
- Sinal "!" sobre extratora parada; textos "na cidade" → "na Universidade".
- Prévia de construção consulta `place_reason` do jogador.
- Modelos simples para extratoras (cor do material) e para os quatro geradores.

### 8. Fechamento
- Ajustar os testes antigos que dependiam de jazida avançada na Terra.
- Incluir `test_extraction09` em `tools/test_release.ps1`.
- Rodar a bateria; registrar em `docs/verificacao-0.9.md` o que passou e o que
  não foi verificado (partida humana, rede entre dois computadores).

## Fora desta etapa

"?" na barra de recursos, grade de ícones e abas (0.9.2); poço de petróleo em mapa
sem mar (0.9.4, quando esses mapas existirem); água além do que já existe.
