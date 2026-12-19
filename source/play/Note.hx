package play;

import flixel.FlxSprite;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.math.FlxRect;

class Note extends FlxSprite
{
	/** Largura de uma coluna (160 * 0.7, igual ao protótipo/Kade). */
	public static inline var SWAG_WIDTH:Float = 112;

	public static final COLORS:Array<String> = ['purple', 'blue', 'green', 'red'];
	public static final DIRS:Array<String> = ['LEFT', 'DOWN', 'UP', 'RIGHT'];

	static var noteFrames:FlxAtlasFrames;

	/** Zera o cache dos frames: o Flixel destroi as imagens ao trocar de estado e o cache ficaria apontando pra bitmap morto. */
	public static function resetCache():Void
		noteFrames = null;

	public var strumTime:Float = 0;
	public var noteData:Int = 0;
	public var mustPress:Bool = false;
	public var isSustainNote:Bool = false;
	public var isEnd:Bool = false;
	public var sustainLength:Float = 0;

	public var prevNote:Note;
	public var parent:Note;
	public var children:Array<Note> = [];

	public var canBeHit:Bool = false;
	public var wasGoodHit:Bool = false;
	public var tooLate:Bool = false;
	public var sustainActive:Bool = true;
	public var missHandled:Bool = false;

	/** Deslocamento em Y (so para pecas de sustain). */
	public var noteYOff:Float = 0;

	public function new(strumTime:Float, noteData:Int, ?prevNote:Note, sustain:Bool = false, stepHeight:Float = 0, isEnd:Bool = false)
	{
		super();

		this.strumTime = strumTime < 0 ? 0 : strumTime;
		this.noteData = noteData;
		this.prevNote = prevNote == null ? this : prevNote;
		this.isSustainNote = sustain;
		this.isEnd = isEnd;

		if (noteFrames == null)
			noteFrames = FlxAtlasFrames.fromSparrow(Paths.image('notes/default'), Paths.xml('notes/default'));
		frames = noteFrames;

		var c:String = COLORS[noteData];
		animation.addByPrefix('scroll', c + '0', 24, false);
		animation.addByPrefix('hold', c + ' hold piece', 24, false);
		animation.addByPrefix('end', (c == 'purple' ? 'pruple end hold' : c + ' hold end'), 24, false);

		antialiasing = true;
		scrollFactor.set();

		if (!sustain)
		{
			animation.play('scroll');
			setGraphicSize(Std.int(width * 0.7));
			updateHitbox();
		}
		else
		{
			animation.play(isEnd ? 'end' : 'hold');
			alpha = 0.6;
			// 'width' ainda era a do 1o frame do atlas (seta); usa escala fixa 0.7
			scale.set(0.7, 0.7);
			updateHitbox();
			if (!isEnd)
			{
				// a peca de meio estica ate ocupar exatamente 1 step
				scale.y = (stepHeight + 1) / frameHeight;
				updateHitbox();
			}
			noteYOff = -stepHeight + SWAG_WIDTH * 0.5;
		}

		// fica fora da tela ate o PlayState posicionar
		y = -2000;
	}

	/** Atualiza canBeHit com base na posição da musica. */
	public function updateHitState(songPos:Float):Void
	{
		if (!mustPress)
		{
			canBeHit = false;
			return;
		}

		var diff:Float = strumTime - songPos;
		if (isSustainNote)
			canBeHit = diff <= Conductor.SAFE_ZONE * 0.5 && diff >= -Conductor.SAFE_ZONE;
		else
			canBeHit = diff <= Conductor.SAFE_ZONE && diff >= -Conductor.SAFE_ZONE;

		if (diff < -Conductor.SAFE_ZONE && !wasGoodHit)
			tooLate = true;
	}

	/** Corta a parte do sustain que ja passou da linha das setas. */
	public function clipToStrum(strumY:Float):Void
	{
		var limit:Float = strumY + SWAG_WIDTH * 0.5;
		if (y + height >= limit && y <= limit)
		{
			var r:FlxRect = clipRect != null ? clipRect : new FlxRect();
			var cut:Float = (limit - y) / scale.y;
			r.set(0, cut, frameWidth, frameHeight - cut);
			clipRect = r;
		}
		else if (y > limit)
		{
			// totalmente abaixo da linha: nada a cortar
		}
	}

	public function setInactive():Void
	{
		sustainActive = false;
		alpha = 0.3;
	}
}