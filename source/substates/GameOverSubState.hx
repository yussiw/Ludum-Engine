package substates;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxSubState;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import states.PlayState;
import states.TitleState;

/**
 * Game over do Ludum Dare original: tela preta, "LOSE..." animado embaixo a esquerda e "RESTART?" em cima a direita.
 * (posicoes e escalas medidas no print do jogo original; ajuste nas constantes abaixo)
 */
class GameOverSubState extends FlxSubState
{
	// "LOSE..." (hud/lose, 27 quadros)
	static inline var LOSE_X:Float = 105;
	static inline var LOSE_Y:Float = 120;
	static inline var LOSE_SCALE:Float = 0.95;

	// "RESTART?" (hud/restart)
	static inline var RESTART_X:Float = 508;
	static inline var RESTART_Y:Float = 62;
	static inline var RESTART_SCALE:Float = 0.58;

	var camOver:FlxCamera;
	var black:FlxSprite;
	var lose:FlxSprite;
	var restart:FlxSprite;
	var confirmed:Bool = false;

	// os parametros ficam so por compatibilidade com o PlayState (antes mostrava o bf-dead)
	public function new(x:Float = 0, y:Float = 0, zoom:Float = 1)
	{
		super();
	}

	override public function create():Void
	{
		super.create();

		camOver = new FlxCamera();
		camOver.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(camOver, false);

		FlxG.sound.play(Paths.sound('gameOverSFX'));

		// tela preta por cima de tudo
		black = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		black.scale.set(FlxG.width, FlxG.height);
		black.updateHitbox();
		black.scrollFactor.set();
		black.alpha = 0;
		black.cameras = [camOver];
		add(black);
		FlxTween.tween(black, {alpha: 1}, 0.3);

		// LOSE... : toca uma vez e fica no ultimo quadro
		lose = new FlxSprite(LOSE_X, LOSE_Y);
		lose.frames = FlxAtlasFrames.fromSparrow(Paths.image('hud/lose'), Paths.xml('hud/lose'));
		lose.animation.addByPrefix('lose', 'lose... instance 1', 24, false);
		lose.scale.set(LOSE_SCALE, LOSE_SCALE);
		lose.updateHitbox();
		lose.antialiasing = true;
		lose.scrollFactor.set();
		lose.cameras = [camOver];
		lose.visible = false;
		add(lose);

		// RESTART? : aparece em fade
		restart = new FlxSprite(RESTART_X, RESTART_Y).loadGraphic(Paths.image('hud/restart'));
		restart.scale.set(RESTART_SCALE, RESTART_SCALE);
		restart.updateHitbox();
		restart.antialiasing = true;
		restart.alpha = 0;
		restart.scrollFactor.set();
		restart.cameras = [camOver];
		add(restart);

		new FlxTimer().start(0.3, function(_)
		{
			lose.visible = true;
			lose.animation.play('lose');
			FlxTween.tween(restart, {alpha: 1}, 0.5, {ease: FlxEase.quartInOut});
		});
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (confirmed)
			return;

		if (FlxG.keys.justPressed.ESCAPE #if android || FlxG.android.justReleased.BACK #end)
		{
			confirmed = true;
			PlayState.playlistIndex = 0;
			TransitionSubState.go(new TitleState());
		}
		else if (FlxG.keys.justPressed.ENTER || FlxG.mouse.justPressed || FlxG.touches.justStarted().length > 0)
		{
			confirmed = true;
			FlxG.sound.play(Paths.sound('gameOverEnd'));
			FlxTween.tween(lose, {alpha: 0}, 0.4);
			FlxTween.tween(restart, {alpha: 0}, 0.4);
			new FlxTimer().start(0.7, function(_)
			{
				FlxG.camera.fade(FlxColor.BLACK, 1, false, function()
				{
					FlxG.switchState(new PlayState());
				});
			});
		}
	}

	override public function destroy():Void
	{
		if (camOver != null && FlxG.cameras.list.indexOf(camOver) >= 0)
			FlxG.cameras.remove(camOver, true);
		super.destroy();
	}
}