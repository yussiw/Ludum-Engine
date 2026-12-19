# Mods e scripts

## Onde colocar o mod
- Android: `/storage/emulated/0/.ludumDare47/mods/<meumod>/`
- Windows: pasta `mods/<meumod>/` ao lado do `.exe`

A pasta do mod tem a mesma estrutura de `assets/`. Um arquivo igual substitui o do jogo.

## Scripts (HScript-Iris, arquivos `.hx`)
| Pasta | Quando roda |
|---|---|
| `scripts/*.hx` | em todas as musicas |
| `songs/<musica>/scripts/*.hx` | so naquela musica (pode ter varios arquivos) |

Funcoes que o script pode ter (todas opcionais):

`onCreate()` antes do stage e personagens · `onCreatePost()` tudo pronto · `onSongStart()` · `onSongEnd()` ·
`onUpdate(elapsed)` · `onStepHit(step)` · `onBeatHit(beat)` · `onNoteHit(note)` · `onOpponentNoteHit(note)` ·
`onNoteMiss(dir, ghost)` · `onDestroy()`

Variaveis: `game` (PlayState: `game.bf`, `game.dad`, `game.gf`, `game.camGame`, `game.camHUD`, `game.health`, `game.combo`...),
`songName`, `difficulty`, `FlxG`, `FlxSprite`, `FlxText`, `FlxTween`, `FlxEase`, `FlxTimer`, `FlxMath`, `FlxColor`, `Paths`, `Conductor`.

Funcoes: `add(obj)`, `insert(pos, obj)`, `remove(obj)`, `makeSprite(x, y, ?imagem)`, `makeText(x, y, largura, texto, tamanho)`,
`playSound(nome, volume)`, `debugPrint(x)`, `setShared(nome, valor)` / `getShared(nome)`.

Erros de script vao pro arquivo `scripts.log` dentro da pasta de mods.
Veja `mods_example/` pra um exemplo pronto (copie `meumod` pra pasta de mods).
