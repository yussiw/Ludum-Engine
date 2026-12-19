package states;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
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

	static inline var LOGO_TOP_Y:Float = 116;
	static inline var LOGO_BOUNCE_DISTANCE:Float = 50;
	static inline var LOGO_BOUNCE_TIME:Float = 0.6;

	static inline var VIDEO_Y_OFFSET:Float = 0;

	static inline var FLASH_DURATION:Float = 1;
	static inline var SWITCH_DELAY:Float = 2;

	/** a primeira abertura do jogo nao tem transicao de entrada (so quando volta de outra tela). */
	static var booted:Bool = false;

	var logoBl:FlxSprite;
	var transitioning:Bool = false;

	// gesto no celular: deslizar da direita pra esquerda abre o menu de mods; toque curto inicia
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

		// mods (Windows: mods/ ao lado do jogo; Android: .ludumDare47/mods na raiz)
		Paths.initMods();

		// trocou de mod no menu: descarta as imagens do mod anterior antes de carregar as novas
		if (Paths.needsCacheClear)
		{
			FlxG.bitmap.clearCache();
			Paths.needsCacheClear = false;
		}

		if (booted)
			TransitionSubState.openIn(this);
		booted = true;

		var bg:FlxSprite = new FlxSprite().loadGraphic(Paths.image(BG_IMAGE));
		bg.scale.set(BG_SCALE, BG_SCALE);
		bg.updateHitbox();
		bg.setPosition(BG_X, BG_Y + VIDEO_Y_OFFSET);
		add(bg);

		var topY:Float = LOGO_TOP_Y + VIDEO_Y_OFFSET;

		logoBl = new FlxSprite().loadGraphic(Paths.image(LOGO_IMAGE));
		logoBl.screenCenter(X);
		logoBl.y = topY;
		add(logoBl);

		FlxTween.tween(logoBl, {y: topY + LOGO_BOUNCE_DISTANCE}, LOGO_BOUNCE_TIME, {
			type: FlxTweenType.PINGPONG,
			ease: FlxEase.sineInOut
		});

		FlxG.sound.playMusic(Paths.music(FREAKY_MUSIC), 1);
	}

	function openMods():Void
	{
		pressing = false;
		openSubState(new ModsMenuSubState());
	}

	function startGame():Void
	{
		transitioning = true;

		// para a musica do titulo pra nao sobrepor o titleShoot
		if (FlxG.sound.music != null)
			FlxG.sound.music.stop();

		FlxG.sound.play(Paths.music(ENTER_SOUND));
		FlxG.camera.flash(FlxColor.WHITE, FLASH_DURATION);

		new FlxTimer().start(SWITCH_DELAY, function(tmr:FlxTimer)
		{
			// a week inicial vem de data/title.json (do mod ativo, ou do jogo base)
			if (!PlayState.startWeek(Week.titleWeekId()))
				PlayState.startPlaylist(['bopeebo', 'fresh'], 'normal');
		});
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (transitioning)
			return;

		if (FlxG.keys.justPressed.M)
		{
			openMods();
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
			else if (Math.abs(dx) < TAP_MAX && Math.abs(dy) < TAP_MAX)
				startGame();
		}
	}
}