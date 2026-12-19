package util;

import flixel.FlxG;

/** Toque ou mouse, tratado igual. x/y ficam em coordenadas do jogo (1280x720). */
class Pointer
{
	public static var x:Float = 0;
	public static var y:Float = 0;

	/** true enquanto ha um toque (ou o botao do mouse) pressionado; x/y recebem a posicao. */
	public static function read():Bool
	{
		if (FlxG.touches.list.length > 0)
		{
			var t = FlxG.touches.list[0];
			#if (flixel >= "5.9.0")
			x = t.gameX;
			y = t.gameY;
			#else
			x = t.screenX;
			y = t.screenY;
			#end
			return true;
		}
		if (FlxG.mouse.pressed)
		{
			#if (flixel >= "5.9.0")
			x = FlxG.mouse.gameX;
			y = FlxG.mouse.gameY;
			#else
			x = FlxG.mouse.screenX;
			y = FlxG.mouse.screenY;
			#end
			return true;
		}
		return false;
	}
}
