package play;

import flixel.FlxSprite;
import flixel.graphics.frames.FlxAtlasFrames;

class StrumNote extends FlxSprite
{
	static var strumFrames:FlxAtlasFrames;

	public static function resetCache():Void
		strumFrames = null;

	public var resetTimer:Float = 0;
	public var isPlayer:Bool = false;

	public function new(x:Float, y:Float, data:Int, isPlayer:Bool)
	{
		super(x, y);
		this.isPlayer = isPlayer;
		ID = data;

		if (strumFrames == null)
			strumFrames = FlxAtlasFrames.fromSparrow(Paths.image('notes/default'), Paths.xml('notes/default'));
		frames = strumFrames;

		var d:String = Note.DIRS[data];
		animation.addByPrefix('static', 'arrow' + d, 24, false);
		animation.addByPrefix('pressed', d.toLowerCase() + ' press', 24, false);
		animation.addByPrefix('confirm', d.toLowerCase() + ' confirm', 24, false);

		scrollFactor.set();
		setGraphicSize(Std.int(width * 0.7));
		updateHitbox();
		antialiasing = true;

		playAnim('static');
	}

	public function playAnim(name:String, force:Bool = false):Void
	{
		animation.play(name, force);
		centerOffsets();
		if (name == 'confirm')
		{
			offset.x -= 13;
			offset.y -= 13;
		}
	}

	public var animName(get, never):String;

	inline function get_animName():String
		return animation.curAnim == null ? '' : animation.curAnim.name;

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);

		// setas do oponente voltam sozinhas pro estado parado
		if (!isPlayer && resetTimer > 0)
		{
			resetTimer -= elapsed;
			if (resetTimer <= 0)
				playAnim('static');
		}
	}
}
