# Verificação da versão 0.2

Executada com Godot 4.6 no Windows desta máquina.

| Suíte | Verificações | Falhas |
|---|---:|---:|
| Economia e combate básico | 48 | 0 |
| Interface, configuração e eventos de mouse | 14 | 0 |
| Mundo expandido, eras, tecnologias, transporte, aviação, persistência e carga | 196 | 0 |
| IA prolongada, partida, névoa e separação | 15 | 0 |
| **Total** | **273** | **0** |

## Resultados observados

- Partida econômica de 12 minutos simulados: IA chegou à Era Industrial, com 71 pontos populacionais, porto e cidade adicional. Estoques finais não negativos. Ataques foram adiados nesse cenário para isolar progressão econômica; não foram concedidos recursos extras.
- Partida normal contra jogador sem novas ordens: vitória da IA em 242,8 segundos simulados. Esse cenário verifica que os ataques e a condição de vitória funcionam; não representa uma partida equilibrada entre jogadores ativos.
- Carga inicial de 200 pontos de unidades para cada jogador, concentradas em combate: média final de 25,28 ms por atualização em 90 atualizações de 1/30 s, sem renderização. O número de unidades diminui com baixas durante o teste. Este é um teste curto de carga, não um benchmark de FPS ou estabilidade prolongada em 400 unidades constantes.
- Telas de configuração e demonstração moderna renderizadas com OpenGL na NVIDIA GeForce GTX 1650, sem erros de script nos registros da execução final. Capturas em `captures/menu.png` e `captures/modern.png`.

## Cobertura e limites

As verificações incluem todas as combinações válidas de era inicial/final, integridade dos dados de combate, linhas de modernização, bônus, pesquisa e custos, limites de população, controle por domínio, pesca, embarque/desembarque, manutenção aérea, sonar, dano em área, formações, ordens, salvamento e névoa. A interface foi exercitada por sinais de controles e eventos de mouse dentro do Godot.

Não foram feitas sessões com jogadores humanos nem partidas multiplayer. As metas de duração e o equilíbrio competitivo dos três perfis ainda precisam de validação empírica. Não se deve interpretar o total de verificações como ausência de todos os defeitos possíveis.
