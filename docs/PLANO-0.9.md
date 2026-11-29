# Horizontes 0.9 — plano até a 1.0

Escrito em 29/11/2026. Ramo `v0.9`. Substitui o `PROXIMA-VERSAO.md` como direção.

## Por quê

O dono comparou o Horizontes 0.8 com o primeiro Empire Earth (EE1) e concluiu que o
Horizontes ficou difícil de jogar: menus de texto aninhados, 34 itens de estoque e
12 tipos de jazida avançada espalhados no mapa. A 0.9 devolve a simplicidade de um
RTS clássico sem perder o que o Horizontes tem de próprio.

O EE1 é referência de disposição de tela, regras de partida e ritmo. Continua valendo
o que está em `decisoes-definitivas.txt`: não copiar código, arte, ícones, moldura,
textos, nomes nem valores exatos. O Horizontes mantém identidade visual própria.

## Objetivos

1. Jogar com um clique: comandos e construções em grade de ícones, sem submenu.
2. Mapa só com os cinco recursos básicos. Materiais avançados vêm de descoberta
   na Academia e de extratoras, não de jazidas.
3. Regras de partida como as do EE1: até 8 jogadores, 7 tipos de mapa, 6 tamanhos,
   limite total de unidades dividido entre os jogadores, 21 civilizações e um
   criador de civilização por pontos.
4. Cada boneco e cada construção reconhecível de relance: de que era é e o que faz.
5. Gráfico mais bonito sem perder fluidez na máquina do dono (GTX 1650, Ryzen 5 3600).

## Fica como está

- Motor: Godot 4.6. Decisão do dono, depois de comparar com a troca de motor.
- As 14 eras da Terra, a órbita, a Lua e os sete planetas com quatro fases cada.
- A troca automática por era: ao avançar, construções e trabalhadores mudam de
  aparência e a lista do que se pode construir e produzir muda junto. Isso já existe
  (`visual_phase` em `eras.json`, `retire_era` nas linhas de unidade) e não pode regredir.
- Início com uma cabana e uma pessoa; "Próximo passo" guiado; bosque cultivado;
  reciclagem; salvamento individual.
- O jeito de jogar online, pedido do dono: mesma rede ou Wi-Fi, Radmin VPN e
  conexão direta por IP, na porta 24860 UDP, como descrito em `multiplayer.md`.
  Sem conta, sem servidor e sem convite por código. A única mudança, na etapa
  0.9.4, é a sala aceitar 8 participantes em vez de 6.

## Fora da 0.9

Campanhas, editor de mapas, servidor público, reconexão e convite por código.

## O que seria fracasso mesmo funcionando

- Extratora que exige clique repetido para continuar produzindo.
- Barra de materiais com doze "?" na Pré-História.
- HUD que parece cópia da moldura de pedra do EE1.
- Gráfico mais bonito e partida travando com exércitos grandes.

## Restrições medidas

- Renderizador atual: `gl_compatibility`, câmera ortogonal, tonemap linear, luz
  ambiente de cor chapada, sem oclusão (`project.godot`, `world_view.gd:39-58`).
- Limite de 6 jogadores fixo em vários lugares: `match_network.gd` linhas 26,
  36, 61, 64, 72, 100, 198, 211 e 346; `expansion_interface.gd` linhas 200, 251
  e 253; `world_simulation.gd` linha 137 (`slots.slice(0,6)`, corta em silêncio)
  e linhas 187-188; `frontier.gd` linhas 434 e 550; `world_draft.gd` linha 6
  (só seis cores).
- Limite de população é por jogador (`population_limit`, 100/150/200 em `rules.json`).
- Só o mapa `earth` é jogável hoje: `expansion_interface.gd` força
  `map_kind="earth"` e desabilita a escolha de mapa e de tamanho. `geography.gd`
  tem ramos `islands` e `continents`, mas a disposição deles é fixa, não usa a
  semente. Os sete tipos da 0.9.4 são trabalho quase do zero.
- Não existe relevo: não há morro nem penhasco navegável.
- O único raio de cidade no código é o de moral, 160 (`rules.json`), pequeno
  demais para abrigar uma extratora de cada material.
- O jogo são 20 scripts e 9.512 linhas; outros 47 arquivos e 3.203 linhas são testes.
- A IA hoje manda trabalhador coletar jazida avançada e constrói plataforma de
  petróleo (`expansion_simulation.gd:417-460`).
- `version_newer()` em `epoch_interface.gd` compara versões de qualquer tamanho,
  então `0.9.1.1` funciona com o aviso de versão nova.

## Caminhos considerados

**A. Reescrever em outro motor (Unity ou Unreal).** Descartado: 20 scripts de
jogo (9.512 linhas), rede e 47 arquivos de teste refeitos, e os modelos
continuariam os mesmos.

**B. Projeto Godot novo, do zero, reaproveitando só os dados.** Descartado: perde
os testes que hoje protegem eras, economia, espaço e rede.

**C. Evoluir a 0.8 por etapas, cada uma jogável e testada. Escolhido.** Cada etapa
fecha com o `Testar.cmd` verde e capturas novas, e vira uma versão numerada.

## Decisões do dono

- Extratora mantida por **consumo automático** do estoque; sem operário dentro e
  sem entrega manual.
- **Energia** gerada por roda d'água, moinho, usina e placa solar, alimentando
  extratoras e indústria.
- **Online como hoje**: IP, Radmin e mesma rede.
- Jogadores, tipos de mapa, tamanhos, população e civilizações **iguais ao EE1**.
- Numeração a partir de **0.9.1.1**, seguindo até a 1.0.

## Etapas

O terceiro número é a etapa; o quarto é a entrega dentro dela. Essa leitura da
numeração é proposta minha, a confirmar.

### 0.9.1 — Materiais e extratoras

- O mapa da Terra passa a gerar só comida, madeira, pedra, ouro e ferro.
- A pesquisa "Prospectar X" sai do centro urbano e vai para a Academia (era 2),
  que passa a se chamar Universidade. Cada material mantém a era do catálogo.
- Uma construção nova por material: a extratora. Regra: fica a até 420 de uma
  cidade (centro urbano ou assentamento) e a pelo menos 840 de outra extratora
  sua do mesmo material. Na prática é uma por cidade, e cidades coladas contam
  como uma: produzir mais exige expandir para longe. A revisão do código mostrou
  que contar por cidade deixava burlar a regra com assentamentos baratos lado a
  lado, por isso a medida é a distância. Os números ficam em `data/extraction.json`.
- Três níveis, comprados na própria extratora. Produção por ciclo de 20 segundos:
  8, 12 e 16 unidades. São valores de partida, a ajustar jogando.
- Manutenção em duas partes (decisão minha, para a regra nunca travar o jogo):
  - **Comida, obrigatória:** 4 por nível em uso a cada ciclo (sem energia ela
    trabalha, rende e come como nível 1). Sem comida a extratora
    para, mostra um ícone de alerta sobre o prédio e avisa uma vez na tela.
    Volta sozinha quando o estoque repõe.
  - **Energia, para os níveis 2 e 3:** pedido do dono em 29/11/2026. O nível 1
    funciona só com comida. Cada nível acima do 1 pede energia; faltando
    energia, a extratora continua, mas rende como nível 1.
  - Motivo de a energia nunca parar a extratora: carvão e baterias saem das
    próprias extratoras. Se a energia fosse obrigatória, faltaria o primeiro
    carvão e todas parariam sem volta.
- **Energia** é um número só, por território, mostrado como produzida / pedida
  (por exemplo "Energia 12 / 20"). Não é estoque, não acumula e não tem fio nem
  raio: todo gerador do território soma, todo prédio ligado do território pede.
  Faltando energia, quem pede cai para o rendimento básico e a barra fica em
  alerta. Decisão minha: sem cabo e sem rede elétrica, para não virar tarefa.
- Geradores, um prédio novo cada, em valores de partida:
  - Roda d'água, era 4: gera 4; só junto a rio, lago ou costa.
  - Moinho de vento, era 5: gera 3; em qualquer terreno.
  - Usina a carvão, era 8: gera 12; queima carvão mineral a cada ciclo e para
    de gerar sem ele.
  - Placa solar, era 11: gera 8; sem insumo. É o gerador natural das colônias.
- Quem pede energia: extratoras de nível 2 e 3 (1 por nível extra) e, da era 8
  em diante, fundição, refinaria, eletrônica e fábricas (2 cada). Sem energia
  esses prédios produzem na metade da velocidade, nunca param.
- Gasolina e baterias continuam sendo combustível de tanques e blindados, como
  hoje; deixam de ter relação com as extratoras.
- Água continua como produto ("Tratar água" na cidade, "Derreter gelo" no
  habitat). O que o dono quer mudar na água ainda está em aberto.
- Petróleo: a plataforma é a extratora de petróleo, com os mesmos três níveis,
  a mesma comida e a mesma energia. Fica na água junto à costa, a até 320 de um
  Porto e a pelo menos 640 de outra plataforma sua. Em mapa sem mar ela vira poço em terra, no raio de extração da cidade.
- Fundição, refinaria e eletrônica já repetem a receita enquanto há insumo;
  passa a ser o padrão ao construir, com um botão único de ligar e desligar.
- Nenhum item de estoque é cortado: continuam 5 básicos, 15 materiais e 14
  produtos. A mudança é de onde vêm e de onde aparecem.
- Colônias ficam como estão: jazidas de todos os materiais do planeta, coleta à
  mão e extrator colonial junto à jazida. O extrator colonial mantém os 20 por
  ciclo da 0.8 no nível 1 (30 e 40 nos níveis 2 e 3) e ganha a manutenção de comida.
- IA: troca "mandar trabalhador à jazida avançada" por "pesquisar e construir
  extratora".
- Salvamento: sobe a versão do arquivo; partidas da 0.8 não abrem. A pasta de
  dados do usuário passa a ser `Horizontes-0.9`.

### 0.9.2 — HUD

- Topo: faixa fina com ícones à esquerda (diplomacia, árvore de eras, estoque e
  expedições), nome da era no centro, ociosos e menu à direita.
- Base: seleção à esquerda (retrato, vida, ataque, armadura, alcance); grade de
  ícones de comando e construção no centro, em duas fileiras de doze, com custo
  e descrição ao passar o mouse; minimapa grande à direita com o placar acima.
- Na última era são cerca de 40 construções, que não cabem em 24 casas. Decisão
  minha: três abas pequenas ao lado da grade (Civil, Militar, Indústria). Trocar
  de aba é um clique e não abre janela; não existe mais "Voltar" nem rolagem.
  As extratoras ocupam a aba Indústria, uma casa por material descoberto.
- Faixa de recursos na base: os cinco básicos, a população e, quando existir o
  primeiro gerador, a energia. Segunda fileira a
  partir da era 2, só com as matérias-primas das eras já alcançadas; "?" até a
  descoberta. Os 14 produtos (bronze, aço, gasolina e os demais) aparecem no
  prédio que os fabrica e na tela de estoque, que continua existindo.
- Em colônia a barra mostra a lista daquele mundo, como hoje.
- "Próximo passo" vira uma pílula pequena no canto superior esquerdo do mapa.
- Ícones próprios, gerados a partir dos modelos do jogo.

### 0.9.3 — Leitura e beleza

- Bonecos: silhueta, cor e ferramenta ou arma por função; marca da cor do
  jogador sempre visível; contorno ao selecionar.
- Construções: silhueta distinta por função em todas as eras, não só nas
  industriais; marca da era visível.
- Mapa: terreno, costa e vegetação por tipo de mapa.
- Renderizador: testar `mobile` e `forward_plus` com oclusão, sombra e tonemap
  melhores. Critério: piso de 60 quadros por segundo na máquina do dono, numa
  cena com 400 unidades visíveis em combate. Entre os que passam do piso, fica
  o mais bonito. O `tests/perf_visual.gd` de hoje mede a partida pausada e sem
  exército, então precisa de um cenário novo para isso.
- O `gl_compatibility` continua disponível nas opções, para os PCs dos amigos
  que não rodarem o renderizador novo.

### 0.9.4 — Partida como no EE1

- **8 jogadores**: sala, rede, cores e sorteio de posição.
- **7 tipos de mapa**: Continental, Mediterrâneo, Planalto, Planície, Ilhas
  grandes, Ilhas pequenas e Ilhas de torneio. A Terra real fica como oitavo
  tipo, próprio do Horizontes.
- **6 tamanhos**: Minúsculo, Pequeno, Médio, Grande, Enorme e Gigantesco.
- **Limite total de unidades** dividido igualmente entre os jogadores, no lugar
  do limite por jogador.
- **Criador de civilização por pontos**, no formato do EE1: saldo de pontos
  gasto em bônus por classe de unidade e atributo (ataque, vida, armadura,
  alcance, velocidade, custo, tempo de produção), bônus de economia (as cinco
  coletas, pesca e fazenda) e bônus gerais (população e resistência à
  conversão). A lista é gerada dos dados de `unit_lines.json`, não escrita à
  mão. Substitui as duas tradições de hoje. É o item mais trabalhoso da etapa.
- As 21 civilizações históricas mantêm os bônus atuais. O custo de cada uma em
  pontos é calculado e registrado, para comparar com o saldo de uma personalizada.

Planalto sem relevo: proposta minha é representar penhascos como faixas de
rocha intransponíveis, sem bônus de altura. Relevo navegável fica para depois da 1.0.

Publicação: só o fechamento de cada etapa vira pacote no GitHub, e só com o
aval do dono. As entregas intermediárias são commits no ramo `v0.9`.

### 1.0

Partida completa da Pré-História à última fase colonial, jogada por uma pessoa
sem estoque preparado, e uma partida em rede entre dois computadores.

## Como cada entrega é conferida

1. `Testar.cmd` sem falhas.
2. Teste novo para a regra nova (por exemplo, extratora para sem comida e volta).
3. Capturas novas em `captures/` comparadas com as anteriores.
4. O que não foi rodado é registrado como "não verificado" em `docs/verificacao-0.9.md`.

## Deixado para quem implementa

Nomes internos, formato exato dos dados em `rules.json`, tamanho em unidades de
cada um dos seis tamanhos de mapa, valores do limite total de unidades e o saldo
de pontos do criador de civilização. Todos entram como dados, não como números
fixos em script.
