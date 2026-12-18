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

/**
 * Transicao de tela do FNF original: uma faixa preta com a borda suave varrendo a tela na vertical.
 *  - saida (cobre a tela): a faixa desce, 0.7s.
 *  - entrada (revela o estado novo): a faixa sobe, 1s.
 *
 * Uso:
 *  - pra trocar de estado, de qualquer estado ou substate:  TransitionSubState.go(new TitleState());
 *  - no create() do estado novo (depois de montar a cena):  TransitionSubState.openIn(this);
 */
class TransitionSubState extends FlxSubState
{
	public static inline var OUT_TIME:Float = 0.7;
	public static inline var IN_TIME:Float = 1.0;

	static var busy:Bool = false;

	/** Cobre a tela e depois troca pro proximo estado. Ignora chamadas repetidas enquanto roda. */
	public static function go(next:FlxState, duration:Float = OUT_TIME):Void
	{
		if (busy)
			return;
		busy = true;

		// abre em cima do que estiver ativo (estado, ou o substate mais fundo: pausa, game over...)
		var from:FlxState = FlxG.state;
		while (from.subState != null)
			from = from.subState;

		from.openSubState(new TransitionSubState(false, duration, function()
		{
			FlxG.switchState(next);
			busy = false;
		}));
	}

	/** Revela o estado que acabou de abrir. O estado continua rodando por baixo. */
	public static function openIn(state:FlxState, duration:Float = IN_TIME):Void
	{
		busy = false;
		state.persistentUpdate = true;
		state.persistentDraw = true;
		state.openSubState(new TransitionSubState(true, duration));
	}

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

		// camera propria por cima de tudo: nao sofre com o zoom da camera do jogo
		cam = new FlxCamera(0, 0, FlxG.width, FlxG.height);
		cam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(cam, false);

		var w:Int = FlxG.width;
		var h:Int = FlxG.height;
		var blackH:Int = h + 400;

		// borda suave: preto no topo -> transparente embaixo (fica logo abaixo do bloco preto)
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

		// y do bloco preto. Saida: de acima da tela ate cobrir tudo. Entrada: de cobrindo tudo ate sair por cima.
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
