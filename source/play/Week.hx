package play;

typedef WeekData =
{
	var id:String;
	var name:String;
	var songs:Array<String>;
	var difficulty:String;
	var next:Null<String>;
}

/**
 * Weeks: `data/weeks/<id>.json` define a ordem das musicas.
 *   {"name": "Minha Week", "songs": ["musica1", "musica2"], "difficulty": "normal", "next": "outraweek"}
 * `difficulty` e `next` sao opcionais. Sem `next`, quando a week acaba volta pro TitleState
 * (ou roda o que o script `onWeekEnd` fizer).
 *
 * `data/title.json` define a week que comeca ao apertar ENTER no titulo:  {"week": "minhaweek"}
 * e, opcionalmente, se a tela de vitoria aparece no fim da ultima week:  {"week": "minhaweek", "winScreen": true}
 */
class Week
{
	/** id da week que o titulo inicia (mod ativo ou jogo base). */
	public static function titleWeekId():String
	{
		var t:Dynamic = Paths.parseJson(Paths.json('title'));
		return (t != null && t.week != null) ? Std.string(t.week) : 'week1';
	}

	/** true se o title.json (do mod ativo ou do jogo base) liga a tela de vitoria: {"week": "...", "winScreen": true}. Sem o campo, fica desligada. */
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
		// ignora musicas que nao existem (ex.: o week1 do jogo lista uma que nao veio nos assets; erro de digitacao em mod)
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
			next: d.next != null ? Std.string(d.next) : null
		}
	}
}
