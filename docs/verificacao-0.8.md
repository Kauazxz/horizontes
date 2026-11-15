# Verificação da entrega 0.8

Data: 3 de outubro de 2026. Versão para testes com amigos, com pacote portátil próprio; a 0.7 permanece separada.

## Implementado

Terra reconhecível com área total 8,43 vezes maior, escolha de cor e nascimento aleatório seguro. Objetivo contextual de evolução com requisitos, custo e tempo; menus compactos e progresso legível. Identidade de trabalhadores, guerreiros, médicos e sacerdotes; ferramentas acompanham a era. Cultivo de madeira, reciclagem e síntese futura; tanques usam gasolina ou baterias conforme a tecnologia. Programa espacial exige a última era terrestre e pesquisas de robótica e navegação. A melhoria orbital depende do retorno físico de amostras analisadas na Lua.

## Verificações automáticas

| Verificação | Resultado |
| --- | --- |
| Terra: oito sementes, seis participantes, costa, separação, recursos, coleta, muralhas, sincronização e salvamento | 339 verificações, nenhuma falha |
| Guia, produção renovável, combustível, plataformas, rotas e requisitos espaciais | 27 verificações, nenhuma falha |
| Sistemas de expansão, retorno lunar, quatro fases de Marte, mapas simultâneos e salvamento | 49 verificações, nenhuma falha |
| Regras da expansão: custos, população, reservas e acesso às cadeias dos outros seis planetas | 155 verificações, nenhuma falha |
| Interface: organização, área de comandos, progresso e bloqueio de entrada pelos menus | 20 verificações, nenhuma falha |
| Rede com seis conexões locais ENet/UDP | 24 verificações, nenhuma falha |
| Catálogo e regras das eras | 4.326 verificações, nenhuma falha |
| Sistemas históricos e modernização | 120 verificações, nenhuma falha |
| Unidades e persistência | 593 verificações, nenhuma falha |
| Sistemas gerais da entrega | 12 verificações, nenhuma falha |
| Economia inicial de cinco IAs, cinco minutos simulados | Nenhuma falha; todas desenvolveram quartel |
| Campanha econômica automatizada: início zerado, 14 eras, órbita, Lua, retorno de amostras e quarta fase nos sete planetas | Nenhuma falha; salvamento e restauração preservaram estoques e população |
| Capturas das telas pelo próprio jogo | Concluídas sem erro registrado |
| Pacote exportado: menu, dados, áudio, início da partida e guia | Nenhuma falha; encerramento normal |

O roteiro tools/test_release.ps1 executa a suíte atual; -Long acrescenta a campanha econômica. Logs e capturas estão em ../captures/. Testes de regras utilizam cenários controlados com estoque preparado quando necessário; não são partidas humanas completas.

A campanha econômica começou com uma cabana, um trabalhador e nenhum recurso. Utilizou o perfil Torneio, dificuldade normal, limite de 200 pessoas e a semente 7319. Combate e encerramento por vitória foram isolados para avaliar a progressão. Foi salva e retomada durante as correções, sem conceder estoque ou entidades extras. Passou por Terra, órbita, Lua, Marte, Aurora, Brasa, Boreal, Cobalto, Véspera e Verídia. Os resultados estão em campaign-planets-final08.log e campaign-completion08.log; este último registra explicitamente a quarta fase nos sete planetas. O tempo simulado inclui os bloqueios diagnosticados durante a validação e não representa a duração de uma partida humana.

## Correções encontradas durante a validação

- Na malha maior, trabalhadores podiam parar fora do alcance de coleta. O movimento final respeita bloqueios e água; clientes e partidas carregadas recuperam a escala da navegação.
- Jazidas iniciais têm distâncias equivalentes, em direções aleatórias. Plataformas podem ser concluídas a partir da costa.
- A IA limitava seu desenvolvimento ao destinar trabalhadores demais a minérios já abundantes. A distribuição foi revista.
- Cargas já carregadas pelos trabalhadores entram na capacidade do foguete. A IA reduz a carga opcional para respeitar o limite, sem apagar os recursos transportados.
- Expedições interplanetárias da IA utilizam cinco passageiros; não exigem dez trabalhadores extras quando a população global está cheia.
- Receitas de mesma prioridade mantêm uma ordem estável: obtenção de água a partir de gelo antecede sua reciclagem a partir de oxigênio.
- Rotas são reaproveitadas em um cache limitado, com invalidação quando a navegação muda. Trabalhadores compartilham materiais gráficos. Não foi medida uma taxa de quadros em partida longa.

## Atualização de 15 de novembro de 2026: visual dos menus e barra de comandos

Regras, rede, salvamentos e o mundo 3D não mudaram. Mudou a apresentação: novo menu principal, mesmo estilo em todas as telas e botões (`scripts/ui_style.gd`) e uma barra de comandos única no rodapé, com minimapa, seleção e comandos. A seleção mostra vida, ataque, alcance e armadura sem precisar passar o mouse.

| Verificação | Resultado |
|---|---|
| Os 11 testes de tools/test_release.ps1, com o código novo | Nenhuma falha |
| test_compact_ui e test_network_ui | Nenhuma falha |
| Pacote regerado: menu, dados, áudio, início da partida e guia | Nenhuma falha; encerramento normal |
| Capturas das telas (captures/interface-*.png) | Concluídas sem erro registrado |
| Aviso de versão no menu (test_version_notice), incluindo a consulta real ao GitHub | Nenhuma falha |

Esta atualização é a versão 0.8.1 (`config/version` em project.godot). O rodapé do menu mostra a versão instalada, consulta a última versão publicada em github.com/Kauazxz/horizontes e abre a página de download ao clicar. Sem internet o jogo funciona normalmente; a consulta não envia nenhum dado do jogador. O nome da pasta de salvamentos continua Horizontes-0.8, então as partidas salvas são mantidas.

O test_compact_ui.gd foi ajustado: ele exigia um vão clicável entre os painéis do rodapé, que deixou de existir com a barra única. Agora verifica que a barra bloqueia o clique e que o mapa segue clicável logo acima dela. Os testes legados test_lobby.gd e test_frontier.gd já falhavam antes desta mudança e continuam com as mesmas falhas; não fazem parte da suíte.

Não foi testada uma partida em rede entre este pacote e o pacote de 3 de outubro. Todos devem usar o mesmo pacote. Os scripts anteriores estão em backup-antes-menu/scripts/.

## Limites da entrega

A rede foi exercitada entre seis conexões na mesma máquina. Isso não substitui uma partida entre computadores por LAN, Radmin ou internet. Equilíbrio competitivo, desempenho em diferentes PCs e clareza para pessoas novas precisam de partidas reais. Não há servidor público, reconexão ou convite por código.

O teste legado test_world.gd contém expectativas antigas incompatíveis com o catálogo atual. Seus erros também foram reproduzidos na 0.7; ele não está contado como aprovado. As verificações atuais das eras estão na tabela.

Esta entrega é uma beta jogável. Os resultados não comprovam equilíbrio perfeito, conclusão de uma campanha humana inteira ou prontidão comercial da 1.0.
