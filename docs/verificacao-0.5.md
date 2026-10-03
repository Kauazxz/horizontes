# Verificação da versão 0.5 — 12/09/2026

Entrega para testes do usuário em Windows de 64 bits, Godot 4.6, renderizador de compatibilidade. A 0.4 e seus salvamentos permanecem separados.

## Resultados obtidos

| Teste | Resultado | Evidência |
|---|---|---|
| Dados, requisitos e 14 eras | 4326 verificações, zero falhas | captures/release-epochs.log |
| Economia, pesquisa e sistemas civis | 120 verificações, zero falhas | captures/release-systems.log |
| 31 linhas, sucessores, melhorias e salvamento | 593 verificações, zero falhas | captures/release-roster.log |
| Muralhas, conversão de edifícios, proteção de templos e habilidades da IA | 12 verificações, zero falhas | captures/release-advanced.log |
| Interface 0.5, abertura, coleta, construção e modelos nas eras | 460 verificações, zero falhas | captures/release-interface.log |
| Seis conexões reais ENet, comandos e desconexões | 62 verificações, zero falhas | captures/release-network.log |
| Interface 0.5 conectada, prontidão, derrota e encerramento da sala | 10 verificações, zero falhas | captures/release-network-ui.log |
| Você + 5 IAs, cinco minutos simulados | Zero falhas; todas as IAs ampliaram a economia e construíram quartel | captures/release-six.log |
| Economia prolongada, salvamento e continuação | IA atingiu a última era em 3762,2 segundos simulados; zero falhas | captures/release-economy.log |
| Renderização real em OpenGL | Menu, eras, civilizações, opções, Idade Média e nanotecnologia capturados | captures/epoch-*.png |
| Pacote independente | Mesmos 460 testes de interface usando o executável e os recursos exportados | captures/release-package.log |
| Abertura e saída do pacote | Menu, dados, reprodução de áudio silenciada e fechamento normal sem erros | captures/release-package-render.log |

O teste prolongado isola a economia do combate e não fornece recursos grátis à IA. Seu nome histórico, test_epoch_campaign, não significa que haja uma campanha jogável. Contagens incluem validações repetidas de dados, não representam cobertura integral.

## Correções no fechamento

- Sonar pesquisado permite detectar e selecionar alvos até o alcance efetivo; detectores destruídos deixam de revelar submarinos.
- Muralhas retornam a quantidade realmente paga e colocada, inclusive quando a pessoa já construía outra estrutura.
- Todas as 21 civilizações predefinidas participam da escolha das IAs, conforme o mapa.
- IAs usam calamidades e escudos pesquisados perto de adversários.
- Capitais, depósitos, portos e fortificações posteriores receberam composições adequadas à fase tecnológica.
- Manutenção robótica avançada descreve corretamente seu bônus de cura recebida por máquinas; não promete regeneração autônoma.
- Áudio para ao silenciar a música e ao fechar o jogo; testes silenciosos não iniciam reprodução.
- Fechamento normal aguarda a liberação do áudio antes de encerrar; foi corrigido um aviso de recurso de áudio retido na saída.
- Saídas de jogadores são processadas antes do próximo envio de estado, eliminando envios para participantes já desconectados.
- Testes de interface agora usam a entrada real da 0.5; a rotina de verificação também procura erros nos logs, além do código de saída.

## Limites da comprovação

Conexões de rede foram locais ao mesmo computador. Não houve teste entre casas nem comprovação das configurações de rede dos amigos. O teste econômico com seis participantes não mede fluidez gráfica de exércitos grandes. O balanceamento de uma partida longa com pessoas ainda depende do teste do usuário.

Campanhas/cenários, editor de mapas, relay e convites automáticos não estão incluídos. Várias unidades compartilham modelos. Detalhes de arte, animações, relevo e efeitos continuam em desenvolvimento.
