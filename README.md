# Ludum-Engine

egine inspirada na Ludum Dare prototype do FNF. Haxe + HaxeFlixel, com foco no windows e suporte mobile

## PlayState

- Músicas: `Bopeebo` -> `Fresh` (playlist em `PlayState.startPlaylist`, chamada pelo `TitleState`).
- Input estilo Kade (janelas sick 45 / good 90 / bad 135 / shit 160 ms, sustains, ghost tapping desligado), teclas WASD/setas ou toque em 4 faixas.
- Visual estilo Protótipo: sem score, sem barra de tempo, `comboGroup` só aparece no fim de uma sequência do jogador, barra de vida com ícone `bf-old`, GF no `podium` (ajuste fino em `stages/default.json` -> `podium.offsetX/offsetY`).
- Requer a lib `flixel-animate` (`haxelib install flixel-animate`).

## Mods

- Windows: pasta `mods/` ao lado do `LudumEngine.exe`.
- Android: `/storage/emulated/0/.ludumDare47/mods/` (raiz do celular, fora de `Android/data`). No primeiro uso o jogo abre a tela de "acesso a todos os arquivos"; é só permitir e voltar pro jogo.
- Cada mod é uma pasta `mods/<meumod>/` com a mesma estrutura de `assets/` (`images/`, `sounds/`, `music/`, `data/characters/`, `data/stages/`, `songs/<musica>/...`). O arquivo do mod com o mesmo caminho substitui o do jogo; o que faltar continua vindo do jogo.
- `mods/<meumod>/pack.json` (opcional): `{"name": "Meu Mod", "description": "..."}`.
- `mods/modsList.txt` (criado automaticamente): uma linha `<pasta>|1` por mod (1 liga, 0 desliga). Quanto mais pra cima, maior a prioridade.
- Por baixo, `Paths.initMods()` troca as funções de `FlxG.assets`, então qualquer carregamento de `assets/...` (imagens, sons, json, xml, atlas do flixel-animate) olha os mods primeiro.

## Transição de tela

`substates/TransitionSubState.hx`: faixa preta com borda suave varrendo a tela na vertical, como no FNF original (cobre descendo em 0,7s, revela subindo em 1s).

- Trocar de estado: `TransitionSubState.go(new TitleState());` (funciona de estado ou substate; ignora chamadas repetidas).
- No `create()` do estado novo, depois de montar a cena: `TransitionSubState.openIn(this);`.
- O game over ao reiniciar continua com o `camera.fade` de 2s, e o PlayState novo revela com a transição.

