# Estado após a reformulação 0.3

As decisões integrais em `decisoes-definitivas.txt` continuam sendo a referência de regras. A correção solicitada pelo usuário orienta a abertura: uma cabana, uma pessoa, estoque zero, coleta manual, crescimento pago e inimigos separados em um mapa grande.

A abertura e o cenário 3D estão implementados e verificados. O mapa passou a 4800 × 3600, com câmera móvel, zoom e minimapa. A interface agora usa rodapé contextual e um guia progressivo. Os sistemas das quatro eras permanecem na simulação.

## Próximos refinamentos

1. Validar com o jogador se o novo começo e os comandos estão claros e se a escala transmite a experiência pretendida.
2. Substituir modelos compartilhados por representações históricas próprias de cada unidade, especialmente cavalaria, navios, aeronaves, fábricas e aeroportos.
3. Acrescentar sons, efeitos e animações de combate, identificação visual de exércitos e relevo.
4. Testar o ritmo de partidas completas e ajustar IA, coleta, expansão e deslocamento para as durações desejadas. O teste atual não valida metas de 30–120 minutos.
5. Ampliar testes de navegação e desempenho com renderização em batalhas longas e manter formações durante o percurso.

Campanhas e multiplayer não estão implementados. Heróis, fadiga, munição individual, combustível global e logística complexa permanecem fora desta fase.
