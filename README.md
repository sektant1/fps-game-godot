# Dead Air

FPS em primeira pessoa feito em Godot 4.7, com rifle de ferrolho, submetralhadora, pistola, dois treinos e combate por pontuação. A cena inicial é [village.tscn](village.tscn). O cenário, as armas e os personagens são montados em GDScript.

## Jogar

Abra `project.godot` no Godot 4.7 estável e pressione F5. O projeto usa o renderizador Compatibility e física a 120 Hz.

### Pinefall · Refúgio e mercado

Use WASD para caminhar e E perto de uma banca ou porta. Esc fecha a tela atual. Na vila, Esc e depois E encerram o jogo.

- **Raids** abre o quadro no centro da vila. Escolha o kit com 1, 2 ou 3, use H para incluir um medicamento e E para sair. O rifle custa 5 sucatas e a submetralhadora custa 3. A pistola é gratuita e está em todos os kits.
- **Stash** guarda automaticamente a carga extraída. Pressione E com o depósito aberto para ampliar a mochila em duas vagas. As três melhorias custam 2, 3 e 4 circuitos.
- **Market** mostra o estoque, o caixa, os salários, as vendas e a reputação. Selecione um comerciante com 1–3. E vende uma unidade da sua reserva e B compra uma unidade da banca. O preço depende do estoque. Vendas para moradores e visitantes dão experiência ao comerciante. Com 4 e 8 vendas ele sobe de nível, melhora o preço de compra para o jogador e aumenta o valor das exportações.
- **Range** dá acesso a Highrise e aos treinos. Use B no menu de Highrise para voltar à vila.

Cada incursão avança um dia de mercado. Extrações e boas vendas atraem caravanas maiores. Fracassos, falta de estoque e caixa baixo reduzem a reputação. Mara permanece na vila e negocia sucata. Ivo abre a banca de circuitos a partir de 3 de reputação e Sana oferece medicamentos a partir de 6. Ao chegar a 9, a vila vira entreposto comercial. Os comerciantes preservam a experiência quando fecham e reabrem. O mercado paga salários, os moradores gastam parte da renda nas bancas e visitantes trazem créditos de fora.

### Rail Depot · Incursão solo

Há cinco minutos para explorar os galpões e contêineres, recolher ao menos um item das caixas douradas com E e permanecer por três segundos na saída verde. A disposição dos prédios, a carga e a posição da saída variam. H consome um medicamento para recuperar até 40 de vida. Tab mostra a carga e as armas. Cada arma tem dois carregadores de reserva.

Durante a incursão, o indicador **MAG 23 + 1** representa 23 cartuchos no carregador e um na câmara. **SPARE** mostra cada carregador reserva e **LOOSE** mostra a munição avulsa do calibre correspondente.

- **R** troca pelo carregador mais cheio e guarda o anterior com as sobras. Uma recarga com cartucho na câmara pode deixar a arma com a capacidade do carregador mais um. Quando a arma esvazia, pressione R para recarregar. O ciclo é mais longo.
- **E** abre as caixas marcadas. A munição avulsa vem junto com a carga. A Rook-9 e a Vesper usam o mesmo estoque de 9 mm, com carregadores separados. O rifle usa 7,62 mm.
- **P** começa a preencher os carregadores reserva da arma equipada. Cada cartucho leva tempo. Pressione P novamente, atire, recarregue ou mude de arma para interromper. Os cartuchos já colocados permanecem no carregador.
- **B** alterna entre semiautomático e automático na Rook-9. **Tab** permite conferir as duas reservas de cada arma.

Os carregadores e a munição avulsa são específicos de cada incursão. Highrise e os treinos mantêm a recarga automática ao esvaziar e a reserva ilimitada.

Extrair devolve o custo da arma principal se ela ainda estiver no inventário. Morrer, abandonar com Esc e M ou fechar o jogo durante a incursão custa o kit, a carga e o medicamento levado. A vila registra a saída antes do combate e resolve uma incursão interrompida como perda ao reabrir. O progresso da vila fica em `user://hideout.json`, separado dos saves de Highrise.

Em **Highrise**, você começa na janela de uma torre, 56 metros acima da avenida. Procure os visores vermelhos nos escritórios iluminados e nas calçadas abaixo. As patrulhas caminham, fazem pausas e recebem reforços. Os treinos e os saves anteriores a Highrise continuam no distrito original.

### Highrise · Night Shift

Observe as rotas antes de atirar. O primeiro disparo inicia uma contagem de 120 segundos. As patrulhas aceleram e começam a revidar. Quando aparecer o aviso de exposição, saia da linha de visão para interromper a mira. Eliminações não restauram vida em Highrise.

Após 3 eliminações, vá à porta atrás da bancada e permaneça na área amarela por 1,5 segundo para extrair. A extração rende 350 pontos extras. Se decidir ficar, o bônus sobe para 900 com 6 eliminações e 1.800 com 9. Só vale o maior bônus atingido. Se o tempo ou a vida acabar, você perde o bônus. O inventário e a pausa congelam o relógio.

### Controles

| Ação | Comando padrão |
| --- | --- |
| Iniciar combate ou retomar | Clique esquerdo |
| Treino rápido ou longa distância | T ou L no menu |
| Mover, correr, pular | WASD, segurar Shift ao avançar, Espaço |
| Inclinar para os lados | Segurar Q ou E |
| Agachar ou levantar | Ctrl ou C |
| Deitar ou levantar | Z |
| Avançar rapidamente, deslizar ou mergulhar | Alt, X no chão ou no ar |
| Lanterna, laser | F, L durante a partida |
| Atirar, mirar | Botões esquerdo e direito do mouse |
| Recarregar, inspecionar | R, I |
| Abrir ou fechar o inventário | Tab |
| Equipar pela posição ou alternar | 1, 2, 3 ou roda do mouse |
| Largar a arma equipada ou recolher a mais próxima | G ou V |
| Pausar, voltar ao menu | Esc, depois M |
| Salvar combate | Esc, depois F5 |
| Continuar do último save | F9 no menu |
| Ajustar sensibilidade e campo de visão | ← → e ↑ ↓ no menu ou na pausa |

O inventário pausa a partida. Clique para equipar, arraste entre posições para reorganizar ou use o botão direito para largar. Também dá para arrastar uma arma até a faixa inferior e clicar ali para recolher a mais próxima. Se largar a última arma, você fica desarmado.

O Arctic Warfare tem 6 tiros. A Rook-9 dispara em modo automático com 24 cartuchos e a Vesper P9 dispara uma vez por clique com 12. Em Highrise e nos treinos, a reserva é ilimitada. A recarga fica suspensa ao guardar ou largar a arma e continua ao reequipar. O save mantém a ordem, a arma equipada, os carregadores e a posição das armas largadas.

Com o rifle, ao segurar o botão direito, a luneta amplia apenas a imagem dentro da lente. O campo de visão da câmera permanece no valor escolhido. O Arctic Warfare usa uma segunda câmera de 12° na luneta.

Os atalhos ficam em **Project Settings → Input Map**. Mantenha os textos de ajuda do HUD em sincronia com mudanças nos controles.

## Dados e progresso

Selecione a raiz de `main.tscn` no Inspector para trocar as definições de arma, movimento e encontro. Os valores padrão estão em [data/](data/). Consulte [como criar variantes e manter os saves](docs/data.md).

Highrise tem um slot manual de combate. F5 substitui o slot e mantém a partida pausada. F9 carrega esse ponto no menu, inclusive após fechar o jogo. O treino não permite salvar ou continuar. A melhor pontuação de combate, os menores tempos de treino e as preferências são gravados automaticamente em `user://`.

## Desenvolver

Em Linux, use GNU Make, Python 3 com venv e Godot 4.7. Se o executável estiver fora do PATH, defina a variável de ambiente `GODOT` com o caminho absoluto. A instalação das ferramentas de estilo fica em `.venv`.

```sh
make setup
make check
make run
```

| Comando | Resultado |
| --- | --- |
| `make format` | Formata o GDScript do jogo e dos testes |
| `make lint` | Verifica formatação e regras do GDLint sem alterar arquivos |
| `make test` | Importa o projeto e executa os testes em processos separados |
| `make check` | Executa lint e testes |
| `make benchmark` | Mede montagem de cena e efeitos, verificando limites de recursos |
| `make visual` | Salva capturas em `build/screenshots/`. Requer exibição gráfica |
| `make handling` | Verifica 240 quadros do movimento do rifle e gera `build/handling.mp4` e `build/handling/pose.csv`. Requer exibição gráfica e FFmpeg |
| `make run` | Inicia o jogo |

Sem Make, use `python3 tools/check.py import` seguido de `python3 tools/check.py test`. Em Linux sem monitor, use `xvfb-run -a make visual` com Mesa. Uma execução com renderização por software serve para inspeção visual. Para avaliar FPS, use a máquina de destino.

Consulte o [guia de arquitetura e testes](docs/architecture.md) antes de modificar simulação, renderização ou controles. O [workflow de CI](.github/workflows/check.yml) usa Linux e Godot 4.7 estável com verificação SHA-512.

## Arte de Highrise

O rifle é uma interpretação 3D original do [Accuracy International Arctic Warfare](https://www.proxibid.com/lotinformation/67867672/accuracy-international-arctic-warfare-bolt-action-rifle) feita para a câmera em primeira pessoa. Para gerar o GLB novamente, execute `blender -b -P tools/arctic_view.py` com Blender 4.0.2. O identificador interno `k6` foi mantido para os saves.

A mesa usa os mapas de cor, normal e rugosidade de [Wood Table Worn](https://polyhaven.com/a/wood_table_worn), Poly Haven, [CC0](https://polyhaven.com/license).

## Arte de Pinefall

Os personagens e pinheiros usam as malhas originais em `art/pinefall/`. Para gerar novamente os dois GLBs, execute `blender -b -P tools/pinefall.py` com Blender 4.0.2 e depois `make import`. Os pivôs de caminhada e as poses de descanso ficam em `src/actors/resident.gd`. Os guardas usam mangas próprias para a empunhadura com as duas mãos.

Nos terminais da vila, clique nas linhas e nos comandos ou use as teclas indicadas.

A tipografia em `src/ui/type.gd` combina Rajdhani Bold para títulos, Rajdhani SemiBold para leitura e Fira Code Medium para dados numéricos e teclas. As fontes e as licenças acompanham o projeto em `art/type/`.
