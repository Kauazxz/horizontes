# Verificação da prévia 0.4

12/09/2026 · Windows · Godot 4.6 · OpenGL Compatibility · GTX 1650.

A versão 0.4 foi desenvolvida separadamente da 0.3, com outra pasta de salvamentos. As capturas abaixo são do jogo executando em 1440 × 900. A versão antiga e a partida aberta pelo usuário não foram encerradas.

## Resultado dos pedidos

| Pedido | Resultado |
|---|---|
| Menu antes do jogo | Escolhas de civilização, população, eras, modalidade e tipo de partida |
| Você + até cinco IAs | Cinco opções explícitas; seis civilizações independentes no limite máximo |
| Amigos e IAs | Sala real ENet/UDP, criar/entrar por endereço, lista de participantes, prontidão e limite de seis |
| Mesma rede e internet | Conexão direta em ambos os casos; instruções para IP público, UDP 24860 e redes com CGNAT |
| Câmera se movendo ao usar o rodapé | Removido movimento automático nas bordas; setas, botão do meio e minimapa permanecem |
| Casa na prévia da muralha | Prévia e miniatura usam o modelo correspondente à construção escolhida |
| Derrota parecendo travamento | Tela de resultado, tutorial oculto, ordens bloqueadas, repetir ou voltar ao menu |
| Melhorar apresentação | Árvores e pessoas com proporções novas, cavalos animados, texturas naturais, cores por participante e câmera limitada ao terreno |

## Capturas e comparação

- [Menu: você + 5 IAs](../../captures/menu-06.png)
- [Menu para amigos e internet](../../captures/menu-friends.png)
- [Prévia correta e miniaturas das construções](../../captures/wall-actions.png)
- [Tela de derrota](../../captures/defeat-screen.png)
- [Abertura em 3D](../../captures/frontier-opening.png)

A referência enviada pelo usuário da muralha e a captura nova foram abertas na mesma revisão visual. Na referência, a ordem “Muralha” mostra uma casa translúcida; na prévia nova, mostra um trecho de parede e o botão exibe a mesma geometria. As resoluções e momentos de partida diferem, portanto essa comparação é funcional e visual, não uma comparação pixel a pixel. Custos dos botões foram ajustados após detectar truncamento; agora usam abreviações, com valores por extenso nas dicas.

Os grandes triângulos claros fora do mapa deixam de aparecer porque toda a área projetada da câmera fica dentro do terreno. Uma primeira versão das texturas ficou granulada e clara demais; foram gerados mipmaps e ajustadas as cores antes das capturas finais.

## Testes concluídos

**463 verificações sem falhas**, mais um ensaio de economia com seis participantes:

| Suíte | Verificações | Resultado |
|---|---:|---|
| Abertura, interface e modelos | 88 | Passou |
| Lobby, seis civilizações, derrota, prévias e câmera | 99 | Passou |
| Combate, transporte, evolução e persistência | 196 | Passou |
| Campanha e economia prolongada | 15 | Passou |
| Rede real ENet/UDP | 55 | Passou |
| Interface de anfitrião e convidado conectados | 10 | Passou |

As conexões de rede foram reais, por loopback, no mesmo computador. Foram exercitados seis humanos; três humanos + três IAs; dois humanos + quatro IAs; prontidão; recusa de sala cheia; liberação de vaga ao remover IA; ordens, movimento e pagamento; rejeição de comandos sobre unidades de terceiros; derrota individual; substituição de convidado desconectado por IA; e retorno dos convidados ao menu quando o anfitrião encerra a sala.

O teste da interface conectada confirmou as opções do anfitrião no menu do convidado, início em sua própria base, seleção do seu trabalhador e transição para derrota sem encerrar os demais jogadores.

Em cinco minutos simulados com cinco IAs, todas criaram quartel, oficina, casa e estábulo, atingindo populações entre 18 e 25, sem estoque inicial extra. O teste prolongado de 25 minutos, com ataques adiados para isolar a economia, chegou à Era Industrial e a 170 pontos de população. Em outra partida, a IA derrotou um jogador sem defesa aos 664,5 segundos.

O ensaio curto com 400 unidades mediu aproximadamente 30 ms por atualização sem renderização na última execução. Essa medida varia com a carga do computador e não garante taxa de quadros em uma batalha longa de seis jogadores.

## Pacote e limites

O pacote portátil contém a engine, o PCK exportado e as licenças. O PCK foi aberto e iniciou uma partida sem erros. O ZIP é destinado a computadores Windows de 64 bits.

Ainda não foi feita uma partida entre computadores em casas diferentes: o funcionamento depende de firewall, roteador e provedor, conforme explicado em [Jogar com amigos](../multiplayer.md). Não há servidor público de salas ou retransmissão, convite por código, equipes, reconexão, migração de anfitrião ou salvamento online.

Arte específica para todas as eras/unidades, sons, efeitos de combate completos, terreno com relevo e balanceamento com jogadores continuam pendentes. O código e a arte são originais ou licenciados; a prévia não reproduz a variedade artística de Empire Earth.
