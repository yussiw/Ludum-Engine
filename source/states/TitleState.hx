package states;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.text.FlxText;
#if android
import flixel.input.android.FlxAndroidKey;
#end
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import macros.GitMacro;
import play.BuildManager;
import substates.BuildsMenuSubState;
import play.Week;
import substates.ModsMenuSubState;
import substates.TransitionSubState;
import util.Pointer;

class TitleState extends FlxState
{
	static inline var BG_IMAGE:String = 'stages/default/stageback';
	static inline var LOGO_IMAGE:String = 'logo';
	static inline var FREAKY_MUSIC:String = 'title';
	static inline var ENTER_SOUND:String = 'titleShoot';

	static inline var BG_SCALE:Float = 0.6;
	static inline var BG_X:Float = 0;
	static inline var BG_Y:Float = -30;

	static inline var CHECKER_SIZE:Int = 40;
	static inline var CHECKER_GRAY:Int = 0xFFD8DAD9;

	static inline var LOGO_TOP_Y:Float = 116;
	static inline var LOGO_BOUNCE_DISTANCE:Float = 50;
	static inline var LOGO_BOUNCE_TIME:Float = 0.6;

	static inline var LOGO_SHADOW_DELAY:Float = 0.1;

	static inline var VIDEO_Y_OFFSET:Float = 0;

	static inline var FLASH_DURATION:Float = 1;
	static inline var SWITCH_DELAY:Float = 2;
	static var booted:Bool = false;

	var logoBl:FlxSprite;
	var transitioning:Bool = false;
	static inline var SWIPE_MIN:Float = 120;
	static inline var TAP_MAX:Float = 30;
	var pressing:Bool = false;
	var sx:Float = 0;
	var sy:Float = 0;
	var cx:Float = 0;
	var cy:Float = 0;

	override public function create():Void
	{
		super.create();
		#if android
		FlxG.android.preventDefaultKeys = [FlxAndroidKey.BACK];
		#end
		Paths.initMods();
		// Build com menu continua ativa; as outras sao limpas
		if (BuildManager.current != null && !BuildManager.current.menu)
			BuildManager.current = null;
		var menuBg:Null<String> = BuildManager.current != null ? BuildManager.current.menuBg : null;
		if (Paths.needsCacheClear)
		{
			FlxG.bitmap.clearCache();
			Paths.needsCacheClear = false;
		}

		if (booted)
			TransitionSubState.openIn(this);
		booted = true;

		if (menuBg == 'checker')
			add(makeChecker());
		else
		{
			var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image(BG_IMAGE));
			bg.scale.set(BG_SCALE, BG_SCALE);
			bg.updateHitbox();
			bg.setPosition(BG_X, BG_Y + VIDEO_Y_OFFSET);
			add(bg);
		}

		var topY:Float = LOGO_TOP_Y + VIDEO_Y_OFFSET;

		// Copia preta atras do logo (adicionada antes pra ficar por baixo)
		var logoShadow:FlxSprite = new FlxSprite().loadGraphic(Paths.image(LOGO_IMAGE));
		logoShadow.color = FlxColor.BLACK;
		logoShadow.screenCenter(X);
		logoShadow.y = topY;
		add(logoShadow);

		logoBl = new FlxSprite().loadGraphic(Paths.image(LOGO_IMAGE));
		logoBl.screenCenter(X);
		logoBl.y = topY;
		add(logoBl);

		FlxTween.tween(logoBl, {y: topY + LOGO_BOUNCE_DISTANCE}, LOGO_BOUNCE_TIME, {
			type: FlxTweenType.PINGPONG,
			ease: FlxEase.sineInOut
		});
		FlxTween.tween(logoShadow, {y: topY + LOGO_BOUNCE_DISTANCE}, LOGO_BOUNCE_TIME, {
			type: FlxTweenType.PINGPONG,
			ease: FlxEase.sineInOut,
			startDelay: LOGO_SHADOW_DELAY
		});

		var versionText:FlxText = new FlxText(8, 0, 0,
			"Friday Night Funkin' v0.1.2\n"
			+ 'Ludum Engine v0.1.0 (' + GitMacro.commitHash() + ')\n'
			+ 'https://github.com/yussiw/Ludum-Engine');
		versionText.setFormat(Paths.font('vcr'), 16, FlxColor.WHITE, LEFT, OUTLINE, FlxColor.BLACK);
		versionText.y = FlxG.height - versionText.height - 8;
		add(versionText);

		FlxG.sound.playMusic(Paths.music(FREAKY_MUSIC), 1);
	}
	function makeChecker():FlxSprite
	{
		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.WHITE, true);
		var cell:openfl.geom.Rectangle = new openfl.geom.Rectangle(0, 0, CHECKER_SIZE, CHECKER_SIZE);
		for (row in 0...Math.ceil(FlxG.height / CHECKER_SIZE))
		{
			for (col in 0...Math.ceil(FlxG.width / CHECKER_SIZE))
			{
				if ((row + col) % 2 != 0)
					continue;
				cell.x = col * CHECKER_SIZE;
				cell.y = row * CHECKER_SIZE;
				bg.pixels.fillRect(cell, CHECKER_GRAY);
			}
		}
		bg.dirty = true;
		return bg;
	}

	function openMods():Void
	{
		pressing = false;
		openSubState(new ModsMenuSubState());
	}

	function openBuilds():Void
	{
		pressing = false;
		persistentUpdate = false;
		openSubState(new BuildsMenuSubState());
	}

	function startGame():Void
	{
		transitioning = true;
		if (FlxG.sound.music != null)
			FlxG.sound.music.stop();

		FlxG.sound.play(Paths.music(ENTER_SOUND));
		FlxG.camera.flash(FlxColor.WHITE, FLASH_DURATION);

		new FlxTimer().start(SWITCH_DELAY, function(tmr:FlxTimer)
		{
			var build = BuildManager.current;
			if (build != null)
			{
				PlayState.startPlaylist(build.songs, build.difficulty);
				return;
			}
			if (!PlayState.startWeek(Week.titleWeekId()))
				PlayState.startPlaylist(['bopeebo', 'fresh'], 'normal');
		});
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (transitioning)
			return;

		// Sai da build e volta pro menu padrao
		if (BuildManager.current != null && (FlxG.keys.justPressed.ESCAPE #if android || FlxG.android.justReleased.BACK #end))
		{
			BuildManager.current = null;
			FlxG.resetState();
			return;
		}

		if (FlxG.keys.justPressed.M)
		{
			openMods();
			return;
		}
		if (FlxG.keys.justPressed.B)
		{
			openBuilds();
			return;
		}
		if (FlxG.keys.justPressed.ENTER)
		{
			startGame();
			return;
		}

		if (Pointer.read())
		{
			if (!pressing)
			{
				pressing = true;
				sx = Pointer.x;
				sy = Pointer.y;
			}
			cx = Pointer.x;
			cy = Pointer.y;
		}
		else if (pressing)
		{
			pressing = false;
			var dx:Float = cx - sx;
			var dy:Float = cy - sy;
			if (dx < -SWIPE_MIN && Math.abs(dx) > Math.abs(dy) * 1.5)
				openMods();
			else if (dx > SWIPE_MIN && Math.abs(dx) > Math.abs(dy) * 1.5)
				openBuilds();
			else if (Math.abs(dx) < TAP_MAX && Math.abs(dy) < TAP_MAX)
				startGame();
		}
	}
}
