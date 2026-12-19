package substates;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxSubState;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;

using StringTools;

class DialogueSubState extends FlxSubState
{
	static inline var DEFAULT_BOX:String = 'dialogue/speech_bubble_talking';
	static inline var SKIP_HINT:String = 'dialogue/backspace';
	static inline var DEFAULT_SPEED:Float = 0.035;
	static inline var DEFAULT_FONT:String = 'vcr';
	static inline var DEFAULT_SIZE:Int = 34;
	static inline var BUBBLE_WIDTH_RATIO:Float = 0.92;
	static inline var BUBBLE_MARGIN:Float = 14;
	static inline var TEXT_PAD_X:Float = 0.08;
	static inline var TEXT_TOP:Float = 0.30;
	static inline var PORTRAIT_HEIGHT:Float = 340;
	static inline var INPUT_DELAY:Float = 0.25;

	public static function available(id:String):Bool
		return id != null && id != '' && Paths.exists(Paths.json('dialogue/$id'));

	var id:String;
	var onDone:Void->Void;
	var data:Dynamic;
	var lines:Array<Dynamic> = [];
	var index:Int = -1;
	var bad:Bool = false;

	var cam:FlxCamera;
	var dim:FlxSprite;
	var bubble:FlxSprite;
	var portrait:FlxSprite;
	var textObj:FlxText;
	var measure:FlxText;
	var hint:FlxSprite;

	var bubbleScale:Float = 1;
	var textWidth:Float = 100;
	var portraitBaseY:Float = 0;
	var portraitKey:String = null;

	var bubbleKind:String = '';
	var opening:Bool = false;
	var typing:Bool = false;
	var leaving:Bool = false;
	var inputDelay:Float = INPUT_DELAY;

	var fullText:String = '';
	var shown:Float = 0;
	var shownChars:Int = 0;
	var charDelay:Float = DEFAULT_SPEED;
	var defaultSpeed:Float = DEFAULT_SPEED;
	var lineSound:String = null;
	var lastSoundChar:Int = 0;
	var hasMusic:Bool = false;

	public function new(id:String, ?onDone:Void->Void)
	{
		super();
		this.id = id;
		this.onDone = onDone;
	}

	override public function create():Void
	{
		super.create();

		data = Paths.parseJson(Paths.json('dialogue/$id'));
		if (data != null && data.lines != null)
			lines = data.lines;
		if (lines.length == 0)
		{
			trace('dialogo "$id" vazio ou invalido');
			bad = true;
			return;
		}

		cam = new FlxCamera();
		cam.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(cam, false);

		defaultSpeed = data.speed != null ? data.speed : DEFAULT_SPEED;

		dim = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
		dim.scrollFactor.set();
		dim.alpha = 0;
		dim.cameras = [cam];
		add(dim);
		FlxTween.tween(dim, {alpha: 0.45}, 0.3);

		portrait = new FlxSprite();
		portrait.antialiasing = true;
		portrait.visible = false;
		portrait.cameras = [cam];
		add(portrait);

		var boxKey:String = data.box != null ? Std.string(data.box) : DEFAULT_BOX;
		if (!Paths.exists(Paths.xml(boxKey)))
			boxKey = DEFAULT_BOX;

		bubble = new FlxSprite();
		bubble.frames = FlxAtlasFrames.fromSparrow(Paths.image(boxKey), Paths.xml(boxKey));
		bubble.animation.addByPrefix('open', 'Speech Bubble Normal Open', 24, false);
		bubble.animation.addByPrefix('idle', 'speech bubble normal', 24, true);
		bubble.animation.addByPrefix('loudOpen', 'speech bubble loud open', 24, false);
		bubble.animation.addByPrefix('loud', 'AHH speech bubble', 24, true);
		bubble.antialiasing = true;
		bubble.visible = false;
		bubble.scrollFactor.set();
		bubble.cameras = [cam];
		add(bubble);

		bubble.animation.play('idle');
		bubbleScale = FlxG.width * BUBBLE_WIDTH_RATIO / bubble.frameWidth;
		bubble.scale.set(bubbleScale, bubbleScale);
		bubble.updateHitbox();
		portraitBaseY = FlxG.height - BUBBLE_MARGIN - bubble.height;
		textWidth = bubble.width * (1 - TEXT_PAD_X * 2);

		var fontName:String = data.font != null ? Std.string(data.font) : DEFAULT_FONT;
		if (!Paths.exists(Paths.font(fontName)))
			fontName = DEFAULT_FONT;
		var size:Int = data.size != null ? Std.int(data.size) : DEFAULT_SIZE;
		var color:FlxColor = data.color != null ? FlxColor.fromString(Std.string(data.color)) : FlxColor.BLACK;

		textObj = new FlxText(0, 0, textWidth, '', size);
		textObj.setFormat(Paths.font(fontName), size, color, LEFT);
		textObj.scrollFactor.set();
		textObj.cameras = [cam];
		add(textObj);

		measure = new FlxText(0, 0, textWidth, '', size);
		measure.setFormat(Paths.font(fontName), size, color, LEFT);

		#if !mobile
		if (Paths.exists(Paths.xml(SKIP_HINT)))
		{
			hint = new FlxSprite(18, 18);
			hint.frames = FlxAtlasFrames.fromSparrow(Paths.image(SKIP_HINT), Paths.xml(SKIP_HINT));
			hint.animation.addByPrefix('idle', 'backspace to exit0', 24, false);
			hint.animation.addByPrefix('pressed', 'backspace PRESSED', 24, false);
			hint.animation.play('idle');
			hint.scale.set(0.6, 0.6);
			hint.updateHitbox();
			hint.antialiasing = true;
			hint.scrollFactor.set();
			hint.alpha = 0.85;
			hint.cameras = [cam];
			add(hint);
		}
		#end

		if (data.music != null && Paths.exists(Paths.music(Std.string(data.music))))
		{
			FlxG.sound.playMusic(Paths.music(Std.string(data.music)), 0);
			FlxG.sound.music.fadeIn(1, 0, 0.6);
			hasMusic = true;
		}

		nextLine();
	}

	function layout():Void
	{
		bubble.scale.set(bubbleScale, bubbleScale);
		bubble.updateHitbox();
		bubble.x = (FlxG.width - bubble.width) / 2;
		bubble.y = FlxG.height - BUBBLE_MARGIN - bubble.height;
		textObj.setPosition(bubble.x + bubble.width * TEXT_PAD_X, bubble.y + bubble.height * TEXT_TOP);
	}

	function wrap(s:String):String
	{
		measure.text = s;
		var tf = measure.textField;
		var out:Array<String> = [];
		for (i in 0...tf.numLines)
			out.push(tf.getLineText(i).rtrim());
		return out.join('\n');
	}

	function nextLine():Void
	{
		index++;
		if (index >= lines.length)
		{
			finish();
			return;
		}

		var l:Dynamic = lines[index];
		var kind:String = (l.bubble != null && Std.string(l.bubble) == 'loud') ? 'loud' : 'normal';

		fullText = wrap(l.text != null ? Std.string(l.text) : '');
		charDelay = l.speed != null ? l.speed : defaultSpeed;
		lineSound = (l.sound != null && Paths.exists(Paths.sound(Std.string(l.sound)))) ? Std.string(l.sound) : null;
		shown = 0;
		shownChars = 0;
		lastSoundChar = 0;
		textObj.text = '';

		setPortrait(l);

		if (kind != bubbleKind)
		{
			bubbleKind = kind;
			bubble.visible = true;
			bubble.animation.play(kind == 'loud' ? 'loudOpen' : 'open', true);
			opening = true;
			typing = false;
		}
		else
		{
			typing = true;
		}
	}

	function setPortrait(l:Dynamic):Void
	{
		var key:String = l.portrait != null ? Std.string(l.portrait) : null;
		if (key == null || !Paths.exists(Paths.image(key)))
		{
			portrait.visible = false;
			return;
		}

		if (key != portraitKey)
		{
			portrait.loadGraphic(Paths.image(key));
			portraitKey = key;
		}

		var mult:Float = l.scale != null ? l.scale : 1;
		var s:Float = mult * PORTRAIT_HEIGHT / portrait.frameHeight;
		portrait.scale.set(s, s);
		portrait.updateHitbox();

		var right:Bool = l.side != null && Std.string(l.side) == 'right';
		var targetX:Float = right ? FlxG.width - portrait.width - 30 : 30;
		portrait.y = portraitBaseY - portrait.height + 40;
		portrait.x = targetX + (right ? 60 : -60);
		portrait.alpha = 0;
		portrait.visible = true;

		FlxTween.cancelTweensOf(portrait);
		FlxTween.tween(portrait, {x: targetX, alpha: 1}, 0.25, {ease: FlxEase.quadOut});
	}

	function advanceText(elapsed:Float):Void
	{
		shown += elapsed / Math.max(charDelay, 0.001);
		var n:Int = Std.int(Math.min(shown, fullText.length));
		if (n != shownChars)
		{
			shownChars = n;
			textObj.text = fullText.substr(0, n);
			if (lineSound != null && n - lastSoundChar >= 2)
			{
				lastSoundChar = n;
				FlxG.sound.play(Paths.sound(lineSound), 0.6);
			}
		}
		if (n >= fullText.length)
			typing = false;
	}

	function completeText():Void
	{
		shown = fullText.length;
		shownChars = fullText.length;
		textObj.text = fullText;
		typing = false;
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (bad)
		{
			bad = false;
			leaving = true;
			close();
			if (onDone != null)
				onDone();
			return;
		}
		if (leaving)
			return;

		inputDelay -= elapsed;

		if (bubble.visible)
			layout();

		if (opening && bubble.animation.finished)
		{
			opening = false;
			bubble.animation.play(bubbleKind == 'loud' ? 'loud' : 'idle', true);
			typing = true;
		}

		if (typing)
			advanceText(elapsed);

		if (inputDelay > 0)
			return;

		var skip:Bool = FlxG.keys.justPressed.BACKSPACE || FlxG.keys.justPressed.ESCAPE #if android || FlxG.android.justReleased.BACK #end;
		if (skip)
		{
			if (hint != null)
				hint.animation.play('pressed', true);
			finish();
			return;
		}

		var advance:Bool = FlxG.keys.justPressed.ENTER || FlxG.keys.justPressed.SPACE || FlxG.mouse.justPressed
			|| FlxG.touches.justStarted().length > 0;
		if (advance && !opening)
		{
			if (typing)
				completeText();
			else
				nextLine();
		}
	}

	function finish():Void
	{
		if (leaving)
			return;
		leaving = true;
		typing = false;
		opening = false;

		if (hasMusic && FlxG.sound.music != null)
		{
			var m = FlxG.sound.music;
			m.fadeOut(0.5, 0, function(_) m.stop());
		}

		for (o in [bubble, textObj, portrait, hint])
		{
			if (o != null)
				FlxTween.tween(o, {alpha: 0}, 0.25);
		}
		FlxTween.tween(dim, {alpha: 0}, 0.25, {
			onComplete: function(_)
			{
				close();
				if (onDone != null)
					onDone();
			}
		});
	}

	override public function destroy():Void
	{
		if (cam != null && FlxG.cameras.list.indexOf(cam) >= 0)
			FlxG.cameras.remove(cam, true);
		if (measure != null)
			measure.destroy();
		super.destroy();
	}
}
