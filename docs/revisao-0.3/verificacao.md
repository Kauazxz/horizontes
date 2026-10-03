# Revisão da abertura 0.3

Data: 12/09/2026. Windows, Godot 4.6 estável, renderizador OpenGL Compatibility, NVIDIA GTX 1650. Capturas reais do viewport em 1440 × 900; não são mockups.

## Pedido e problema observado

O usuário pediu uma abertura compreensível, mais próxima do ritmo de um RTS clássico: uma cabana, uma pessoa, coleta manual, mais pessoas pagas com recursos, mapa grande e bases inimigas separadas.

A [captura anterior](01-abertura-anterior.png) confirmou três problemas prioritários: oito pontos de população e recursos prontos na abertura; unidades/edifícios representados por símbolos; ambas as bases cabendo na mesma tela. O painel lateral mostrava progressão e pesquisa antes de ensinar a coleta.

## Revisão visual e do fluxo

As imagens anterior e atual foram abertas em conjunto para comparar o começo da partida na mesma resolução.

| Etapa | Resultado observado |
|---|---|
| Entrar na partida | [Uma cabana, um trabalhador e cinco estoques zerados](../../captures/frontier-opening.png). A pessoa começa selecionada, sem coletar automaticamente. |
| Entender onde coletar | Árvores, arbustos com frutas e rochas em 3D; nomes dos cinco recursos próximos à aldeia; instrução de clique direito. |
| Coletar e crescer | O trabalhador anda, carrega e entrega comida. O botão mostra 45 comida, fica desabilitado sem saldo e cria a pessoa com produção temporizada. |
| Segundo trabalhador | [Captura após coleta e recrutamento reais na simulação](../../captures/frontier-recruited.png), sem conceder recursos ao jogador para esse cenário. |
| Construir | Ações do trabalhador levam ao catálogo de edifícios. Posicionamento indica terreno válido/inválido. O guia avança para treinamento de soldados após o quartel. |
| Explorar | Mapa 4800 × 3600, bases a cerca de 3413 unidades; inimigo oculto; setas, bordas, botão do meio, zoom, minimapa e retorno à cabana. |

A interface está organizada em recursos no topo, guia curto no canto e seleção/comandos no rodapé. Construção e pesquisa abrem a partir da seleção pertinente. A apresentação 3D é estilizada e continua distante da arte histórica final pretendida; várias unidades e construções posteriores compartilham modelos, incluindo cavalaria sem montaria. Isso está explicitado no README.

## Verificação funcional atual

- `test_frontier.gd`: **88 verificações, zero falhas**. Inclui menu, abertura mínima, separação das bases, névoa, projeção da câmera, seleção por cliques, coleta, estoque, botão de criação, pagamento, progresso, segundo trabalhador, construção, guia, acesso aos edifícios, minimapa, zoom, pausa, salvamento e carregamento dos 33 modelos de unidade.
- `test_world.gd`: **196 verificações, zero falhas**. Catálogo, eras, tecnologias, custos, modernizações, população, marinha, desembarque, aviação, combate, formações, ordens, salvamento e ensaio de 400 unidades.
- `test_campaign.gd`: **15 verificações, zero falhas**. IA econômica prolongada, ataques, visão/exploração, separação e rejeição de salvamento incompatível.
- Total: **299 verificações atuais, zero falhas**. Os testes da interface 2D anterior não estão incluídos nesse total.

Os testes de interface inserem eventos de mouse no viewport do Godot e acionam os controles reais. As capturas foram renderizadas na GPU e inspecionadas separadamente. Isso não substitui uma sessão de usabilidade com o usuário.

## Partidas simuladas e correções encontradas

No ensaio de economia de 25 minutos, sem estoque extra e com ataques adiados, a IA chegou à Era Industrial, construiu porto e segunda cidade, e terminou com 170 pontos de população. Na partida normal contra jogador parado, venceu por volta de 664,5 segundos.

Foi corrigida a seleção da célula acessível ao redor de prédios: escolher um canto arbitrário podia deixar o trabalhador longe demais para construir ou entregar recursos. A célula livre mais próxima do objetivo agora é escolhida. Também foi incluída reserva de recursos para infraestrutura, evitando que recrutamento e pesquisa consumam o orçamento de construção.

O ensaio curto de combate com 400 unidades mediu aproximadamente 26 ms por atualização sem renderização. Não mede o FPS do novo cenário 3D nem garante desempenho em partidas longas.

## Limites

O percurso inicial solicitado funciona e tem evidência de teste. Ainda faltam diferenciação histórica de todos os modelos, sons, efeitos completos de combate, relevo, campanhas e multiplayer. As durações de partida previstas nas decisões originais e o balanceamento dos três modos exigem sessões com jogadores. O foco desta entrega foi a abertura, a compreensão dos comandos e a escala do território.
