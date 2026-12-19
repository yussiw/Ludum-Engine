package play;

typedef WeekData =
{
	var id:String;
	var name:String;
	var songs:Array<String>;
	var difficulty:String;
	var next:Null<String>;
	@:optional var videoStart:Null<String>;
	@:optional var dialogueStart:Null<String>;
	@:optional var videoEnd:Null<String>;
	@:optional var dialogueEnd:Null<String>;
}
class Week
{

	public static function titleWeekId():String
	{
		var t:Dynamic = Paths.parseJson(Paths.json('title'));
		return (t != null && t.week != null) ? Std.string(t.week) : 'week1';
	}
	public static function winScreenEnabled():Bool
	{
		var t:Dynamic = Paths.parseJson(Paths.json('title'));
		return t != null && t.winScreen == true;
	}

	public static function load(id:String):Null<WeekData>
	{
		if (id == null || id == '')
			return null;
		var d:Dynamic = Paths.parseJson(Paths.json('weeks/$id'));
		if (d == null || d.songs == null)
			return null;

		var songs:Array<String> = [];
		for (s in (d.songs : Array<Dynamic>))
		{
			var sid:String = Std.string(s);
			if (Paths.exists(Paths.songFile(sid, 'meta.json')))
				songs.push(sid);
			else
				trace('week "$id": musica "$sid" nao encontrada, ignorada');
		}
		if (songs.length == 0)
			return null;
		return {
			id: id,
			name: d.name != null ? Std.string(d.name) : id,
			songs: songs,
			difficulty: d.difficulty != null ? Std.string(d.difficulty) : 'normal',
			next: d.next != null ? Std.string(d.next) : null,
			videoStart: d.videoStart != null ? Std.string(d.videoStart) : null,
			dialogueStart: d.dialogueStart != null ? Std.string(d.dialogueStart) : null,
			videoEnd: d.videoEnd != null ? Std.string(d.videoEnd) : null,
			dialogueEnd: d.dialogueEnd != null ? Std.string(d.dialogueEnd) : null
		}
	}
}
