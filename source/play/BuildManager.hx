package play;

typedef BuildData =
{
	var name:String;
	var songs:Array<String>;
	var difficulty:String;
	var stage:Null<String>;
	var gf:Bool;
	var hey:Bool;
	var transition:Bool;
	var menu:Bool;
	var comboStyle:String;
	var gameover:Bool;
	var misses:Bool;
	var healthBar:Bool;
	var menuBg:Null<String>;
}

class BuildManager
{
	static inline var DIR:String = 'assets/data/builds';
	static inline var MIN_BUILD:Int = 9;

	public static var current:Null<BuildData> = null;

	public static function list():Array<String>
	{
		var out:Array<String> = [];
		for (path in Paths.listFiles(DIR, '.json'))
		{
			var name:String = haxe.io.Path.withoutExtension(haxe.io.Path.withoutDirectory(path));
			var n:Int = number(name);
			if (n < 0 || n >= MIN_BUILD)
				out.push(name);
		}
		out.sort(function(a, b) return number(a) != number(b) ? number(a) - number(b) : Reflect.compare(a, b));
		return out;
	}

	static function number(name:String):Int
	{
		var reg:EReg = ~/^build([0-9]+)$/;
		return reg.match(name) ? Std.parseInt(reg.matched(1)) : -1;
	}

	static function get(json:Dynamic, field:String, def:Dynamic):Dynamic
	{
		var v:Dynamic = Reflect.field(json, field);
		return v == null ? def : v;
	}

	public static function icon(name:String):String
	{
		try
		{
			var key:String = Reflect.field(Paths.parseJson('$DIR/$name.json'), 'icon');
			if (key != null && Paths.exists(Paths.image(key)))
				return Paths.image(key);
		}
		catch (e:Dynamic) {}
		return 'flixel/images/logo/default.png';
	}

	public static function start(name:String):Bool
	{
		var j:Dynamic = null;
		try
			j = Paths.parseJson('$DIR/$name.json')
		catch (e:Dynamic)
			trace('build "$name" com json invalido: $e');
		if (j == null)
			return false;

		current = {
			name: name,
			songs: get(j, 'songs', ['bopeebo', 'fresh']),
			difficulty: get(j, 'difficulty', 'normal'),
			stage: get(j, 'stage', null),
			gf: get(j, 'gf', true),
			hey: get(j, 'hey', true),
			transition: get(j, 'transition', true),
			menu: get(j, 'menu', true),
			comboStyle: get(j, 'comboStyle', 'sprites'),
			gameover: get(j, 'gameover', true),
			misses: get(j, 'misses', true),
			healthBar: get(j, 'healthBar', true),
			menuBg: get(j, 'menuBg', null)
		};
		if (current.menu)
			substates.TransitionSubState.go(new states.TitleState());
		else
			states.PlayState.startPlaylist(current.songs, current.difficulty);
		return true;
	}
}