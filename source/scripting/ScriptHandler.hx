package scripting;

import crowplexus.iris.ErrorSeverity;
import crowplexus.iris.Iris;
import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import play.Character;
import play.Conductor;
import play.Note;
import play.StrumNote;
import states.PlayState;
#if sys
import sys.io.File;
#end

using StringTools;

/**
 * Carrega e roda scripts HScript-Iris (.hx) dos mods.
 *
 * Onde ficam os scripts (jogo ou qualquer mod ligado):
 *  - `scripts/*.hx`                      -> rodam em TODAS as musicas
 *  - `songs/<musica>/scripts/*.hx`       -> rodam so naquela musica
 * Erros dos scripts vao pro arquivo `scripts.log` (dentro da pasta de mods).
 */
class ScriptHandler
{
	/** Retorno que um script pode dar pra cancelar o comportamento padrao (nos callbacks que suportam). */
	public static inline var STOP:Int = 1;
	public static inline var CONTINUE:Int = 0;

	public var scripts:Array<Iris> = [];

	var globals:Map<String, Dynamic> = new Map();
	var shared:Map<String, Dynamic> = new Map();
	var eventScripts:Map<String, Iris> = new Map();
	static var logHooked:Bool = false;

	public function new()
	{
		hookLog();
	}

	// ------------------------------------------------------------ log

	static function hookLog():Void
	{
		if (logHooked)
			return;
		logHooked = true;
		Iris.logLevel = function(level:ErrorSeverity, x:Dynamic, ?pos:haxe.PosInfos):Void
		{
			var where:String = pos != null ? pos.fileName + ':' + pos.lineNumber : '';
			log('[' + Std.string(level) + '] ' + where + ' ' + Std.string(x));
		};
	}

	public static function log(line:String):Void
	{
		trace(line);
		#if sys
		try
		{
			if (Paths.modsRoot != null)
			{
				var f = File.append(Paths.modsRoot + '/scripts.log', false);
				f.writeString(line + '\n');
				f.close();
			}
		}
		catch (e:Dynamic) {}
		#end
	}

	// ------------------------------------------------------------ carregar

	/** Carrega todos os .hx de uma pasta (jogo + mods ligados). */
	public function loadFolder(dir:String):Void
	{
		for (f in Paths.listFiles(dir, '.hx'))
			load(f);
	}

	public function load(path:String):Iris
	{
		try
		{
			var code:String = Paths.text(path);
			if (code == null)
				return null;

			var iris:Iris = new Iris(code, {name: path, autoRun: false, autoPreset: true});
			for (k in globals.keys())
				iris.set(k, globals.get(k));
			iris.set('scriptName', path);
			iris.execute();
			scripts.push(iris);
			return iris;
		}
		catch (e:Dynamic)
		{
			log('[ERROR] nao foi possivel carregar ' + path + ': ' + Std.string(e));
		}
		return null;
	}

	// ------------------------------------------------------------ eventos (data/events/<nome>.hx)

	/** Carrega o script de cada evento usado pela musica, se existir `data/events/<nome>.hx`. */
	public function loadEvents(names:Array<String>):Void
	{
		for (n in names)
		{
			if (n == null || eventScripts.exists(n))
				continue;
			var path:String = 'assets/data/events/' + n + '.hx';
			if (!Paths.exists(path))
				continue;
			var iris:Iris = load(path);
			if (iris != null)
				eventScripts.set(n, iris);
		}
	}

	/**
	 * Dispara um evento do chart: roda `onEvent(v1, v2)` no script do proprio evento
	 * e `onEventTriggered(nome, v1, v2)` em todos os scripts.
	 */
	public function triggerEvent(name:String, v1:String, v2:String):Void
	{
		var own:Iris = eventScripts.get(name);
		if (own != null && own.exists('onEvent'))
		{
			try
				own.call('onEvent', [v1, v2])
			catch (e:Dynamic)
				log('[ERROR] evento ' + name + ': ' + Std.string(e));
		}
		call('onEventTriggered', [name, v1, v2]);
	}

	// ------------------------------------------------------------ variaveis / chamadas

	/** Define uma variavel em todos os scripts (inclusive os carregados depois). */
	public function set(name:String, value:Dynamic):Void
	{
		globals.set(name, value);
		for (s in scripts)
			s.set(name, value);
	}

	/**
	 * Chama `fn` em todos os scripts que a tem. Devolve true se algum script retornou `Function_Stop`.
	 */
	public function call(fn:String, ?args:Array<Dynamic>):Bool
	{
		var stopped:Bool = false;
		for (s in scripts)
		{
			if (!s.exists(fn))
				continue;
			try
			{
				var r = s.call(fn, args);
				if (r != null && r.returnValue == STOP)
					stopped = true;
			}
			catch (e:Dynamic)
			{
				log('[ERROR] ' + s.name + ' em ' + fn + ': ' + Std.string(e));
			}
		}
		return stopped;
	}

	public function destroy():Void
	{
		for (s in scripts)
		{
			try
				s.destroy()
			catch (e:Dynamic) {}
		}
		scripts = [];
		eventScripts = new Map();
		globals = new Map();
		shared = new Map();
	}

	// ------------------------------------------------------------ API pros scripts

	/** Expoe a engine pros scripts da PlayState. */
	public function setupPlayState(game:PlayState):Void
	{
		set('game', game);
		set('songName', PlayState.playlist[PlayState.playlistIndex]);
		set('difficulty', PlayState.difficulty);

		set('Function_Stop', STOP);
		set('Function_Continue', CONTINUE);

		// classes
		set('FlxG', FlxG);
		set('FlxSprite', FlxSprite);
		set('FlxText', FlxText);
		set('FlxCamera', FlxCamera);
		set('FlxTween', FlxTween);
		set('FlxEase', FlxEase);
		set('FlxTimer', FlxTimer);
		set('FlxMath', FlxMath);
		set('Paths', Paths);
		set('Conductor', Conductor);
		set('Character', Character);
		set('Note', Note);
		set('StrumNote', StrumNote);

		// FlxColor e um "abstract" (nao da pra passar a classe), entao vai como objeto
		set('FlxColor', {
			TRANSPARENT: 0x00000000,
			BLACK: 0xFF000000,
			WHITE: 0xFFFFFFFF,
			GRAY: 0xFF808080,
			RED: 0xFFFF0000,
			GREEN: 0xFF00FF00,
			BLUE: 0xFF0000FF,
			YELLOW: 0xFFFFFF00,
			ORANGE: 0xFFFFA500,
			PINK: 0xFFFFC0CB,
			PURPLE: 0xFF800080,
			CYAN: 0xFF00FFFF,
			MAGENTA: 0xFFFF00FF,
			fromRGB: function(r:Int, g:Int, b:Int, a:Int = 255):Int return FlxColor.fromRGB(r, g, b, a),
			fromString: function(s:String):Int return FlxColor.fromString(s),
		});

		// funcoes de ajuda
		set('add', function(o:FlxBasic) game.add(o));
		set('insert', function(pos:Int, o:FlxBasic) game.insert(pos, o));
		set('remove', function(o:FlxBasic) game.remove(o, true));
		set('makeSprite', function(x:Float, y:Float, ?image:String):FlxSprite
		{
			var spr:FlxSprite = new FlxSprite(x, y);
			if (image != null)
				spr.loadGraphic(Paths.image(image));
			spr.antialiasing = true;
			return spr;
		});
		set('makeText', function(x:Float, y:Float, width:Float, text:String, size:Int = 24):FlxText
		{
			var t:FlxText = new FlxText(x, y, width, text, size);
			return t;
		});
		set('playSound', function(name:String, volume:Float = 1) FlxG.sound.play(Paths.sound(name), volume));
		set('debugPrint', function(x:Dynamic) log('[script] ' + Std.string(x)));

		// variaveis compartilhadas entre scripts
		set('setShared', function(name:String, value:Dynamic) shared.set(name, value));
		set('getShared', function(name:String):Dynamic return shared.get(name));
	}
}
