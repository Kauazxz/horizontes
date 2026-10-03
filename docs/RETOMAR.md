# Histórico da 0.5 — referência herdada

**Para continuar a versão atual, leia [RETOMAR-0.6.md](RETOMAR-0.6.md).** O conteúdo abaixo é histórico da base copiada e não descreve o estado atual da 0.6.

## Novo pedido após a entrega

**Atualização de planejamento — 27/09/2026:** feedback adicional da 0.5 registrado em `../../horizontes-expansao/docs/BASE-JOGAVEL-0.6.md`: clareza da interface, trabalhadores ociosos, ajuda contextual, muros, câmera, mapas maiores/ilhas/continentes e travamentos no decorrer da partida. Priorizar essa base antes da expansão espacial. Nenhuma dessas melhorias foi implementada nesta atualização documental; causa dos travamentos ainda não medida.

**Última decisão do usuário:** toda a expansão de materiais, cadeias tecnológicas, espaço, Lua e Marte fica reservada para a **0.6**. O foco atual é testar a **0.5**. Não implementar a expansão agora; aguardar os resultados do teste e novas solicitações.

O usuário descreveu uma expansão com cadeia industrial real, muitos materiais descobertos por tecnologia/ferramentas, caça/agricultura, carroça antes do carro, petróleo marítimo/refino, eletrônica/drones, Terra e espaço simultâneos, Lua e quatro fases em Marte. A proposta detalhada foi registrada em `../../horizontes-expansao/docs/PROJETO-TERRA-ESPACO-MARTE.md`, a partir deste diretório de documentos. **Essa expansão ainda não foi implementada na 0.5.**

Foram apresentadas duas perguntas opcionais: manter 14 etapas terrestres + 2 orbitais + 4 marcianas ou aumentar as terrestres; e estruturar o documento primeiro ou começar a implementação. Sem resposta durante a elaboração, foi adotada explicitamente a etapa de documentação, preservando a versão jogável. A contagem de 20 marcos continua sendo proposta, não decisão confirmada. Consultar qualquer resposta posterior antes de avançar.

Foguete inicial orbital: até 10 pessoas; colonização interplanetária: equipes de 5, conforme o pedido. A proposta diferencia conhecimento global da civilização e estoques locais, identifica recursos desconhecidos por jogador e considera as condições de vitória em todos os mapas. Não confundir o documento com conteúdo disponível no pacote 0.5.

## Estado anterior da entrega

O usuário pediu a implementação da 0.5 para testar e disse que enviará novas atualizações depois. A versão foi fechada, validada e entregue. Aguardar o retorno do usuário; não iniciar automaticamente as próximas etapas.

## Arquivos entregues

- Pacote independente: `distribuicao/Horizontes-0.5/`, na raiz do workspace.
- ZIP: `distribuicao/Horizontes-0.5-amigos.zip`.
- Atalho: `C:/Users/kauaa/Desktop/Horizontes 0.5.lnk`.
- Desenvolvimento: este diretório `horizontes-0.5`.
- A 0.4 foi preservada, com seus arquivos, atalho e salvamentos separados.
- Executável e PCK dentro do ZIP foram comparados por SHA-256 com a pasta entregue.

## Estado comprovado

14 eras, 145 tipos de unidades em 31 linhas, 23 construções, 47 tecnologias e 23 opções de civilização (21 predefinidas, neutra e personalizada). Economia, modernizações, expansão urbana, pesquisas, habilidades, diplomacia e partidas até seis participantes. Interface real em `scripts/epoch_interface.gd`, simulação em `epoch_simulation.gd` e visuais em `epoch_view.gd`.

Passaram: dados/eras (4326), sistemas (120), elenco/persistência/sonar (593), correções finais e habilidades (12), interface/modelos (460), rede real (62) e interface conectada (10), todos sem falhas. Cinco minutos econômicos com você + 5 IAs passaram. O teste prolongado atingiu a última era em 3762,2 segundos simulados sem recursos gratuitos e validou salvar/carregar/continuar.

O executável independente passou pelos mesmos 460 testes de interface, carregando o PCK exportado. A cena principal do pacote foi aberta com OpenGL, áudio silenciado no barramento e encerramento normal; sem erros. Logs `captures/release-package.log` e `release-package-render.log`. Relatório completo: `docs/verificacao-0.5.md`.

## Correções finais

- Sonar usa alcance efetivo para visão e alvos, inclusive aliado, ignorando detectores destruídos.
- Contagem de segmentos de muralha corresponde ao total colocado.
- IAs podem escolher todos os 21 perfis predefinidos, conforme o mapa.
- IA usa calamidades e escudos pesquisados quando há alvos próximos.
- Capitais modernas sem torre medieval; depósitos, portos e fortificações com composições posteriores.
- Pesquisa chamada Manutenção robótica avançada, coerente com seu bônus de cura de máquinas; não é regeneração automática.
- Áudio encerra corretamente, inclusive ao fechar a janela. Fechamento aguarda 0,12 segundo para o motor liberar a reprodução.
- Partidas processam desconexões antes do próximo envio de estado, corrigindo erro intermitente de destinatário inexistente.
- Testes silenciosos usam `silent_test=true`. Miniaturas não aguardam frames em modo headless.
- README, manual multiplayer, escopo, catálogo e ferramentas de teste/pacote atualizados.

## Limitações e próximas solicitações

A 0.5 é jogável para testes, não o jogo inteiro concluído. Campanhas/cenários, editor de mapas, relevo navegável e relay/convites automáticos não existem. Parte das tropas/veículos compartilha modelos. Arte, animações, efeitos, balanceamento e desempenho com grandes exércitos precisam de evolução.

Multiplayer usa IP direto/UDP 24860, com LAN ou internet conforme a rede dos participantes. Foram testadas conexões locais no mesmo computador, não entre casas. Não há reconexão, migração de anfitrião ou salvamento em rede.

## Ferramentas

- Godot: `horizontes/tools/godot/Godot_v4.6-stable_win64_console.exe`, relativo à raiz do workspace.
- Python: `C:/Users/kauaa/.cache/codex-runtimes/codex-primary-runtime/dependencies/python/python.exe`.
- `tools/build_content.py`: gera os dados a partir da base 0.4 e regras próprias. Alterar gerador junto dos dados.
- `tools/build_catalog.py`: atualiza catálogo.
- `tools/test_release.ps1`: suíte de oito testes; `-Long` inclui economia prolongada.
- `tools/package_release.ps1`: exporta PCK e prepara pasta independente. ZIP/atalho foram criados e verificados separadamente.
- `tests/test_package_boot.gd`: valida a cena principal, áudio e fechamento normal. Pode ser executado com caminho absoluto e `--main-pack` para validar a distribuição.
- Capturas: `captures/epoch-menu.png`, `epoch-tree.png`, `epoch-options.png`, `epoch-civilizations.png`, `epoch-medieval.png`, `epoch-nano.png`; mostruários de unidades `epoch-units-showcase.png` e `epoch-units-future-showcase.png`.

O manual oficial do primeiro Empire Earth foi lido anteriormente e está em `horizontes-pesquisa/`, fora do jogo. Não distribuí-lo. `sources/` é somente leitura. Não usar subagentes sem pedido explícito. Comunicação curta, em português; o usuário deseja economizar uso.
