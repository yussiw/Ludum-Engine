// Roda so na Bopeebo. Pode ter varios .hx nesta pasta (scripts/).
var aviso:FlxText;

function onCreatePost() {
	aviso = makeText(0, 20, FlxG.width, "Script de mod rodando!", 28);
	aviso.alignment = "center";
	aviso.scrollFactor.set();
	aviso.cameras = [game.camHUD];
	add(aviso);
	FlxTween.tween(aviso, {alpha: 0}, 1, {startDelay: 4});
}

function onBeatHit(beat) {
	// a cada 8 batidas, um zoom extra na camera
	if (beat % 8 == 0) {
		game.camGame.zoom += 0.05;
		game.camHUD.zoom += 0.05;
	}
}

function onNoteMiss(dir, ghost) {
	if (!ghost)
		game.camGame.shake(0.005, 0.1);
}
