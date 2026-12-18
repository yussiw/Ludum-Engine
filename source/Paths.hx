package;

class Paths
{
	public static inline function image(key:String):String
		return 'assets/images/$key.png';

	public static inline function music(key:String):String
		return 'assets/music/$key.ogg';

	public static inline function sound(key:String):String
		return 'assets/sounds/$key.ogg';

	public static inline function font(key:String):String
		return 'assets/fonts/$key.ttf';

	public static inline function data(key:String):String
		return 'assets/data/$key';
}
