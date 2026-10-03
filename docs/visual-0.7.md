# Ajustes visuais da 0.7

Objetivo: deixar o jogo mais bonito e fácil de ler, sem pós-processamento nem modelos novos. As regras, a rede e os salvamentos continuam iguais.

## O que mudou

- **Luz**: o sol agora vem da frente-esquerda da câmera. As paredes que o jogador vê ficam iluminadas e as sombras caem para trás. Antes elas ficavam na sombra. O ambiente é um pouco mais frio e o sol, mais quente.
- **Água e costa** (`scripts/terrain.gdshader`): lagos e mares são desenhados no mesmo passe do terreno. A máscara de água é suavizada uma vez e a borda recebe ruído, então a costa deixa de ter degraus. Há areia na margem, espuma animada e água mais escura no fundo. O plano de água separado foi removido, o que dá menos sobreposição na GPU.
- **Terreno**: manchas grandes de prado úmido e capim seco quebram o verde uniforme. Marte e os outros planetas ganharam dunas suaves.
- **Neblina**: o desconhecido virou uma ardósia escura com a silhueta de terra e mar. O que já foi explorado aparece dessaturado, como memória. A borda é levemente irregular.
- **Minimapa**: agora tem a proporção real do mundo (antes era achatado) e mostra os continentes em tom escuro antes da exploração.
- **Jazidas desconhecidas**: um selo **?** discreto aparece sobre elas quando a câmera está próxima (zoom ≤ 75). Assim não se confundem com pedra.
- **Era industrial/moderna**: telhados mais claros. O tanque ficou verde-oliva com uma marca na cor do jogador (antes era amarelo).
- **Capacetes**: viraram uma cúpula do tamanho da cabeça (o disco largo parecia um prato preto).
- **Menu**: faixa de colinas e amanhecer no rodapé, feita com uma textura estática.
- **Rótulo de status** ("PAUSADO…"): foi para ao lado do minimapa.

## Desempenho

`update_fog()` (neblina + minimapa, a cada 0,4 s) agora percorre só as células exploradas. A base do minimapa é calculada uma vez por mapa. Com um terço do mapa explorado, o tempo caiu de **~104 ms para ~3 ms** por atualização, o que remove os engasgos periódicos. O shader do terreno usa ruído procedural barato, sem texturas novas.

## Arquivos

Alterados: `scripts/terrain.gdshader`, `world_view.gd`, `epoch_view.gd`, `expansion_view.gd`, `expansion_interface.gd`, `frontier.gd`, `game_overlay.gd` e (2ª rodada) `world_draft.gd`; novo `vegetation.gdshader`.
Os originais estão em `backup-antes-visual/scripts/`, uma pasta ignorada pelo Godot. Para desfazer, copie esses arquivos de volta para `scripts/`.

Novos testes de apoio:
- `tests/capture_visual.gd`: gera as capturas de início, visão ampla, costa, tropas, era moderna e Marte (`-- --prefix=nome`).
- `tests/perf_visual.gd`: mede `update_fog()` e o tempo médio de quadro.

Verificação: `test_frontier`, `test_compact_ui`, `test_expansion`, `test_expansion_ui`, `test_base06`, `test_release_systems`, `test_epoch_systems`, `test_expansion_network` e `test_network_ui` passaram sem falhas.

## Segunda rodada: modelos 3D, mapa e escolha de continente

### Modelos 3D (leves)
- **Eras industrial e moderna (8 a 11)**: um kit procedural com primitivas simples e malhas/materiais compartilhados (`industrial_block` em `epoch_view.gd`). Cada função tem silhueta própria:
  - prefeitura: tijolo, torre do relógio e telhado na cor do jogador;
  - casa: telhado de duas águas e chaminé;
  - quartel: bloco longo, faixa da cor do jogador e cerca;
  - academia: cúpula e colunas;
  - hospital: branco, com cruz no telhado;
  - fábrica: telhado em serra e chaminés;
  - celeiro: silos;
  - aeroporto: hangar;
  - fortaleza: bunker com canhão;
  - porto: armazém.

  Antes todos eram a mesma caixa escura, e agora usam menos nós do que a montagem anterior.
- **Eras futuristas (12 e 13)**: base circular com aro na cor do jogador, porque os prédios brancos eram difíceis de identificar.
- **Torre, porto e estábulo das primeiras eras**: madeira e palha texturizadas no lugar do laranja-salmão do pacote.
- **Trabalhadores mostram a carga**: tora no ombro (madeira), cesto de frutas (comida) ou saco na cor do minério.

### Mapa do jogo
- **Climas no mapa-múndi** (só no shader, sem textura nova): frio nos extremos norte e sul, savana/deserto no centro-leste e na Oceania, trópicos úmidos na América do Sul e no sudeste da Ásia. As mesmas regras estão em `climate()` (`world_view.gd`).
- **Litoral**: pequena distorção de baixa frequência (menos de uma célula de navegação) quebra as linhas retas.
- **Vegetação** (`scripts/vegetation.gdshader`): tufos de capim, canteiros de flores e pedregulhos em MultiMesh, por blocos de 1280 × 1280.
  - São 3 chamadas de desenho por bloco visível, e a câmera recorta o resto.
  - A neblina e as clareiras são lidas na GPU: nada aparece em área desconhecida, e a vegetação some sob prédios e caminhos.
  - Os planetas recebem só pedregulhos na cor do mundo.
  - Substitui os 150 tufos avulsos, que eram um nó e uma chamada de desenho cada.

### Escolha do continente (estilo tabuleiro)
Mudanças em `world_draft.gd`:
- oceano com ondas, grade e linha do equador;
- continentes com contorno arredondado, sombra, faixa de água rasa e divisão decorativa em territórios;
- rotas marítimas tracejadas, rosa dos ventos e moldura dourada;
- fichas na cor de cada jogador: ★ para você, "IA" para computadores e o número para continentes livres;
- destaque ao passar o mouse e nome do continente em dica.

O mapa agora tem a proporção 4:3 do mundo real (antes era esticado). Os cartões da direita ganharam uma faixa lateral na cor do jogador. Tudo é desenhado em 2D e pré-calculado, e a tela só redesenha quando a escolha muda ou o mouse passa por cima.

### Desempenho
- A carga do mapa (`reset_world`) ficou igual à original (~220 ms no teste), mesmo com a vegetação, porque a água agora é consultada na grade de navegação.
- A atualização da neblina continua em ~3 ms.

### Novas ferramentas de captura
- `tests/capture_models.gd`: prédios por era e tropas, com a câmera do jogo.
- `tests/capture_biomes.gd`: climas sem neblina.

Verificação: `test_frontier`, `test_compact_ui`, `test_expansion`, `test_expansion_ui`, `test_base06`, `test_release_systems`, `test_epoch_systems`, `test_epoch_roster`, `test_six_economy`, `test_network_ui`, `test_expansion_network` e `test_network` passaram sem falhas. Os testes de rede devem rodar um de cada vez, porque usam a mesma porta.

Original de `world_draft.gd` também guardado em `backup-antes-visual/scripts/`.

O executável em `distribuicao/` só recebe estas mudanças depois de exportar o pacote de novo.
