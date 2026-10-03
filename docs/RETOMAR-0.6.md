# Base jogável da 0.6 — 27/09/2026

O usuário autorizou implementar as melhorias de clareza, ociosos, ajuda, muros, câmera, mapas e desempenho. O desenvolvimento está em `horizontes-0.6`, separado da 0.5. O protocolo de rede é 6; salvamentos usam `Horizontes-preview-06`.

## Implementado

- Revisão compacta: faixa inferior removida; painéis de seleção/comandos de 80 px e minimapa de 96 px. Menus secundários de 232 px, recolhidos durante colocação. Três ações principais; demais em Mais/Criar unidades. Cabeçalho 52 px com Guia e opções. Detalhes por tooltip e mensagens temporárias. UI usa layout_hud/world_hit para redimensionamento e impedir cliques através dos painéis.
- Proporção expandida da janela sem letterbox; MAP/MINI dinâmicos; F11 alterna tela cheia respeitando preferências persistidas. Novas instalações usam tela cheia por padrão. Culling adapta-se ao viewport. Arte 3D não substituída nesta revisão.
- Botão/tecla I para localizar o próximo trabalhador ocioso; Shift seleciona todos. Ajuda contextual F1 com sete assuntos e acesso ao manual completo.
- Prévia do traçado inteiro, custo total, encaixe em extremidades, validação atômica e fila contínua de muralhas. Preenchimento das ligações na grade impede as brechas entre segmentos. Portões são construídos em espaços livres; conversão automática de muro em portão não está implementada.
- Câmera centraliza bordas/cantos, zoom 18–130, sem movimento por aproximar mouse de menus.
- Costa, lagos, arquipélago, continentes e mundo esquemático; três tamanhos. Geografia compartilhada por renderização, mineração inicial, construção, navegação, minimapa, salvamento e rede.
- Portos e transportes em costas arbitrárias; navegação por água, embarque/desembarque e rotina de invasão naval da IA.
- Índice de prédios econômicos, máscara de visão reutilizada, caminhos preservados até mudança ou invalidação, regiões de navegação que evitam buscas entre áreas desconectadas, remoção de entidades mortas do índice, minimapa em textura, modelos instanciados sob demanda, animações fora da tela suspensas e simulação a 20 passos por segundo com interpolação visual.

## Testes e entrega

Consultar `verificacao-0.6.md` e os logs em `captures/`. `tools/test_release.ps1 -Long` testa também a progressão completa sem recursos gratuitos; `tests/benchmark_base.gd` permite comparação no mesmo cenário com a 0.5. A medição de simulação não equivale a FPS ou garantia em todos os computadores.

Pacote em `distribuicao/Horizontes-0.6`, ZIP `Horizontes-0.6-amigos.zip` e atalho `C:/Users/kauaa/Desktop/Horizontes 0.6.lnk`. A revisão compacta passou em 58 verificações com OpenGL nas resoluções 1440×900, 1920×1080 e 2560×1080; 470 verificações de interface/modelos também passaram. Ver `captures/ui-compact-final.log` e `ui-frontier.log`. A 0.5 permanece disponível.

Resultado de desempenho: mesmo roteiro de 912 entidades, execuções sequenciais; média 80,06 ms por passo na 0.5 contra 24,65 ms na 0.6. Progressão prolongada até a última era em 4034,2 segundos simulados, sem falhas. Testes novos de navegação, interface e rede também passaram; detalhes no relatório.

## Escopo futuro

A expansão documentada em `../horizontes-expansao` ainda NÃO está implementada: minérios e receitas novas, 14 etapas terrestres reorganizadas, duas fases orbitais, Lua, quatro fases marcianas e múltiplos mundos simultâneos. Esta entrega preserva o conteúdo de eras da 0.5. Mundo esquemático não é cartografia exata; não há escolha manual de continente por jogador. Limitações de rede permanecem: sem relay, reconexão, migração de anfitrião ou salvamento multiplayer. Testes de rede usam o próprio computador, sem comprovar conexão entre casas.
