package substates;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxSubState;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import states.PlayState;
import states.TitleState;

class PauseSubState extends FlxSubState
{
	static final OPTIONS:Array<String> = ['Continuar', 'Reiniciar música', 'Sair pro menu'];

	var items:Array<FlxText> = [];
	var selected:Int = 0;
	var camPause:FlxCamera;

	override public function create():Void
	{
		super.create();

		camPause = new FlxCamera();
		camPause.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(camPause, false);

		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		bg.alpha = 0.6;
		bg.scrollFactor.set();
		bg.cameras = [camPause];
		add(bg);

		for (i in 0...OPTIONS.length)
		{
			var t:FlxText = new FlxText(0, 260 + i * 80, FlxG.width, OPTIONS[i], 48);
			t.setFormat(Paths.font('vcr'), 48, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
			t.scrollFactor.set();
			t.cameras = [camPause];
			add(t);
			items.push(t);
		}

		refresh();
	}

	function refresh():Void
	{
		for (i in 0...items.length)
		{
			items[i].alpha = i == selected ? 1 : 0.5;
			items[i].color = i == selected ? 0xFFFFFF66 : FlxColor.WHITE;
		}
	}

	function choose(i:Int):Void
	{
		switch (i)
		{
			case 0:
				close();
			case 1:
				if (FlxG.sound.music != null)
					FlxG.sound.music.stop();
				TransitionSubState.go(new PlayState());
			default:
				if (FlxG.sound.music != null)
					FlxG.sound.music.stop();
				PlayState.playlistIndex = 0;
				TransitionSubState.go(new TitleState());
		}
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (FlxG.keys.justPressed.UP || FlxG.keys.justPressed.W)
		{
			selected = (selected + items.length - 1) % items.length;
			FlxG.sound.play(Paths.sound('menu/scroll'), 0.4);
			refresh();
		}
		if (FlxG.keys.justPressed.DOWN || FlxG.keys.justPressed.S)
		{
			selected = (selected + 1) % items.length;
			FlxG.sound.play(Paths.sound('menu/scroll'), 0.4);
			refresh();
		}

		// mouse / toque: tocar no item escolhe
		if (FlxG.mouse.justPressed)
		{
			for (i in 0...items.length)
			{
				if (FlxG.mouse.overlaps(items[i], camPause))
				{
					selected = i;
					refresh();
					FlxG.sound.play(Paths.sound('menu/confirm'), 0.5);
					choose(i);
					return;
				}
			}
		}

		if (FlxG.keys.justPressed.ENTER)
		{
			FlxG.sound.play(Paths.sound('menu/confirm'), 0.5);
			choose(selected);
		}
		else if (FlxG.keys.justPressed.ESCAPE)
			close();
	}

	override public function destroy():Void
	{
		FlxG.cameras.remove(camPause, true);
		super.destroy();
	}
}
