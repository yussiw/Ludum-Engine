package substates;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSubState;
import flixel.util.FlxColor;
#if (hxvlc && !NO_VIDEOS)
import hxvlc.flixel.FlxVideoSprite;
#end

class VideoSubState extends FlxSubState
{
	public static inline var SKIP_DELAY:Float = 0.5;

	public static inline function supported():Bool
	{
		#if (hxvlc && !NO_VIDEOS)
		return true;
		#else
		return false;
		#end
	}

	public static function available(id:String):Bool
		return supported() && id != null && id != '' && Paths.exists(Paths.video(id));

	var id:String;
	var onDone:Void->Void;
	var cam:FlxCamera;
	var finished:Bool = false;
	var ended:Bool = false;
	var failed:Bool = false;
	var skipDelay:Float = SKIP_DELAY;

	#if (hxvlc && !NO_VIDEOS)
	var video:FlxVideoSprite;
	#end

	public function new(id:String, ?onDone:Void->Void)
	{
		super();
		this.id = id;
		this.onDone = onDone;
	}

	override public function create():Void
	{
		super.create();

		cam = new FlxCamera();
		cam.bgColor = FlxColor.BLACK;
		FlxG.cameras.add(cam, false);

		#if (hxvlc && !NO_VIDEOS)
		video = new FlxVideoSprite();
		video.antialiasing = true;
		video.cameras = [cam];
		video.bitmap.onEndReached.add(function() ended = true);
		video.bitmap.onEncounteredError.add(function(e:String)
		{
			trace('erro no video "$id": $e');
			failed = true;
		});
		video.bitmap.onFormatSetup.add(function()
		{
			var bd = video.bitmap.bitmapData;
			if (bd == null)
				return;
			var s:Float = Math.min(FlxG.width / bd.width, FlxG.height / bd.height);
			video.setGraphicSize(bd.width * s, bd.height * s);
			video.updateHitbox();
			video.screenCenter();
		});
		add(video);

		var path:Null<String> = Paths.realPath(Paths.video(id));
		if (path == null || !video.load(path))
		{
			trace('nao foi possivel abrir o video "$id" ($path)');
			failed = true;
			return;
		}
		video.play();
		#else
		failed = true;
		#end
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (finished)
			return;
		if (ended || failed)
		{
			finish();
			return;
		}

		skipDelay -= elapsed;
		if (skipDelay > 0)
			return;

		var k = FlxG.keys;
		if (k.justPressed.ENTER || k.justPressed.ESCAPE || k.justPressed.SPACE || k.justPressed.BACKSPACE || FlxG.mouse.justPressed
			|| FlxG.touches.justStarted().length > 0 #if android || FlxG.android.justReleased.BACK #end)
			finish();
	}

	function finish():Void
	{
		if (finished)
			return;
		finished = true;

		#if (hxvlc && !NO_VIDEOS)
		if (video != null)
			video.stop();
		#end

		close();
		if (onDone != null)
			onDone();
	}

	override public function destroy():Void
	{
		if (cam != null && FlxG.cameras.list.indexOf(cam) >= 0)
			FlxG.cameras.remove(cam, true);
		super.destroy();
	}
}
