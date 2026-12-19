# Mods e scripts

## Escolher o mod
So **um mod por vez**. No titulo: tecla `M` (PC) ou deslizar o dedo da direita pra esquerda (celular) abre o menu rapido de mods.
Mod novo na pasta nao vira ativo sozinho: escolha no menu. O jogo base sempre fica por baixo.

## Weeks e titulo
- `data/weeks/<id>.json` define a ordem das musicas:
  `{"name": "Minha Week", "songs": ["musica1", "musica2"], "difficulty": "normal", "next": "outraweek"}`
  (`difficulty` e `next` sao opcionais; `next` encadeia outra week).
- `data/title.json` diz qual week comeca ao iniciar o jogo pelo titulo: `{"week": "minhaweek"}`.
  Campo opcional `"winScreen": true`: ao terminar a ultima musica da ultima week (sem `next`), o personagem do jogador faz a animacao `hey` (se tiver),
  o HUD some e aparece `images/hud/win.png` (+ `win.xml`). Sem o campo (ou `false`) a tela de vitoria fica desligada; o jogo base liga ela.
- Fim da week: se houver `next`, vai pra ela; senao volta pro titulo. Pra cutscene/algo custom, use `onWeekEnd(week)` num script,
  retorne `Function_Stop` e chame `game.exitWeek()` quando terminar.

## Personagens
`data/characters/<id>.json`: use `"atlas": "caminho"` (Adobe Animate) **ou** `"image": "caminho"` (Sparrow, .png + .xml).

## Eventos
`data/events/<NomeDoEvento>.hx` com `function onEvent(v1, v2)`. Roda quando o chart dispara um evento com esse nome.
Qualquer script tambem pode ter `onEventTriggered(nome, v1, v2)`.


## Dialogos
`data/dialogue/<id>.json`:
```json
{
  "speed": 0.035,
  "music": "breakfast",
  "lines": [
    { "portrait": "dialogue/portraits/ape", "side": "left", "text": "Ei, voce veio mesmo!" },
    { "portrait": "dialogue/portraits/ape", "side": "right", "text": "Texto longo quebra a linha sozinho." },
    { "portrait": "dialogue/portraits/ape", "side": "left", "bubble": "loud", "speed": 0.06, "text": "VALENDO!" }
  ]
}
```
Tudo e opcional, menos `lines[].text`.
- Topo: `speed` (segundos por letra), `music` (`music/<nome>.ogg`, toca durante o dialogo), `box` (atlas sparrow do balao, padrao `dialogue/speech_bubble_talking`), `font` (padrao `vcr`), `size`, `color` (ex: `"0xFF000000"`).
- Por fala: `portrait` (imagem em `images/`), `side` (`left`/`right`), `scale`, `bubble` (`normal`/`loud`), `speed`, `sound` (som em `sounds/` tocado enquanto digita).
- ENTER, ESPACO, clique ou toque: completa a fala / passa pra proxima. BACKSPACE, ESC ou botao voltar (Android): pula tudo.

## Videos
Coloque o arquivo em `videos/<id>.mp4` (no jogo base ou no mod). Pula com ENTER, ESPACO, ESC, clique ou toque.
Precisa da lib `hxvlc` (`haxelib install hxvlc`). Pra compilar sem ela: `-DNO_VIDEOS` (os videos sao ignorados).

## Cutscenes automaticas (sem script)
Nos campos abaixo coloque o id do dialogo / video. Ordem: video primeiro, depois dialogo.
- `songs/<musica>/meta.json`: `videoStart`, `dialogueStart` (antes do countdown) e `videoEnd`, `dialogueEnd` (quando a musica termina).
- `data/weeks/<id>.json`: os mesmos 4 campos. `*Start` roda antes da primeira musica da week, `*End` depois da ultima.
- Ao reiniciar a musica (pause ou game over) as cutscenes de inicio sao puladas.

## Cutscenes por script
- `onStartCountdown()`: retorne `Function_Stop` pra segurar o countdown e chame `game.startCountdown()` quando acabar.
- `startDialogue(id, ?callback)` e `playVideo(id, ?callback)`: o callback roda quando termina. Dialogo ou video que nao existe e pulado (o callback roda mesmo assim).
```haxe
function onStartCountdown() {
  startDialogue('intro', function() game.startCountdown());
  return Function_Stop;
}
function onWeekEnd(week) {
  playVideo('final', function() game.exitWeek());
  return Function_Stop;
}
```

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
