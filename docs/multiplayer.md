# Jogar com amigos — Horizontes 0.9

Há duas formas de jogar: na mesma rede ou pela internet com conexão por endereço. Ambas usam a mesma sala, com **2 a 8 participantes no total**, incluindo IAs. Todos devem usar a mesma versão 0.9; a 0.8 não entra nesta sala. Ainda não há lista pública de salas, conta, convite por código ou servidor de retransmissão. O mapa é a Terra ampliada; cada participante escolhe sua cor. A posição é sorteada ao começar, em terra e afastada dos adversários.

## Enviar o jogo

Envie o arquivo `Horizontes-0.8-amigos.zip` que está na pasta `distribuicao`. Cada amigo precisa extrair a pasta inteira e abrir `Jogar.cmd`. O pacote inclui o jogo e o motor portátil para Windows de 64 bits; não exige instalar o editor. Não execute os arquivos diretamente dentro do ZIP.

## Na mesma rede / Wi-Fi

1. Quem vai criar abre **Com amigos → Mesma rede / Wi-Fi**, escolhe nome, civilização, população e eras. Escolhe também quantas IAs deseja e clica em **Criar sala**.
2. A sala mostra o endereço local desse computador e a porta **24860 UDP**. Se aparecer mais de um endereço, use o da conexão compartilhada com os amigos.
3. Os amigos abrem **Com amigos**, digitam esse endereço, sem acrescentar a porta, e clicam em **Entrar na sala**.
4. Cada pessoa escolhe sua cor e marca **Pronto**, inclusive o anfitrião. Ele clica em **Começar partida**.

Se o Windows solicitar acesso à rede ao abrir a sala, permita o jogo na rede usada para a partida. Redes de convidados podem impedir que os computadores se comuniquem.

## Pela internet, de casas diferentes

### Usando Radmin VPN

Entrem na mesma rede virtual do Radmin e confiram que os computadores aparecem online. No jogo, usem **Mesma rede / Wi-Fi**. Quem hospeda cria a sala; os demais digitam somente o IP do anfitrião mostrado pelo Radmin. Não é o nome da rede nem a senha; esses são usados para entrar na rede virtual. Não escreva todos os endereços juntos. O jogo não usa convite por código.

Esse caminho trata a rede virtual como rede local. Permita o jogo no firewall quando o Windows pedir. Não é necessário encaminhar a porta no roteador para esse caminho. Instruções do serviço: [ajuda oficial do Radmin VPN](https://www.radmin-vpn.com/help/).

### Conexão direta, sem rede virtual

1. Selecione **Internet · conexão por endereço**.
2. Quem cria precisa disponibilizar a porta **24860 UDP** no roteador, encaminhada para o endereço local do computador que está hospedando. O jogo não altera seu roteador automaticamente.
3. Os amigos entram com o **IP público** de quem criou. O endereço local mostrado na sala não serve para conexões externas.
4. Os demais passos são os mesmos: entrar, marcar pronto e iniciar.

Alguns provedores usam CGNAT, que impede conexões recebidas por esse caminho. Nesse caso, os amigos podem usar uma rede virtual compartilhada e entrar pelo endereço dessa rede. O jogo não instala nem configura esse serviço. A internet foi implementada como conexão direta; uma partida entre casas diferentes ainda precisa ser validada na rede dos participantes.

O uso de UDP e a necessidade de encaminhamento em redes com NAT seguem a [documentação oficial de rede do Godot](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html#hosting-considerations).

## Regras da sala

- Exemplos: você + 7 IAs; você + 1 amigo + 6 IAs; você + 7 amigos. A primeira combinação está no menu **Contra IAs**.
- Quem cria escolhe as regras. Depois de aberta, a sala mantém essas regras; saia e recrie para mudá-las.
- O criador pode reduzir a quantidade de IAs para liberar uma vaga a um amigo. O jogo recusa participantes além do limite de oito.
- Cada pessoa começa com sua própria cabana, trabalhador, recursos e exploração do mapa. Escolha a equipe antes de entrar na sala. Equipes iguais começam aliadas; jogadores sem equipe podem propor alianças recíprocas em Diplomacia. Aliados compartilham visão e podem enviar tributos.
- Quando um convidado sai durante a partida, uma IA assume sua civilização. Não há reconexão à partida já iniciada.
- Se quem criou sair, a sala termina para os outros. A tela explica a desconexão e permite voltar ao menu.
- Não há pausa, salvamento ou carregamento durante partidas com amigos. Esc abre o menu, enquanto a partida continua.
- Perder todas as cidades e habitats em todos os mundos, sem expedições em trânsito, encerra a participação daquele jogador. A partida segue entre os demais até restar um lado vencedor; aliados sobreviventes podem vencer juntos.

## O que foi testado

Seis conexões reais ENet/UDP no próprio computador: entrada, prontidão, início, movimento, compra com recursos, limite de vagas, sala mista, troca de jogador desconectado por IA e encerramento. Ordens de unidades alheias, posições inválidas e operações desconhecidas são recusadas pelo anfitrião. Isso verifica o funcionamento do jogo; não comprova a configuração de firewall, roteador ou provedor dos amigos.

