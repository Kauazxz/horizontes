# Verificação — Horizontes 0.6, base jogável

27/09/2026. Expansão espacial e novas cadeias de materiais não estão incluídas.

## Revisão da interface compacta

- 58 verificações com renderização OpenGL, sem falhas: proporções 1440×900, 1920×1080 e 2560×1080; limites e separação dos painéis; acesso às ações secundárias; recolhimento da construção; cancelamento de muro sobre a interface sem cobrança; ajuda; pausa; recrutamento e cancelamento de fila. A comparação de proporções admite um pixel lógico de arredondamento.
- 470 verificações de abertura, economia inicial, interface e modelos passaram novamente. Logs: `ui-compact-final.log` e `ui-frontier.log`.
- Interface conectada: 12 verificações repetidas, sem falhas (`ui-network-final.log`). O PCK atualizado passou nas 58 verificações de interface compacta (`ui-package-compact.log`), e o executável distribuído abriu menu/dados/áudio e fechou normalmente com OpenGL (`ui-package-render.log`).
- Capturas reais em `captures/ui-*.png` e `06-*.png`. Estoques de 5000 nas capturas de teste foram preparados apenas para testar botões; partidas normais continuam iniciando em zero.
- Esta revisão altera apresentação e acesso a comandos; não implementa os novos materiais nem troca a arte 3D. Novas instalações abrem em tela cheia; configurações existentes são mantidas e F11 permite alternar.

## Funcional

- Catálogo/eras: 4326 verificações, sem falhas.
- Sistemas: 120 verificações, sem falhas.
- Elenco, persistência e sonar: 593 verificações, sem falhas.
- Habilidades e regressões finais: 12 verificações, sem falhas. A regra de muralha foi alterada de construção parcial para rejeição atômica; os testes correspondentes foram atualizados.
- Base 0.6: 172 verificações, sem falhas. Inclui ociosos, cobrança/fila/encaixe de muros, quatro terrenos novos com seis posições iniciais e recursos, navegação entre ilhas, embarque sem duplicação, desembarque, geografia em snapshots e salvamento.
- Invasão naval da IA: embarque de quatro tropas, travessia, desembarque na ilha adversária e ordem de ataque, sem falhas. Esse cenário é uma montagem de teste; não comprova o balanceamento econômico de todas as partidas insulares.
- Interface e modelos: 470 verificações, sem falhas. Inclui ajuda, seleção de ocioso e alcance dos quatro cantos nos limites do zoom. Renderização cria modelos visíveis sob demanda; testes antigos que exigiam modelos de inimigos ocultos foram ajustados para conferir ausência de vazamento e presença dos atores visíveis.
- Rede ENet local: 62 verificações, sem falhas; seis participantes reais no mesmo computador.
- Interface conectada: 12 verificações, sem falhas; anfitrião/convidado recebem as mesmas regras, terreno de arquipélago e tamanho.
- Economia com cinco IAs por cinco minutos simulados: sem falhas.
- Progressão prolongada sem recursos gratuitos: IA chegou à era 13 (14.ª era) em 4034,2 segundos simulados, aproximadamente 67 minutos. Salvamento, carregamento, continuação e transmissão do estado passaram, sem falhas.

Logs em `captures/*-release.log`, `base06.log`, `ai-transport.log` e `visual.log`. Capturas de menu, sala, partida, ajuda e muralhas foram produzidas com OpenGL na GeForce GTX 1650 e inspecionadas visualmente.

## Comparação de desempenho

Mesmo computador, mesmo roteiro `tests/benchmark_base.gd`, execuções sequenciais da 0.5 e da 0.6 após encerrar os outros testes. Seis civilizações, 912 entidades, incluindo 900 trabalhadores adicionais (240 recebem coleta), 360 passos de 1/30 s e descarte dos primeiros 30 passos. Este teste é de simulação, sem renderização.

| Tempo por passo | 0.5 | 0.6 |
|---|---:|---:|
| Média | 80,06 ms | 24,65 ms |
| Percentil 95 | 107,77 ms | 34,65 ms |
| Máximo observado | 144,80 ms | 35,93 ms |

Redução aproximada de 69% no tempo médio deste cenário. Não equivale a um aumento garantido de FPS nem reproduz exatamente a partida em que o usuário relatou travamentos. Combates grandes, tamanho de mapa, sombras, conexão e computador continuam afetando o desempenho.

Registros brutos: `benchmark-05-final.log` e `benchmark-06-final.log`. A versão jogável usa 20 passos de simulação por segundo e interpolação visual; o roteiro usa passos idênticos nas duas versões para comparação.

## Limites

- Rede testada no próprio computador, não entre casas ou computadores físicos diferentes.
- Mundo é um mapa esquemático com regiões iniciais automáticas; sem editor ou seleção manual de continente.
- Portão precisa de espaço livre; não há conversão automática de um segmento existente.
- Ajuda rápida é organizada por assunto; não há busca por texto.
- Não há relevo navegável, reconexão, migração de anfitrião, relay ou salvamento multiplayer.
- Pacote independente: 470 verificações da interface/modelos executadas a partir do PCK exportado, sem falhas. Menu, dados, áudio e fechamento normal testados com OpenGL no executável distribuído. Registros: `release-package.log` e `release-package-render.log`.
