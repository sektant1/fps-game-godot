# Conteúdo e persistência

## Criar uma variante do rifle

1. Duplique `data/weapons/k6.tres` em `data/weapons/`. Escolha um identificador único e estável como `k6_training`. O nome exibido pode mudar.
2. No Inspector, edite a capacidade, os tempos em segundos, a distância de zeragem em metros, o FOV em graus e o recuo em radianos. A animação segue a duração do ciclo e o indicador físico usa a capacidade configurada.
3. A referência `ammunition` aponta para uma definição compartilhada. Duplique `data/ammunition/rifle.tres` e troque o ID se quiser alterar o dano de apenas uma variante. Cada projétil conserva a definição com que foi lançado.
4. Na raiz de `main.tscn`, selecione a variante em **Weapon Data**. A cena `scenes/rifle.tscn` implementa o modelo de ferrolho. Outra apresentação precisa de uma raiz Node3D com os métodos `build(camera, font, weapon)` e `animate_weapon(dt, run, slide, motion)`. O modelo em `world_model` fornece a malha da arma equipada e da arma largada. A cena `scenes/compact.tscn` anima as armas de ação sem ferrolho manual. Nas definições dessas armas, desative `bolt_action` e use `automatic` para habilitar disparos contínuos.
5. Execute `make check benchmark` e `make visual`. Os testes de referência usam a K6 original. Se mudar o balanceamento canônico, revise os valores esperados em vez de remover as verificações.

## Alterar movimento e dificuldade

O recurso **Movement** controla velocidade, salto, gravidade, avanço e deslize. **Encounter** controla vida, cura, dano, velocidade dos tiros inimigos, reação, população e distâncias de treino. As distâncias precisam caber no cenário e no alcance da munição. Use IDs diferentes para perfis com regras competitivas distintas.

As definições são compartilhadas e devem permanecer imutáveis durante a partida. Munição restante e recarga pertencem a `Weapon`. Cada ator tem seu próprio `Health`. O evento `Hunter.damaged` transporta o resultado de um impacto. Os efeitos visuais não decidem dano ou morte.

## Arquivos locais

| Arquivo em `user://` | Esquema | Conteúdo |
| --- | --- | --- |
| `settings.cfg` | 2 | Sensibilidade entre 0,1 e 4 e FOV entre 65 e 100 graus |
| `records.json` | 2 | Pontos de combate ou tempo de treino em milissegundos, por perfil, arma e modo |
| `run.json` | 1 | Slot de combate com posição, movimento, vida, inventário, armas largadas, inimigos e projéteis |

O perfil aceita recordes da versão 1 com `best_score` e os converte em memória para `standard/k6/combat`. A gravação seguinte usa a versão atual. Mantenha o ID para preservar compatibilidade. Se a semântica mudar, crie outro ID ou uma migração e um teste para cada versão afetada.

A gravação usa um temporário verificado no mesmo diretório, preserva a última versão válida em `.bak` e renomeia o temporário. A leitura tenta recuperar o backup de um arquivo danificado. Uma versão futura fica protegida contra sobrescrita. Arquivos incompatíveis devem ser preservados antes de trocar versões do jogo.

O slot exige IDs compatíveis de encontro, arma e munição. A restauração valida o documento completo e remonta a cena a partir dos recursos atuais. Os projéteis guardam índices de inimigos atravessados que são convertidos em novos RIDs. Partículas, marcas, sons, cadáveres e estado do gerador aleatório não são restaurados. A retomada não reproduz a sequência futura de eventos de forma determinística.

Os testes executados por `tools/check.py` usam uma pasta temporária isolada. Execuções diretas de testes com `--script` usam `user://test_profiles` quando o diretório de testes não foi definido.

O campo opcional `loadout` guarda as posições do inventário, a seleção, as armas secundárias e as coordenadas das armas largadas. Os campos originais de munição e recarga continuam representando a arma principal. Saves antigos recebem as duas armas secundárias carregadas. Cada projétil em voo tem seu próprio `ammo_id`.
