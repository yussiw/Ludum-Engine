function onEvent(v1, v2) {
	var dur = Std.parseFloat(v2);
	game.camGame.flash(FlxColor.WHITE, dur > 0 ? dur : 0.5);
}
