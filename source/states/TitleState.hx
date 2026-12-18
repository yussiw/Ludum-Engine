package states;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;

class TitleState extends FlxState
{
	static inline var BG_IMAGE:String = 'stages/default/stageback';
	static inline var LOGO_IMAGE:String = 'logo';
	static inline var FREAKY_MUSIC:String = 'title';
	static inline var ENTER_SOUND:String = 'titleShoot';

	static inline var BG_SCALE:Float = 0.6;
	static inline var BG_X:Float = 0;
	static inline var BG_Y:Float = -30;

	static inline var LOGO_TOP_Y:Float = 116;
	static inline var LOGO_BOUNCE_DISTANCE:Float = 50;
	static inline var LOGO_BOUNCE_TIME:Float = 0.6;

	static inline var VIDEO_Y_OFFSET:Float = 0;

	static inline var FLASH_DURATION:Float = 1;
	static inline var SWITCH_DELAY:Float = 2;

	var logoBl:FlxSprite;
	var transitioning:Bool = false;

	override public function create():Void
	{
		super.create();

		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.graphic(BG_IMAGE));
		bg.scale.set(BG_SCALE, BG_SCALE);
		bg.updateHitbox();
		bg.setPosition(BG_X, BG_Y + VIDEO_Y_OFFSET);
		add(bg);

		var topY:Float = LOGO_TOP_Y + VIDEO_Y_OFFSET;

		logoBl = new FlxSprite().loadGraphic(Paths.graphic(LOGO_IMAGE));
		logoBl.screenCenter(X);
		logoBl.y = topY;
		add(logoBl);

		FlxTween.tween(logoBl, {y: topY + LOGO_BOUNCE_DISTANCE}, LOGO_BOUNCE_TIME, {
			type: FlxTweenType.PINGPONG,
			ease: FlxEase.sineInOut
		});

		FlxG.sound.playMusic(Paths.audio("music/" + FREAKY_MUSIC + ".ogg"), 1);
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (FlxG.keys.justPressed.ENTER && !transitioning)
		{
			transitioning = true;

			FlxG.sound.play(Paths.audio("sounds/" + ENTER_SOUND + ".ogg"));
			FlxG.camera.flash(FlxColor.WHITE, FLASH_DURATION);

			new FlxTimer().start(SWITCH_DELAY, function(tmr:FlxTimer)
			{
				FlxG.switchState(new PlayState());
			});
		}
	}
}