package states;

import flixel.FlxG;
import flixel.FlxState;
import flixel.text.FlxText;

class PlayState extends FlxState
{
	override public function create():Void
	{
		super.create();

		var placeholder:FlxText = new FlxText(0, 0, FlxG.width, "PlayState vazio\nESC volta pro titulo", 32);
		placeholder.setFormat(Paths.font('vcr'), 32, 0xFFFFFFFF, CENTER);
		placeholder.screenCenter();
		add(placeholder);
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (FlxG.keys.justPressed.ESCAPE)
			FlxG.switchState(new TitleState());
	}
}
