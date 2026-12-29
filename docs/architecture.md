# Arquitetura e manutenção

## Fluxo da partida

A raiz em `main.gd` coordena a sessão. O enum `MatchState.Mode` representa menu, partida, pausa, conclusão do treino e derrota. O texto exibido ao jogador pertence ao HUD. A raiz continua recebendo eventos enquanto a árvore está pausada. Os filhos da sessão e os temporizadores de descarte param até a retomada.

A simulação avança em `_physics_process`. A sessão atualiza os relógios da arma, sincroniza a pose dos inimigos com os colisores, integra os projéteis, processa os impactos e executa o treino ou o combate. A câmera e o rifle usam `_process` para apresentação. Preserve essa divisão ao adicionar efeitos. Uma animação pode ler o relógio do ferrolho, mas a cadência deve continuar independente do FPS de renderização.

| Área | Responsabilidade |
| --- | --- |
| `src/player/controller.gd` | Movimento e colisão do jogador. Emite os sinais de deslize e aterrissagem |
| `src/player/rifle_view.gd` | Modelo em primeira pessoa, mãos e poses |
| `src/combat/weapon.gd` | Estado individual, recarga, cadência, fila de disparo e sinais |
| `src/combat/timing.gd` | Linha de tempo de referência da animação |
| `src/config/` | Dados editáveis e validação de arma, movimento e encontro |
| `src/combat/health.gd` e `damage_event.gd` | Vida individual, dano por zona, ferimento e morte |
| `src/persistence/` | Perfil local, validação, migração, cópias de segurança e snapshots |
| `src/ui/match_state.gd` | Estado da sessão, pontuação e recordes |
| `src/player/view_motion.gd` | Movimento de câmera e corpo consumido pela animação |
| `src/combat/ballistics.gd` | Cálculos sem dependência da cena, em metros e segundos |
| `src/combat/projectile.gd` | Estado de um tiro, consulta física reutilizada e tempo restante após contato |
| `src/actors/hunter.gd` | IA, saúde, regiões de acerto e sinal de disparo |
| `src/actors/ragdoll.gd` | Transfere as peças visíveis para corpos e juntas com duração limitada |
| `src/render/geometry.gd` | Primitivas e materiais compartilhados dentro de cada construtor |
| `src/render/impact_effects.gd` | Partículas e manchas em três MultiMeshes com capacidade limitada |
| `src/world/district.gd` | Bairro procedural, iluminação, atmosfera e chuva |
| `src/ui/hud.gd` | Menu, mira, confirmação de impacto e resultados |

## Invariantes para mudanças

- Os projéteis consultam a camada 1. A camada 2 contém estojos e ragdolls. Um tiro exclui o jogador e cada corpo já atravessado, mantendo a fração restante do ciclo.
- Ao acrescentar uma região, registre a forma e o nó visual juntos em `Hunter.add_zone`. Verifique multiplicadores, sincronização, fragmentação e montagem do ragdoll. A ordem das formas determina o índice devolvido pela física.
- Os materiais e malhas da cache são compartilhados. Duplique o recurso antes de personalizá-lo. Preserve os arquivos `.uid` ao renomear scripts e shaders.
- Mantenha alterações do jogo fora de `addons/`. O plugin Godot AI já incluído possui licença própria. A formatação automática cobre apenas o código do projeto.
- O HUD recebe `MatchState`. A apresentação da arma recebe `Weapon` e `ViewMotion`. Mantenha essas interfaces independentes da raiz da cena. Veja [dados e persistência](data.md).

## Validação

Adicione um script executável derivado de `SceneTree` em `tests/`. O verificador descobre os arquivos diretamente nessa pasta. O sufixo `_benchmark.gd` reserva um cenário para medições. Coloque utilitários em `tests/support/`. Use `await unload_game()` nos testes com áudio. O programa de verificação trata erros de script, vazamentos no encerramento e tempo excedido como falhas, inclusive quando o Godot retorna código zero.

O conjunto cobre definições, isolamento de estado, gravação, retomada, migração, trajetória, penetração, dano por região, fragmentos, juntas, limpeza, comandos, recarga, pausa e os treinos. Antes de integrar uma mudança, rode `make check benchmark`. Para alterações visuais rode também `make visual`, compare as imagens e teste o controle manualmente.

## Medições

O teste da cena inclui a montagem da raiz e nove inimigos após carregar a cena. Conta recursos distintos e instâncias. O teste de efeitos simula 54 impactos ao longo de 720 ciclos com semente fixa e registra mediana, P95, custo dos ciclos com novos impactos e pico de nós adicionais.

Compare pelo menos três execuções alternadas no mesmo computador e na mesma versão do motor. Os limites da CI são estruturais para evitar falhas causadas por carga variável do servidor. Revise esses limites quando a composição da cena mudar intencionalmente. O tempo medido pelo teste de impactos cobre apenas as rotinas de efeitos. Para desempenho gráfico, registre o tempo por quadro e as chamadas de desenho em uma build de jogo com GPU representativa.

### Referência local

Godot 4.7 estável oficial, Linux, Intel i7-1165G7, modo headless a 120 Hz. Medianas de três execuções alternadas para cada versão durante a reorganização inicial.

| Medida | Antes | Depois |
| --- | ---: | ---: |
| Montagem da cena com nove inimigos | 133,94 ms | 90,19 ms |
| Instâncias de malha | 2.833 | 2.833 |
| Malhas distintas | 2.833 | 462 |
| Materiais distintos | 2.833 | 115 |
| CPU por ciclo de efeitos | 1,011 ms | 1,002 ms |
| P95 da CPU de efeitos | 1,188 ms | 1,172 ms |
| Pico de nós adicionais no teste de impactos | 54 | 54 |

A melhoria mais clara ocorreu na montagem. As variações do custo por ciclo de efeitos ficaram dentro da dispersão das amostras.
