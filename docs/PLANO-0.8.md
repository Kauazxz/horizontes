# Horizontes 0.8 — plano e critérios de entrega

## Direção confirmada

Terra reconhecível e ampla, uma cabana e uma pessoa no início, até seis participantes. Cada participante escolhe apenas sua cor; a posição é sorteada pelo anfitrião em terra, com margem da costa e distância dos adversários. Recursos próximos equivalentes e jazidas distribuídas para exploração, com ilhas capazes de receber bases.

## Primeiro incremento implementado

- Contornos Natural Earth de domínio público, projeção plana; ilhas adicionais destinadas à exploração.
- Mundo 38.400 × 19.200, cerca de 8,43 vezes a área total anterior, mantendo tamanho de unidades e construções.
- Sorteio determinístico por semente, posições contínuas, margem de costa de 680 unidades e separação mínima de 4.800 unidades.
- Comida, madeira, pedra, ouro e ferro nas mesmas distâncias iniciais para todos (200, 240, 280, 310 e 330 unidades), em direções sorteadas; materiais avançados a 520 unidades, petróleo na costa; distribuição adicional fora das bases.
- Organização por cor e prontidão; seleção de continente removida.

Os valores serão ajustados conforme partidas reais: deslocamento, tempo para encontrar adversários, ocupação terrestre útil e desempenho. Área total não equivale a área terrestre útil.

## Implementado na entrega para testes

1. Próximo objetivo visível: requisitos cumpridos/faltantes, custos, tempo e navegação para a construção/pesquisa correspondente. Menu contextual com ícones e ajuda curta.
2. Identidade visual legível no zoom normal: trabalhador, guerreiro, médico, sacerdote e robôs; roupa e ferramenta acompanham a evolução.
3. Economia renovável: cultivo de madeira, mineração, reciclagem e síntese futura. Produção contínua com investimento, tempo e vulnerabilidade a ataques.
4. Revisão das dependências de ferramentas, metais, motores e combustível, especialmente tanques. Estatísticas de vida/dano/armadura explicadas na seleção.
5. Programa espacial guiado: requisitos de robôs/drones definidos como pesquisas ou capacidades, sem exigir manutenção manual desnecessária. Petróleo e propelente, carga, órbita, Lua, retorno e análise de materiais, fase orbital 2, sete destinos coloniais e suas quatro fases.
6. Validação automática das eras, economia, espaço, rede local, salvamentos e sobrevivência após perder a Terra. Reaproveitamento limitado de rotas, invalidado ao modificar construções ou portões, e materiais gráficos compartilhados entre trabalhadores.

O bosque fornece 12 madeira por lote de 15s. Reciclagem e síntese consomem insumos e tempo; não há estoque gratuito. Tanques históricos usam gasolina, blindados futuros usam baterias. O lançamento exige a última era terrestre e pesquisas de robótica e drones. A estação de fase 2 exige retorno de amostras da Lua.

## Validação humana antes da 1.0

Campanha humana completa sem estoque preparado, partidas entre computadores por LAN/Radmin/internet, observação do desempenho e ajuste de balanceamento. Os resultados automáticos e seus limites estão em [verificacao-0.8.md](verificacao-0.8.md).

## Critérios para a 1.0

Um jogador novo consegue produzir o segundo trabalhador e descobrir como avançar sem explicação externa. Seis jogadores recebem abertura equivalente e não começam na água ou juntos. As cadeias econômicas não têm dependências impossíveis. A campanha chega à fase colonial final sem recursos gratuitos. Troca de mapas, transporte, salvamento e ordens online preservam propriedade e estoques. Balanceamento e desempenho precisam de partidas reais repetidas; testes automáticos isolados não justificam declarar equilíbrio perfeito.

## Referências

- Manual de Empire Earth: https://oldgamesdownload.com/manual/empire-earth-windows-manual-english/ — interface contextual, avanços, mapas de ilhas e espaço de desenvolvimento em mapas maiores.
- Natural Earth: https://www.naturalearthdata.com/downloads/110m-physical-vectors/ — contornos reais da Terra.
- Licença: https://www.naturalearthdata.com/about/terms-of-use/ — domínio público, inclusive para uso comercial.

A pesquisa de vídeos ainda precisa de análise visual; localização de um vídeo não significa que a partida foi assistida.
