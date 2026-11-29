# Verificação da 0.9

Registro do que foi rodado em cada entrega e do que não foi. Máquina: Ryzen 5 3600,
GTX 1650, Windows 11, Godot 4.6 estável. Plano: [PLANO-0.9.md](PLANO-0.9.md).

## 0.9.1.1 — Materiais, extratoras e energia (29/11/2026)

### O que mudou

- O mapa da Terra gera só comida, madeira, pedra, ouro e ferro.
- Os doze materiais avançados são descobertos na Universidade (antiga Academia).
- Extratora por material, a até 420 de uma cidade e a pelo menos 840 de outra do
  mesmo material (uma por cidade; cidades coladas contam como uma). Três níveis:
  8, 12 e 16 unidades a cada 20 s. Gasta 4 de comida por nível em uso no ciclo;
  sem comida para e volta sozinha. O extrator colonial rende 20, 30 e 40.
- Energia por território: roda d'água 4, moinho 3, usina a carvão 12 (queima 4 de
  carvão por ciclo), placa solar 8. Pedem energia as extratoras de nível 2 e 3 e,
  da era 8 em diante, fundição, refinaria, eletrônica e fábricas. Sem energia a
  extratora rende como nível 1 e a indústria anda na metade da velocidade.
- Plataforma de petróleo: na água junto à costa, a até 320 de um Porto e a pelo
  menos 640 de outra plataforma.
- Fundição, refinaria e eletrônica de jogador humano repetem a receita por padrão.
- Salvamento na versão 6 e rede na versão 9: a 0.8 não abre partidas nem entra
  em salas da 0.9. Pasta de dados do usuário: `Horizontes-0.9`.

Todos os números estão em `data/extraction.json`.

### Verificado por teste automático

`tools/test_release.ps1`, 13 testes, todos sem falha:

| Teste | Verificações |
|---|---|
| test_epochs | 4326 |
| test_epoch_systems | 120 |
| test_epoch_roster | 593 |
| test_release_systems | 12 |
| test_earth08 | 272 |
| test_progression08 | 27 |
| test_expansion | 48 |
| test_expansion_balance | 233 |
| test_expansion_ui | 20 |
| test_expansion_network | 24 |
| test_expansion_economy | partida de 5 min com 6 jogadores |
| test_version_notice | 12 |
| test_extraction09 (novo) | 67 |

O `test_extraction09` cobre: ausência de jazida avançada; descoberta na Universidade e
não na cidade; recusa de material desconhecido, de ponto fora do raio, de segunda
extratora na mesma cidade e de segunda extratora junto a um assentamento vizinho;
aceite junto a uma cidade distante; rendimento exato por nível; parada sem comida e retomada
sem ordem; compra de níveis; era 8 com zero de carvão sem nenhuma extratora parar;
indústria na metade da velocidade sem energia; usina com e sem carvão; plataforma
com e sem Porto; salvar e carregar nível, relógio e cidade; ordem de rede de nível
aceita do dono e recusada de outro jogador; extrator colonial; mineral desconhecido
em colônia; nível fora da faixa; um aviso só para várias extratoras sem comida; IA
achando ponto válido com a grade padrão ocupada e construindo extratora sozinha.

Fora da bateria oficial, também sem falha: `test_expansion_ai`, `test_compact_ui`,
`test_network_ui`, `test_six_economy`, `test_epoch_campaign`.

### Verificado na tela

`tests/capture_extraction09.gd` gera `captures/091-extratoras.png`,
`091-parada.png` e `091-construir.png`. Conferido nas capturas: modelos das
extratoras com a cor do minério, usina e placa solar, medidor "Energia 27 / 3",
"!" sobre extratoras sem comida, linha de estado da seleção, botão "Melhorar ·
nível 3" e "Universidade" na lista de construção.

### Revisão independente

Um segundo leitor revisou o commit e confirmou no código os cinco pontos de atenção
do plano. Achou e foram corrigidos, cada um com teste que falhava antes:

- a regra "uma por cidade" era burlada com assentamentos colados (120 de madeira
  cada); passou a valer a distância entre extratoras;
- a IA podia nunca achar ponto para a extratora, porque a grade padrão dela cai
  fora do raio da cidade; agora procura em anéis em volta de cada cidade;
- o extrator colonial tinha caído de 20 para 8 por ciclo sem o plano pedir;
- sem energia a extratora rendia como nível 1 mas comia pelo nível comprado;
- a usina queimava a cada 21 s, não 20; nível fora da faixa num salvamento
  adulterado estourava a tabela; o aviso de fome repetia por prédio.

Não corrigidos, por serem menores: convidado de rede recebe mensagem genérica
quando o anfitrião recusa a extratora; jogador humano substituído por IA mantém
a repetição ligada nos prédios dele; a IA pode construir usina sem ter carvão.

### Testes antigos alterados

- `test_earth08`, `test_expansion`, `test_expansion_balance`: verificavam jazidas
  avançadas na Terra; passam a verificar que elas não existem e que a descoberta
  libera a extratora.
- `test_progression08`: a plataforma era colocada sobre jazida de petróleo; passa
  a ser colocada perto de um Porto.
- `test_expansion_ai`: limite de 900 s para 960 s de jogo. Medido: a IA completa a
  fase 4 de Marte em 890 s na 0.8 e em 915 s na 0.9.1. Os 25 s a mais são a
  indústria colonial andando na metade da velocidade até a placa solar ficar pronta.

### Já falhava na 0.8, sem relação com esta entrega

Rodados também numa cópia da `main`, com as mesmas mensagens:

- `test_base06`: 1 falha em 172 ("Large map dimensions: earth").
- `test_campaign`: 5 falhas em 15 (IA da camada antiga sem recursos aos 25 min).
- `test_interface`: não termina em 200 s.

### Não verificado

- Partida jogada por uma pessoa do início ao fim com as regras novas.
- Partida em rede entre dois computadores. A ordem de rede nova foi testada
  chamando a validação do anfitrião direto, sem conexão real.
- Equilíbrio dos valores de partida (rendimento, comida, custos, geração).
- `test_campaign08` (campanha longa, opção `-Long` do script) não foi rodado.
- Prévia de construção em vermelho quando a regra do jogador recusa o ponto:
  o código consulta a regra, mas não há captura nem teste disso.
- Pacote de distribuição: `tools/package_release.ps1` e `tools/bundle_release.py`
  ainda apontam para pastas `Horizontes-0.8`. Nada foi empacotado nem publicado.

### Limites conhecidos

- Na lista de construção as extratoras ficam abaixo da rolagem; a grade de ícones
  com abas é a etapa 0.9.2.
- A barra de recursos ainda não mostra os materiais com "?"; também é da 0.9.2.
- A IA constrói no máximo uma extratora de cada material e um gerador de cada
  tipo, e só constrói gerador onde falta energia.
- Extratora cuja cidade foi destruída continua funcionando.
- Ao chegar à era 8 a indústria passa a pedir energia de uma vez; sem gerador,
  as extratoras de nível 2 e 3 caem para o rendimento do nível 1 nesse momento.
- Clicar uma receita na fundição, refinaria ou eletrônica liga a repetição:
  ela segue gastando o insumo até o jogador desligar.

## HUD clássico (etapa 0.9.2, 29/11/2026)

Entra na mesma versão 0.9.1.1: o dono pediu tudo numa versão só.

### O que mudou

- A tela da partida passou a ser `scripts/classic_interface.gd`, uma camada sobre a
  interface anterior. `main.tscn` aponta para ela.
- Topo: barra de 38 px com seis ícones (diplomacia, eras, estoque, expedições, cidade,
  ajuda), era e tempo no centro, ociosos, guia e menu à direita.
- Base: seleção à esquerda; grade de ícones de 52 px no centro, até 13 colunas e duas
  fileiras; minimapa de 224 x 112 à direita, com o placar acima dele.
- Trabalhador: as construções aparecem direto na grade, em três abas (Civil, Militar,
  Indústria). Não existe mais "Construir", "Mais" nem "Voltar" para construir.
- Construções: criar unidades, avançar era, modernizar, pesquisar, melhorar atributos,
  receitas e ordens na mesma página. Restam duas páginas: a fila e os atributos.
- Tropas: todas as ordens na grade; postura e formação trocam a cada clique.
- Faixa de recursos na base: cinco básicos, povo e energia; da era 2 em diante, a
  fileira de materiais das eras alcançadas, com "?" até a descoberta.
- "Próximo passo" virou uma pílula de 26 px no canto do mapa; o guia antigo de cinco
  passos foi escondido.
- 33 ícones de comando desenhados para o jogo (`UI.glyph`). Construções e unidades
  usam a miniatura do próprio modelo.

### Verificado

- `tools/test_release.ps1`: 14 testes sem falha, agora com `test_classic_hud`
  (58 verificações em 1440, 1920 e 1280 de largura).
- `test_expansion_ui` e `test_version_notice` passaram a carregar o HUD novo e passam.
- Fora da bateria: `test_compact_ui` e `test_network_ui` sem falha.
- Na tela: dez capturas `captures/091-*.png` conferidas (abas, universidade, quartel,
  fundição, cidade, tropas, extratoras paradas).

### Não verificado

- Uso com mouse por uma pessoa: os testes acionam os botões por sinal, não por clique.
- Larguras abaixo de 1280 e telas ultralargas além de 1920.
- Leitura das miniaturas: na grade elas saem pequenas e escuras; fica para a etapa de visual.
- Cliente de rede com o HUD novo em partida real.

### Limites conhecidos

- A aba Indústria ocupa exatamente as 26 casas na última era com tudo descoberto;
  um prédio novo nessa aba abre uma terceira fileira.
- A legenda das casas de pesquisa e receita tem até nove letras; o nome inteiro está na dica.
- Pesquisas comuns compartilham o mesmo ícone de frasco.

## Desempenho e leitura (etapa 0.9.3, 29/11/2026)

### O que foi medido

Cena de teste: 400 unidades (200 por lado) na tela, 1440 x 900, GTX 1650 e Ryzen 5 3600.
Script: `tests/perf_army.gd`; por partes: `tests/perf_profile.gd`.

| Situação | Antes | Depois |
|---|---|---|
| 400 unidades paradas, renderizador antigo (Compatibility) | 5 qps | 11 qps |
| 400 unidades paradas, Forward+ | 13 qps | 24 qps |
| 400 unidades paradas, Mobile (novo padrão) | não medido | 28 a 32 qps |
| 400 unidades em combate, Compatibility | 10 qps | 12 qps |
| 400 unidades em combate, Mobile | 13 qps | 18 qps |

"Em combate" é a média de 300 quadros enquanto as unidades morrem; no fim sobram cerca de 100.

**O critério do plano (60 quadros por segundo com 400 unidades em combate) não foi atingido.**
O que as medições mostraram:

- O limite não é o Godot nem a placa de vídeo: com animação, sombra e o laço de script
  desligados, as mesmas 400 unidades rodam a 84 qps.
- Com 400 bonecos, pesam três coisas de tamanho parecido: animar 500 esqueletos,
  projetar sombra de 1.200 malhas e o passo da simulação (23 ms por passo).
- O renderizador antigo era o pior dos três para muitos objetos.

### O que mudou

- Renderizador padrão: Mobile. `Jogar (PC antigo).cmd` abre com o Compatibility.
- Sombra do sol com uma cascata só (a câmera é ortogonal; eram quatro passadas).
- Modo multidão: a partir de 80 unidades na tela elas deixam de projetar sombra
  individual e as animações atualizam em quadros alternados; a partir de 200, a cada três.
- Caches de bônus e de definição sem montar texto por chamada (o passo da simulação
  caiu de 29,5 para 23 ms; a atualização da interface, de 11,4 para 5 ms).
- A tela só reescreve posição e escala de quem mudou; o minimapa redesenha 20 vezes por segundo.
- Passo da simulação adaptativo: 20 por segundo em partida leve, 10 quando o passo
  fica caro, com o movimento interpolado na tela.
- Marca no chão sob cada boneco, na cor do jogador, com uma forma por função: anel
  (trabalho), círculo (corpo a corpo), triângulo (à distância), quadrado (cavalaria),
  hexágono (cerco e blindados), cruz (cura e fé), pentágono (liderança).
- Luz: curva de tons de cinema, um pouco mais de contraste, sombra mais suave.
  Oclusão de ambiente ligada só no Forward+.
- Miniaturas da grade com enquadramento mais fechado e mais luz.

### Verificado

- `tools/test_release.ps1`: 14 testes sem falha depois das mudanças.
- Fora da bateria: `test_expansion_ai`, `test_compact_ui`, `test_network_ui`,
  `test_six_economy`, `test_epoch_campaign` sem falha.
- Capturas `captures/perf-*.png` conferidas: o terreno, a costa e a vegetação
  aparecem corretos no Mobile e no Forward+.

### Não verificado

- Partida real com o passo adaptativo: a troca entre 20 e 10 passos por segundo
  foi medida, não jogada.
- Se o Mobile abre nos computadores dos amigos. O Godot cai sozinho para OpenGL
  quando não há Vulkan, mas isso não foi testado em outra máquina.
- Desempenho em partida longa com seis jogadores e cidades grandes.
- Leitura das formas das marcas com zoom afastado: de longe viram pontos da cor do time.

### O que falta para chegar aos 60 qps

Cada item é um trabalho próprio: bonecos de multidão sem esqueleto (malhas
instanciadas com animação por vértice), busca de alvo por grade em vez de varrer
vizinhos, e o passo das unidades fora do GDScript ou repartido entre quadros.

## Regras de partida (etapa 0.9.4, 29/11/2026)

### O que mudou

- **Oito participantes** por partida, pessoas e IAs somadas. Oito cores. A sala de
  rede aceita o anfitrião e mais sete. Versão de rede 10: a 0.8 e as entregas
  anteriores da 0.9 não entram na mesma sala.
- **Sete mapas sorteados** além da Terra real: Continental, Mediterrâneo, Planalto,
  Planície, Ilhas grandes, Ilhas pequenas e Ilhas de torneio. A mesma semente gera
  o mesmo mapa.
- **Seis tamanhos**: Minúsculo 4800 x 3600, Pequeno 7200 x 5400, Médio 9600 x 7200,
  Grande 12000 x 9000, Enorme 15600 x 11700 e Gigantesco 20400 x 15300. A Terra
  mantém 38400 x 19200.
- **Limite total de unidades** dividido igualmente: 800, 1200 ou 1600. Com 1200 e
  oito participantes, 150 para cada um.
- **Criador de civilização por pontos**: saldo de 100 pontos e 68 bônus, sendo 46 por
  classe de unidade (ataque, vida, velocidade, alcance, custo e produção), 7 de
  economia, 3 gerais e as 12 tradições antigas a 8 pontos cada.
- Menu com a escolha de mapa, tamanho e unidades; a preparação mostra a prévia do
  mapa com a posição de cada participante.

### Verificado

- `tools/test_release.ps1`: 16 testes sem falha. Novos nesta etapa:
  `test_match09` (311 verificações) e `test_civ09` (23 verificações).
- `test_match09` gera os sete mapas em três tamanhos, com 2 e com 8 participantes, e
  confere em cada um: tamanho, todas as bases em terra e afastadas, os cinco recursos
  a até 360 de cada base, nenhum recurso de terra dentro d'água, e a forma do mapa
  (sem água no Planalto e na Planície, mar no meio do Mediterrâneo, água em volta do
  Continental, uma ilha por jogador nas ilhas pequenas e de torneio, ilha dividida
  nas ilhas grandes).
- Também conferido: salvar e carregar com oito participantes e com mapa sorteado; o
  convidado de rede recebe o mesmo mapa; a divisão do limite de unidades.
- `test_civ09`: validação do saldo, bônus valendo só para a civilização
  personalizada, efeito na vida e no custo das unidades, salvar e carregar, e a tela.
- Fora da bateria: `test_network` (62 verificações com conexões UDP reais no próprio
  computador), `test_expansion_ai`, `test_compact_ui`, `test_network_ui`,
  `test_six_economy` e `test_epoch_campaign` sem falha.
- Na tela: `captures/094-*.png` conferidas (menu, preparação com oito, criador de
  civilização, mapa de ilhas em jogo).

### Testes antigos alterados

- `test_network`: afirmava que seis participantes enchiam a sala; passou a afirmar oito.
- `test_lobby`: o seletor de adversários tem sete opções em vez de cinco. As outras
  12 falhas desse teste (câmera no zoom máximo) já existiam antes desta etapa.

### Diferenças em relação ao Empire Earth 1, assumidas

- O Planalto não tem morros nem penhascos: o jogo não tem relevo. Ele é um mapa só
  de terra com 50% mais recurso espalhado.
- O criador tem 68 bônus, não cerca de 100, e não tem bônus de população nem de
  resistência à conversão.
- As civilizações históricas mantêm os bônus de antes; a tela mostra quanto eles
  valeriam na tabela do criador.
- Os mapas usam formas elípticas; o litoral ganha irregularidade só no desenho.

### Não verificado

- Uma partida inteira jogada em qualquer dos sete mapas novos.
- IA em mapa de ilhas: ela recebe a instrução de construir porto e transporte, mas
  não foi observada atravessando o mar nesses mapas.
- Oito pessoas em rede entre computadores diferentes.
- Desempenho no mapa Gigantesco com oito participantes em fim de partida.
- Equilíbrio dos preços do criador de civilização.
- Mapa minúsculo com oito participantes: as ilhas se tocam e as bases ficam a
  cerca de 600 unidades; funciona, mas é apertado.

## Segunda revisão independente (HUD, desempenho e regras de partida, 29/11/2026)

Um segundo leitor revisou os três commits dessas etapas. Achou defeitos que os testes
não tinham pegado; todos os graves e importantes foram corrigidos, com teste:

- **O jogador não conseguia mais avançar de era.** No HUD novo o botão da cidade só
  abria a lista de requisitos, e a lista levava a uma página que deixou de existir.
  Agora o botão avança com um clique quando os requisitos estão cumpridos e abre a
  lista quando não estão. O teste do HUD só conferia a última era; passou a conferir
  o avanço a partir da era 0. Este registro dizia, mais acima, que "avançar era"
  estava na página da construção: o botão estava, a função não.
- **Modo multidão guardava malhas que o jogo remove** (a carga do trabalhador é
  recriada a cada entrega). Passou a percorrer as malhas a cada troca de modo. O
  teste novo não reproduziu a falha sem tela, então esta correção não tem teste que
  falhava antes.
- **Colônias ignoravam o limite dividido de unidades** e voltavam a 200.
- **O passo adaptativo mudava as regras**: por resíduo de ponto flutuante, um ataque
  de 0,8 s levava 0,9 s com passo de 0,1 s, e o bloco de um segundo (extração,
  geradores, produção contínua) rodava a cada 1,1 s. Corrigidos os dois. Ainda vale:
  ataques cujo intervalo não é múltiplo de 0,1 s esperam até 0,05 s a mais quando o
  jogo está no passo lento.
- **Ilhas grandes com dois jogadores** punham os dois na mesma ilha; agora cada ilha
  recebe um jogador antes de receber o segundo.
- **Cor da marca no chão ficava a da partida anterior** quando o jogador trocava de
  cor; as miniaturas também levavam a marca.
- **Postura em partida de rede**: o convidado reenviava a mesma postura a cada clique.
  Corrigido sem teste automático; depende de conexão real para conferir.
- Menores corrigidos: textos "até 6 jogadores", lista de IAs da sala com sete
  opções, tópico da ajuda rápida deslocado, recursos ausentes na faixa de cima dos
  mapas só de terra.

A revisão confirmou sem ressalvas: os caches novos de bônus e definição, o acesso a
todas as outras ações que existiam antes do HUD novo, o limite de oito em rede, cores
e salvamento, a geração das bases dentro do mapa e em terra, e a validação que o
anfitrião aplica à civilização enviada por um convidado.

### Não julgado pela revisão nem verificado por mim

- Se o sorteio de posições na Terra sempre acha oito lugares. Com a semente 42 e a
  semente padrão achou; outras sementes não foram testadas com oito.
- Telas de diplomacia e de eras com oito participantes.
- Espaço para a IA construir nas ilhas de raio mínimo.

### Estado final desta sessão

`tools/test_release.ps1`: 16 testes sem falha — test_epochs, test_epoch_systems,
test_epoch_roster, test_release_systems, test_earth08, test_progression08,
test_expansion, test_expansion_balance, test_expansion_ui, test_expansion_network,
test_expansion_economy, test_version_notice, test_extraction09 (69 verificações),
test_classic_hud (64), test_match09 (316) e test_civ09 (23).
