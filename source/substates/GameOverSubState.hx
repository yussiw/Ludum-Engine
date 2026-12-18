package substates;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.FlxSubState;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import play.Character;
import states.PlayState;
import states.TitleState;

class GameOverSubState extends FlxSubState
{
	var bf:Character;
	var restart:FlxSprite;
	var camOver:FlxCamera;
	var camFocus:FlxObject;
	var startX:Float;
	var startY:Float;
	var zoom:Float;
	var confirmed:Bool = false;
	var looping:Bool = false;

	public function new(x:Float, y:Float, zoom:Float)
	{
		super();
		startX = x;
		startY = y;
		this.zoom = zoom;
	}

	override public function create():Void
	{
		super.create();

		// bf-dead no lugar do bf; a camera passa a olhar pra ele
		bf = new Character(startX, startY, 'bf-dead', true);
		add(bf);
		bf.playAnim('firstDeath', true);

		var m = bf.getGraphicMidpoint();
		camFocus = new FlxObject(m.x, m.y, 1, 1);
		m.put();
		add(camFocus);
		FlxG.camera.follow(camFocus, LOCKON, 0.01);
		FlxG.camera.zoom = zoom;

		FlxG.sound.play(Paths.sound('gameOverSFX'));

		camOver = new FlxCamera();
		camOver.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(camOver, false);

		// imagem "restart" do Protótipo: aparece e fica flutuando
		restart = new FlxSprite(0, 50).loadGraphic(Paths.image('hud/restart'));
		restart.setGraphicSize(Std.int(restart.width * 0.6));
		restart.updateHitbox();
		restart.screenCenter(X);
		restart.antialiasing = true;
		restart.alpha = 0;
		restart.scrollFactor.set();
		restart.cameras = [camOver];
		add(restart);
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (!looping && !confirmed && bf.animFinished())
		{
			looping = true;
			bf.playAnim('deathLoop', true);
			FlxTween.tween(restart, {alpha: 1}, 1, {ease: FlxEase.quartInOut});
			FlxTween.tween(restart, {y: restart.y + 40}, 7, {ease: FlxEase.quartInOut, type: PINGPONG});
		}

		if (confirmed)
			return;

		if (FlxG.keys.justPressed.ESCAPE)
		{
			confirmed = true;
			PlayState.playlistIndex = 0;
			TransitionSubState.go(new TitleState());
		}
		else if (FlxG.keys.justPressed.ENTER || FlxG.mouse.justPressed || FlxG.touches.justStarted().length > 0)
		{
			confirmed = true;
			bf.playAnim('deathConfirm', true);
			FlxG.sound.play(Paths.sound('gameOverEnd'));
			FlxTween.tween(restart, {alpha: 0}, 0.4);
			new flixel.util.FlxTimer().start(0.7, function(_)
			{
				FlxG.camera.fade(FlxColor.BLACK, 2, false, function()
				{
					FlxG.switchState(new PlayState());
				});
			});
		}
	}

	override public function destroy():Void
	{
		FlxG.cameras.remove(camOver, true);
		super.destroy();
	}
}
