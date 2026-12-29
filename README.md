# Dead Air

FPS em primeira pessoa feito em Godot 4.7, com rifle de ferrolho, dois treinos e combate por pontuação. A cena inicial é [main.tscn](main.tscn). O cenário, as armas e os personagens são montados em GDScript.

## Jogar

Abra `project.godot` no Godot 4.7 estável e pressione F5. O projeto usa o renderizador Compatibility e física a 120 Hz.

| Ação | Comando padrão |
| --- | --- |
| Iniciar combate ou retomar | Clique esquerdo |
| Treino rápido ou longa distância | T ou L no menu |
| Mover, pular, avançar rapidamente | WASD, Espaço, Shift |
| Deslizar no chão ou mergulhar no ar | Ctrl |
| Atirar, mirar | Botões esquerdo e direito do mouse |
| Recarregar, inspecionar | R, F |
| Pausar, voltar ao menu | Esc, depois M |
| Salvar combate | Esc, depois F5 |
| Continuar do último save | F9 no menu |
| Ajustar sensibilidade e campo de visão | ← → e ↑ ↓ no menu ou na pausa |

Os atalhos ficam em **Project Settings → Input Map**. Mantenha os textos de ajuda do HUD em sincronia com mudanças nos controles.

## Dados e progresso

Selecione a raiz de `main.tscn` no Inspector para trocar as definições de arma, movimento e encontro. Os valores padrão estão em [data/](data/). Consulte [como criar variantes e manter os saves](docs/data.md).

Há um slot manual de combate. F5 substitui o slot e mantém a partida pausada. F9 carrega esse ponto no menu, inclusive após fechar o jogo. O treino não permite salvar ou continuar. A melhor pontuação de combate, os menores tempos de treino e as preferências são gravados automaticamente em `user://`.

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
| `make visual` | Salva três capturas em `build/screenshots/`. Requer exibição gráfica |
| `make run` | Inicia o jogo |

Sem Make, use `python3 tools/check.py import` seguido de `python3 tools/check.py test`. Em Linux sem monitor, use `xvfb-run -a make visual` com Mesa. Uma execução com renderização por software serve para inspeção visual. Para avaliar FPS, use a máquina de destino.

Consulte o [guia de arquitetura e testes](docs/architecture.md) antes de modificar simulação, renderização ou controles. O [workflow de CI](.github/workflows/check.yml) usa Linux e Godot 4.7 estável com verificação SHA-512.
