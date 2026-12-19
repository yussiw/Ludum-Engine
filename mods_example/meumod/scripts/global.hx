// Roda em TODAS as musicas.
function onSongStart() {
	debugPrint("musica comecou: " + songName);
}


// Fim da week: pra assumir (cutscene etc.), retorne Function_Stop e chame game.exitWeek() quando acabar.
// Sem isso, o jogo vai pra proxima week ("next" no json da week) ou volta pro titulo.
//
// function onWeekEnd(week) {
//	var t = makeText(0, 300, FlxG.width, "FIM!", 64);
//	t.alignment = "center";
//	t.scrollFactor.set();
//	t.cameras = [game.camHUD];
//	add(t);
//	new FlxTimer().start(4, function(_) game.exitWeek());
//	return Function_Stop;
// }
