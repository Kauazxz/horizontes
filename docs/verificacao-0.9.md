# Verificação da 0.9

Registro do que foi rodado em cada entrega e do que não foi. Máquina: Ryzen 5 3600,
GTX 1650, Windows 11, Godot 4.6 estável. Plano: [PLANO-0.9.md](PLANO-0.9.md).

## 0.9.1.1 — Materiais, extratoras e energia (29/11/2026)

### O que mudou

- O mapa da Terra gera só comida, madeira, pedra, ouro e ferro.
- Os doze materiais avançados são descobertos na Universidade (antiga Academia).
- Extratora por material, uma por cidade, a até 420 unidades dela. Três níveis:
  8, 12 e 16 unidades a cada 20 s. Gasta 4 de comida por nível no ciclo; sem comida
  para e volta sozinha.
- Energia por território: roda d'água 4, moinho 3, usina a carvão 12 (queima 4 de
  carvão por ciclo), placa solar 8. Pedem energia as extratoras de nível 2 e 3 e,
  da era 8 em diante, fundição, refinaria, eletrônica e fábricas. Sem energia a
  extratora rende como nível 1 e a indústria anda na metade da velocidade.
- Plataforma de petróleo: na água junto à costa, ao alcance de um Porto, uma por Porto.
- Fundição, refinaria e eletrônica de jogador humano repetem a receita por padrão.
- Salvamento na versão 6 e rede na versão 9: a 0.8 não abre partidas nem entra
  em salas da 0.9. Pasta de dados do usuário: `Horizontes-0.9`.

Todos os números estão em `data/extraction.json`.

### Verificado por teste automático

`tools/test_release.ps1`, 13 testes, todos sem falha:

| Teste | Verificações |
|---|---|
| test_epochs | 4326 |
| test_epoch_systems | 120 |
| test_epoch_roster | 593 |
| test_release_systems | 12 |
| test_earth08 | 272 |
| test_progression08 | 27 |
| test_expansion | 48 |
| test_expansion_balance | 233 |
| test_expansion_ui | 20 |
| test_expansion_network | 24 |
| test_expansion_economy | partida de 5 min com 6 jogadores |
| test_version_notice | 12 |
| test_extraction09 (novo) | 58 |

O `test_extraction09` cobre: ausência de jazida avançada; descoberta na Universidade e
não na cidade; recusa de material desconhecido, de ponto fora do raio e de segunda
extratora na mesma cidade; rendimento exato por nível; parada sem comida e retomada
sem ordem; compra de níveis; era 8 com zero de carvão sem nenhuma extratora parar;
indústria na metade da velocidade sem energia; usina com e sem carvão; plataforma
com e sem Porto; salvar e carregar nível, relógio e cidade; ordem de rede de nível
aceita do dono e recusada de outro jogador; extrator colonial; IA construindo
extratora sozinha.

Fora da bateria oficial, também sem falha: `test_expansion_ai`, `test_compact_ui`,
`test_network_ui`, `test_six_economy`, `test_epoch_campaign`.

### Verificado na tela

`tests/capture_extraction09.gd` gera `captures/091-extratoras.png`,
`091-parada.png` e `091-construir.png`. Conferido nas capturas: modelos das
extratoras com a cor do minério, usina e placa solar, medidor "Energia 27 / 3",
"!" sobre extratoras sem comida, linha de estado da seleção, botão "Melhorar ·
nível 3" e "Universidade" na lista de construção.

### Testes antigos alterados

- `test_earth08`, `test_expansion`, `test_expansion_balance`: verificavam jazidas
  avançadas na Terra; passam a verificar que elas não existem e que a descoberta
  libera a extratora.
- `test_progression08`: a plataforma era colocada sobre jazida de petróleo; passa
  a ser colocada perto de um Porto.
- `test_expansion_ai`: limite de 900 s para 960 s de jogo. Medido: a IA completa a
  fase 4 de Marte em 890 s na 0.8 e em 915 s na 0.9.1. Os 25 s a mais são a
  indústria colonial andando na metade da velocidade até a placa solar ficar pronta.

### Já falhava na 0.8, sem relação com esta entrega

Rodados também numa cópia da `main`, com as mesmas mensagens:

- `test_base06`: 1 falha em 172 ("Large map dimensions: earth").
- `test_campaign`: 5 falhas em 15 (IA da camada antiga sem recursos aos 25 min).
- `test_interface`: não termina em 200 s.

### Não verificado

- Partida jogada por uma pessoa do início ao fim com as regras novas.
- Partida em rede entre dois computadores. A ordem de rede nova foi testada
  chamando a validação do anfitrião direto, sem conexão real.
- Equilíbrio dos valores de partida (rendimento, comida, custos, geração).
- `test_campaign08` (campanha longa, opção `-Long` do script) não foi rodado.
- Prévia de construção em vermelho quando a regra do jogador recusa o ponto:
  o código consulta a regra, mas não há captura nem teste disso.
- Pacote de distribuição: `tools/package_release.ps1` e `tools/bundle_release.py`
  ainda apontam para pastas `Horizontes-0.8`. Nada foi empacotado nem publicado.

### Limites conhecidos

- Na lista de construção as extratoras ficam abaixo da rolagem; a grade de ícones
  com abas é a etapa 0.9.2.
- A barra de recursos ainda não mostra os materiais com "?"; também é da 0.9.2.
- A IA constrói no máximo uma extratora de cada material por cidade e um gerador
  de cada tipo, e só constrói gerador onde falta energia.
- Extratora cuja cidade foi destruída continua funcionando.
