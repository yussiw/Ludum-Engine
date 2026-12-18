package;

import flixel.FlxGame;
import flixel.FlxG;
import openfl.display.Sprite;
import states.TitleState;

class Main extends Sprite
{
	public function new()
	{
		super();
		FlxG.save.bind("ludum-engine");
		Paths.init();
		addChild(new FlxGame(1280, 720, TitleState, 60, 60, false, false));
	}
}
