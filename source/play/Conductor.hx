package play;

/**
 * Relogio da musica. Tudo em milissegundos.
 * As janelas de acerto sao as padroes da Kade Engine.
 */
class Conductor
{
	public static var bpm:Float = 100;
	public static var crochet:Float = 600; // ms por beat
	public static var stepCrochet:Float = 150; // ms por step (1/4 de beat)
	public static var songPosition:Float = 0;

	// janelas de acerto (Kade): |diff| < janela
	public static inline var SICK_MS:Float = 45;
	public static inline var GOOD_MS:Float = 90;
	public static inline var BAD_MS:Float = 135;
	public static inline var SHIT_MS:Float = 160;

	/** Maior distancia (ms) em que uma nota ainda pode ser tocada. */
	public static inline var SAFE_ZONE:Float = 166;

	public static function changeBPM(newBpm:Float):Void
	{
		bpm = newBpm;
		crochet = (60 / bpm) * 1000;
		stepCrochet = crochet / 4;
	}

	public static function judge(diffMs:Float):String
	{
		var d:Float = Math.abs(diffMs);
		if (d < SICK_MS)
			return 'sick';
		if (d < GOOD_MS)
			return 'good';
		if (d < BAD_MS)
			return 'bad';
		return 'shit';
	}
}
