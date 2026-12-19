// Evento "Flash Camera": no chart (events.json) use  {"t": 5000, "e": "Flash Camera", "v1": "", "v2": "1"}
// v2 = duracao em segundos
function onEvent(v1, v2) {
	var dur = Std.parseFloat(v2);
	game.camGame.flash(FlxColor.WHITE, dur > 0 ? dur : 0.5);
}
