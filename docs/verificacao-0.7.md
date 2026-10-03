# Verificação da 0.7

## Testes realizados

- **47 verificações de expansão**: minérios desconhecidos, descoberta individual, receita e custo de automóvel, dependências, limites de passageiros, pagamento de carga, chegada única, Lua, órbita fase 2, quatro fases de Marte, seis mundos adicionais, salvamento em trânsito, pesquisa compartilhada e continuidade após perder a Terra.
- **155 verificações de regras de equilíbrio**: abertura equivalente por continente, materiais essenciais próximos, reserva de população em filas, combustível, repetição paga, reposição parcial com prazo, reservas totais equivalentes nos seis planetas adicionais, acesso à cadeia colonial e rejeição de salvamento corrompido.
- **19 verificações de interface**: organização, trocas exclusivas de continente/cor, ausência de controles duplicados, início, barra contida, porcentagem e tempo, câmera sobre menus, bloqueio de cliques nos painéis, carga sugerida, habitat local e salvamento a partir da Lua.
- **24 verificações de rede**, com anfitrião e cinco convidados ENet/UDP no mesmo computador: prontidão, cores, continentes, início, remapeamento de propriedade, sincronização de colônia, receita paga uma única vez, produção contínua, movimento, rejeição de ordens indevidas e desconexão com IA assumindo.
- **4326 verificações das 14 eras** na camada histórica, sem falhas. A campanha econômica histórica também chegou à era 13 em cerca de 67 minutos de tempo simulado, sem recursos gratuitos, e salvou/carregou corretamente.
- **Economia de cinco IAs no mundo da 0.7**, por cinco minutos simulados a partir de zero: todas desenvolveram população e quartel, sem falhas.
- **Integração da IA espacial**: a partir de uma infraestrutura e reservas finitas preparadas para o teste, a IA produziu/pesquisou, abasteceu a órbita, visitou a Lua e completou a fase 4 de Marte. Esse cenário verifica a sequência espacial; não representa uma partida inteira da pré-história até Marte sem preparação.
- Capturas reais em OpenGL de menu, organização, partida, progresso, estoque, expedições e Marte, inspecionadas visualmente.

## Desempenho

Cenário sintético com dez mapas ativos e 906 unidades, em sua maioria trabalhadores: média de **27,8 ms**, percentil 95 de **38,9 ms** e máximo observado de **48,2 ms** por passo de simulação; estado de rede compactado de aproximadamente **64 KB**. O mesmo cenário antes das otimizações específicas apresentou média de cerca de 38 ms e picos maiores.

A consulta de jazidas passou a usar índice; separação de unidades e atualização de visibilidade são distribuídas; mapas desocupados não processam ordens; envio de estados aos convidados é distribuído entre quadros. Estes números são da simulação sem renderização, neste computador, e não são uma promessa de FPS ou medida de grandes batalhas.

## Limites da conclusão

Os testes passaram nos cenários descritos. O balanceamento entre jogadores ainda é inicial e precisa das partidas de teste. As seis conexões locais verificam o jogo, não o roteador ou a conexão dos amigos; a conexão entre casas usa endereço direto ou rede virtual, sem servidor de retransmissão. Não foi feita uma campanha manual integral atravessando todos os mapas com seis pessoas reais.

Os arquivos de log e as capturas ficam em `horizontes-0.7/captures`. O pacote inclui imagens em **Visuais**, instruções de rede, catálogo histórico e licenças. A verificação do executável empacotado e a conferência dos arquivos do ZIP são registradas ao terminar a distribuição.

## Verificação do pacote de distribuição

O executável portátil final abriu menu, dados e áudio e fechou normalmente, com código de saída 0. Os testes de expansão (47) e de interface (19) também passaram carregando o arquivo Horizontes.pck exportado, e não apenas os arquivos do projeto. O empacotador gera SHA256SUMS.txt e compara o conteúdo de cada entrada do ZIP com o arquivo de origem antes de criar o atalho.
