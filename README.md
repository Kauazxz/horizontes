# Horizontes 0.9 — Terra e colônias

RTS para Windows de 64 bits. Até oito participantes entre pessoas e IAs. Uma cabana, uma pessoa e recursos zerados: desenvolva sua civilização da Pré-História à Era Nanotecnológica, depois explore a órbita, a Lua, Marte e seis outros planetas.

## Abrir e compartilhar

Abra Jogar.cmd na pasta extraída. Envie Horizontes-0.8-amigos.zip aos amigos; cada pessoa deve extrair a pasta inteira. Todos precisam usar a mesma versão. A 0.7 continua separada, com seu próprio atalho e salvamentos.

## Baixar e saber qual é a última versão

A página https://horizontes-nine.vercel.app mostra sempre a última versão publicada e o botão de download. Dentro do jogo, o rodapé do menu mostra a versão instalada e avisa quando existe uma mais nova; clicar ali abre a página.

Para publicar uma versão nova, na pasta do jogo:

1. Aumente `config/version` em `project.godot` (por exemplo, de 0.8.1 para 0.8.2).
2. Rode `Testar.cmd` e, sem falhas, `powershell -ExecutionPolicy Bypass -File tools\package_release.ps1`.
3. Rode `python tools/bundle_release.py`. Ele gera o zip dos amigos e a cópia `Horizontes-windows.zip`.
4. Grave e envie o código (`git commit`, `git push`) e publique: `gh release create v0.8.2 ..\distribuicao\Horizontes-windows.zip --title "Horizontes 0.8.2" --notes "o que mudou"`.

O site e o aviso dentro do jogo leem a versão publicada no GitHub, então não precisam de mais nada.

## Antes de começar: mapa, tamanho e unidades

No menu você escolhe o mapa da partida: a Terra real ou um dos sete mapas sorteados (Continental, Mediterrâneo, Planalto, Planície, Ilhas grandes, Ilhas pequenas e Ilhas de torneio). Os mapas sorteados têm seis tamanhos, do Minúsculo ao Gigantesco; a Terra tem tamanho próprio.

Até oito participantes, entre pessoas e IAs. O limite de unidades é um total da partida dividido igualmente: com 1200 e oito participantes, cada um pode ter 150.

Em ilhas, só se chega ao adversário por mar ou ar.

## Primeiros passos

1. Escolha Contra IAs ou Com amigos. Escolha sua cor na organização. O nascimento é sorteado em terra, afastado da costa e dos adversários.
2. Selecione o trabalhador e clique com o botão direito nas frutas. Ele coleta e entrega comida na cabana.
3. Com 45 comida, selecione a cabana e crie outro trabalhador. Distribua pessoas entre comida, madeira e minerais.
4. Clique em Próximo passo no alto da tela: confira o que falta e use Ir ao próximo passo. Avançar exige uma cidade, dois tipos relevantes de edifícios e os recursos mostrados.
5. A era libera construções e pesquisas. Edifícios e trabalhadores mudam automaticamente; soldados são modernizados por pesquisas no edifício de sua linha.

## Produção e exploração

No mapa da Terra só existem jazidas dos cinco recursos básicos: comida, madeira, pedra, ouro e ferro. Cobre, estanho, carvão mineral, petróleo, diamante, esmeralda, zinco, nióbio, bauxita, titânio, quartzo e lítio são descobertos na Universidade, na era de cada um, e depois vêm de extratoras.

A extratora fica a até 420 unidades de uma cidade sua (centro urbano ou assentamento) e a pelo menos 840 de outra extratora sua do mesmo material: na prática, uma por cidade, e cidades coladas contam como uma. Para produzir mais, funde outra cidade mais longe. A extratora rende 8 unidades a cada 20 segundos e gasta 4 de comida por nível em uso nesse ciclo. Sem comida ela para e mostra um "!"; volta sozinha quando houver comida. Os níveis 2 e 3 rendem 12 e 16 e pedem energia; sem energia, rendem como o nível 1.

Energia é um número por território, mostrado como produzida / pedida. Geram energia a roda d'água (era 4, junto à água), o moinho de vento (era 5), a usina a carvão (era 8, queima carvão mineral) e a placa solar (era 11). Da era 8 em diante fundição, refinaria, eletrônica e fábricas também pedem energia e, sem ela, produzem na metade da velocidade. Nada para por falta de energia.

O bosque cultivado fornece 12 madeira por lote de 15 segundos; custa recursos para construir e pode ser destruído. Fazendas precisam de trabalhadores. A recicladora recupera metais e cristais pagando insumos; o sintetizador futuro fabrica materiais com água e regolito. Produção contínua repete receitas enquanto houver insumos e pode ser desligada.

Fundição → ligas; oficina → peças e primeira carroça; plataforma na água, a até 320 de um Porto seu e a 640 de outra plataforma → petróleo; refinaria → gasolina; eletrônica → computadores e baterias. Automóveis exigem a carroça anterior. Tanques históricos usam gasolina; blindados futuros usam baterias. Selecione o edifício e abra Produzir materiais. O guia mostra as receitas das eras alcançadas.

Há recursos nas ilhas. Transporte naval leva trabalhadores para criar novas bases. Cada jogador recebe recursos iniciais em distâncias equivalentes; terreno e exploração variam.

## Programa espacial

Na última era terrestre, conclua satélite, internet, robótica espacial e drones de navegação. Pesquisas representam as capacidades técnicas do foguete; não é preciso manter unidades de robôs paradas para permitir o lançamento.

Terra → Órbita → Lua. Expedições levam até dez pessoas e 1000 unidades de carga, pagando 40 propelente por viagem. A carga sugerida permite iniciar uma base, mas precisa existir no estoque. Não fornece recursos gratuitos.

Analise amostras no habitat lunar. Retorne à órbita com pelo menos 40 regolito e 20 gelo. Esses materiais são consumidos, junto com compósitos e computadores, na melhoria da estação para a fase 2.

Depois envie cinco trabalhadores para Marte, Aurora, Brasa, Boreal, Cobalto, Véspera ou Verídia. Cada colônia tem quatro fases: base, indústria, tecnologia e frota. Todos os mapas continuam simulando juntos; cada território tem estoque próprio e a população é compartilhada. Perder a Terra não elimina quem mantém um habitat em outro mundo.

## Controles

- Clique: selecionar. Arraste: grupo. Botão direito: ordenar.
- Roda: zoom. Setas ou botão do meio: câmera. Minimapa: ir ao local.
- I: próximo trabalhador ocioso. Shift + I: todos os ociosos.
- H: cidade ou habitat atual. T: eras. F1: ajuda. Esc: menu.
- Muralha: arraste entre extremidades; confira prévia e custo. Esc cancela. Deixe passagem para portão.
- F5/F9: salvar/carregar no modo individual. Em rede, menus não pausam.

A seleção mostra vida e andamento. Passe o mouse no cartão para ver ataque, alcance e armadura. O dano efetivo depende da proteção do alvo, da moral e das melhorias.

## Estado da versão

Consulte docs/verificacao-0.9.md para resultados e limites dos testes. O plano até a 1.0 está em docs/PLANO-0.9.md; partidas salvas na 0.8 não abrem na 0.9. Esta é uma versão para testes com amigos. Equilíbrio competitivo, desempenho em diferentes PCs e campanha humana completa precisam de partidas reais. Não há servidor público, reconexão ou convite por código. Consulte docs/multiplayer.md para criar a sala.
