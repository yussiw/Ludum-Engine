package play;

typedef SectionData =
{
	var sectionNotes:Array<Array<Float>>;
	var mustHitSection:Bool;
}

typedef ChartData =
{
	var bpm:Float;
	var speed:Float;
	var player1:String;
	var player2:String;
	var stage:String;
	var notes:Array<SectionData>;
}

typedef EventData =
{
	var t:Float;
	var e:String;
	var v1:String;
	var v2:String;
}

typedef CamEventData =
{
	var t:Float;
	@:optional var target:String;
	@:optional var zoom:Float;
}

typedef MetaData =
{
	var name:String;
	@:optional var bpm:Float;
	@:optional var speed:Float;
	@:optional var player1:String;
	@:optional var player2:String;
	@:optional var stage:String;
	@:optional var icon:String;
	@:optional var videoStart:String;
	@:optional var dialogueStart:String;
	@:optional var videoEnd:String;
	@:optional var dialogueEnd:String;
}

class Song
{
	public var id:String;
	public var meta:MetaData;
	public var chart:ChartData;
	public var events:Array<EventData> = [];
	public var camEvents:Array<CamEventData> = [];

	public function new(id:String, difficulty:String)
	{
		this.id = id;
		meta = Paths.parseJson(Paths.songFile(id, 'meta.json'));
		chart = Paths.parseJson(Paths.chart(id, difficulty));

		if (Paths.exists(Paths.songFile(id, 'events.json')))
		{
			var ev:Dynamic = Paths.parseJson(Paths.songFile(id, 'events.json'));
			if (ev != null && ev.events != null)
				events = ev.events;
		}
		if (Paths.exists(Paths.songFile(id, 'camera.json')))
		{
			var cv:Dynamic = Paths.parseJson(Paths.songFile(id, 'camera.json'));
			if (cv != null && cv.events != null)
				camEvents = cv.events;
		}

		events.sort((a, b) -> a.t < b.t ? -1 : (a.t > b.t ? 1 : 0));
		camEvents.sort((a, b) -> a.t < b.t ? -1 : (a.t > b.t ? 1 : 0));
	}

	public var bpm(get, never):Float;
	public var speed(get, never):Float;

	inline function get_bpm():Float
		return chart.bpm > 0 ? chart.bpm : meta.bpm;

	inline function get_speed():Float
		return chart.speed > 0 ? chart.speed : (meta.speed > 0 ? meta.speed : 1);
}
