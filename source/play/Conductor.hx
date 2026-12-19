package play;
class Conductor
{
	public static var bpm:Float = 100;
	public static var crochet:Float = 600;
	public static var stepCrochet:Float = 150;
	public static var songPosition:Float = 0;
	public static inline var SICK_MS:Float = 45;
	public static inline var GOOD_MS:Float = 90;
	public static inline var BAD_MS:Float = 135;
	public static inline var SHIT_MS:Float = 160;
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
