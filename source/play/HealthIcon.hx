package play;

import flixel.FlxG;
import flixel.FlxSprite;

class HealthIcon extends FlxSprite
{
	var twoFrames:Bool = false;

	public function new(name:String)
	{
		super();

		var path:String = Paths.image('icons/$name/icon');
		if (!Paths.exists(path))
			path = Paths.image('icons/face/icon');

		var raw = FlxG.assets.getBitmapDataUnsafe(path, true);
		twoFrames = raw.width >= raw.height * 2;
		if (twoFrames)
		{
			loadGraphic(path, true, Std.int(raw.width / 2), raw.height);
			animation.add('normal', [0], 0, false);
			animation.add('losing', [1], 0, false);
		}
		else
			loadGraphic(path);

		antialiasing = true;
		scrollFactor.set();
		setLosing(false);
	}

	public function setLosing(losing:Bool):Void
	{
		if (twoFrames)
			animation.play(losing ? 'losing' : 'normal');
	}

	/** Ajusta a escala sem mexer no ponto de ancoragem em y. */
	public function setScaleBounce(s:Float):Void
	{
		scale.set(s, s);
		updateHitbox();
	}
}
