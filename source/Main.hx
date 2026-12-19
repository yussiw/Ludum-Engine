package;

import flixel.FlxGame;
import openfl.display.Sprite;
import openfl.events.UncaughtErrorEvent;
import states.TitleState;

class Main extends Sprite
{
	public function new()
	{
		super();

		#if sys
		// se o jogo fechar sozinho, o motivo fica em crash.log (pasta de mods no Android, ao lado do jogo no Windows)
		openfl.Lib.current.loaderInfo.uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, function(e:UncaughtErrorEvent)
		{
			try
			{
				var dir:String = Paths.modsRoot != null ? Paths.modsRoot : '.';
				var msg:String = Std.string(e.error) + '\n' + haxe.CallStack.toString(haxe.CallStack.exceptionStack());
				sys.io.File.saveContent(dir + '/crash.log', msg);
			}
			catch (_:Dynamic) {}
		});
		#end

		addChild(new FlxGame(1280, 720, TitleState, 60, 60, false, false));
	}
}
