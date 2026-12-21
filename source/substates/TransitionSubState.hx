package substates;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.FlxSubState;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxGradient;
class TransitionSubState extends FlxSubState
{
	public static inline var OUT_TIME:Float = 0.7;
	public static inline var IN_TIME:Float = 1.0;

	static var busy:Bool = false;
	public static function go(next:FlxState, duration:Float = OUT_TIME):Void
	{
		if (busy)
			return;
		if (skip())
		{
			FlxG.switchState(next);
			return;
		}
		busy = true;
		var from:FlxState = FlxG.state;
		while (from.subState != null)
			from = from.subState;

		from.openSubState(new TransitionSubState(false, duration, function()
		{
			FlxG.switchState(next);
			busy = false;
		}));
	}
	public static function openIn(state:FlxState, duration:Float = IN_TIME):Void
	{
		busy = false;
		if (skip())
			return;
		state.persistentUpdate = true;
		state.persistentDraw = true;
		state.openSubState(new TransitionSubState(true, duration));
	}

	static inline function skip():Bool
		return play.BuildManager.current != null && !play.BuildManager.current.transition;

	var isIn:Bool;
	var duration:Float;
	var finishCallback:Void->Void;
	var cam:FlxCamera;
	var black:FlxSprite;
	var gradient:FlxSprite;

	public function new(isIn:Bool, duration:Float, ?finishCallback:Void->Void)
	{
		super();
		this.isIn = isIn;
		this.duration = duration;
		this.finishCallback = finishCallback;
	}

	override public function create():Void
	{
		super.create();
		cam = new FlxCamera(0, 0, FlxG.width, FlxG.height);
		cam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(cam, false);

		var w:Int = FlxG.width;
		var h:Int = FlxG.height;
		var blackH:Int = h + 400;
		gradient = FlxGradient.createGradientFlxSprite(1, h, [FlxColor.BLACK, FlxColor.TRANSPARENT]);
		gradient.scale.x = w;
		gradient.updateHitbox();
		gradient.scrollFactor.set();
		gradient.cameras = [cam];
		add(gradient);

		black = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		black.scale.set(w, blackH);
		black.updateHitbox();
		black.scrollFactor.set();
		black.cameras = [cam];
		add(black);
		var from:Float = isIn ? -400 : -h - blackH;
		var to:Float = isIn ? -(2 * h + 400) : h - blackH;

		place(from);
		FlxTween.num(from, to, duration, {ease: FlxEase.linear, onComplete: function(_) finish()}, place);
	}

	function place(y:Float):Void
	{
		black.y = y;
		gradient.y = y + black.height;
	}

	function finish():Void
	{
		if (isIn)
			close();
		else if (finishCallback != null)
			finishCallback();
	}

	override public function destroy():Void
	{
		if (cam != null && FlxG.cameras.list.indexOf(cam) >= 0)
			FlxG.cameras.remove(cam, true);
		super.destroy();
	}
}
