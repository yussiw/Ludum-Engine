package play;

import animate.FlxAnimate;
import animate.FlxAnimateFrames;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.util.FlxColor;

using StringTools;

/**
 * Personagem guiado por assets/data/characters/<id>.json.
 *  - "atlas": pasta com Animation.json + spritemap (Adobe Animate). Anims por "label" (e "indices").
 *  - "image": Sparrow (.png + .xml). Anims por "prefix".
 */
class Character extends FlxAnimate
{
	public var charId:String;
	public var isPlayer:Bool = false;
	public var icon:String = 'face';
	public var healthColor:FlxColor = 0xFFA1A1A1;
	public var idleAnim:String = 'idle';
	public var singSteps:Float = 4;
	public var holdTimer:Float = 0;
	public var specialAnim:Bool = false;
	public var stunned:Bool = false;

	/** Timelines do atlas que tem camada de fundo (cabelo) + quais camadas sao. Preenchido por "backLayers" do json. */
	var passTimelines:Array<animate.internal.Timeline> = [];
	var passBack:Array<Array<Bool>> = [];

	var offsets:Map<String, Array<Float>> = new Map();
	var danced:Bool = false;
	var hasDanceLR:Bool = false;

	public function new(x:Float, y:Float, id:String, isPlayer:Bool = false)
	{
		super(x, y);
		this.charId = id;
		this.isPlayer = isPlayer;

		var data:Dynamic = Paths.parseJson(Paths.json('characters/$id'));
		if (data == null)
		{
			trace('personagem "$id" nao encontrado');
			return;
		}

		if (data.icon != null)
			icon = data.icon;
		if (data.healthColor != null)
			healthColor = FlxColor.fromRGB(data.healthColor[0], data.healthColor[1], data.healthColor[2]);
		if (data.idle != null)
			idleAnim = data.idle;
		if (data.singSteps != null)
			singSteps = data.singSteps;

		var isAtlas:Bool = data.atlas != null;
		if (isAtlas)
		{
			// unique = true: atlas proprio, sem reaproveitar cache velho de uma musica anterior
			frames = FlxAnimateFrames.fromAnimate('assets/images/' + data.atlas, null, null, null, true);
			var bl:Array<String> = data.backLayers;
			if (bl != null)
				collectBackLayers(bl);
		}
		else
			frames = FlxAtlasFrames.fromSparrow(Paths.image(data.image), Paths.xml(data.image));

		var list:Array<Dynamic> = data.anims;
		for (a in list)
		{
			var fps:Float = a.fps != null ? a.fps : 24;
			var loop:Bool = a.loop == true;
			var name:String = a.name;
			var indices:Array<Int> = a.indices;

			if (isAtlas)
			{
				if (indices != null)
					anim.addByFrameLabelIndices(name, a.label, indices, fps, loop);
				else
					anim.addByFrameLabel(name, a.label, fps, loop);
			}
			else
			{
				if (indices != null)
					animation.addByIndices(name, a.prefix, indices, '', fps, loop);
				else
					animation.addByPrefix(name, a.prefix, fps, loop);
			}

			var o:Array<Float> = a.offsets != null ? a.offsets : [0, 0];
			offsets.set(name, [o[0], o[1]]);
		}

		hasDanceLR = animation.exists('danceLeft') && animation.exists('danceRight');

		if (data.scale != null && data.scale != 1)
		{
			scale.set(data.scale, data.scale);
			updateHitbox();
		}
		if (data.flipX == true)
			flipX = true;

		antialiasing = true;
		dance();
	}

	/** Procura, em cada simbolo do atlas, as camadas de fundo. Item: "Camada" (qualquer simbolo) ou "Simbolo:Camada". */
	function collectBackLayers(back:Array<String>):Void
	{
		if (library == null || library.timeline == null)
			return;
		var seen:Array<animate.internal.Timeline> = [];
		walkTimeline(library.timeline, back, seen);
	}

	// percorre a arvore de simbolos so com a API publica do flixel-animate
	function walkTimeline(tl:animate.internal.Timeline, back:Array<String>, seen:Array<animate.internal.Timeline>):Void
	{
		if (tl == null || seen.contains(tl))
			return;
		seen.push(tl);

		var flags:Array<Bool> = [];
		var any:Bool = false;
		for (layer in tl.layers)
		{
			var b:Bool = back.contains(layer.name) || back.contains(tl.name + ':' + layer.name);
			flags.push(b);
			if (b)
				any = true;
		}
		if (any)
		{
			passTimelines.push(tl);
			passBack.push(flags);
		}

		for (layer in tl.layers)
		{
			if (layer.frames == null)
				continue;
			for (frame in layer.frames)
			{
				for (el in frame.elements)
				{
					if (Std.isOfType(el, animate.internal.elements.SymbolInstance))
					{
						var si:animate.internal.elements.SymbolInstance = cast el;
						if (si.libraryItem != null)
							walkTimeline(si.libraryItem.timeline, back, seen);
					}
				}
			}
		}
	}

	public inline function hasLayerPasses():Bool
		return passTimelines.length > 0;

	/** Escolhe o que a proxima chamada de draw() mostra: 0 = tudo, 1 = so o corpo, 2 = so o fundo (cabelo). */
	public function setLayerPass(mode:Int):Void
	{
		for (i in 0...passTimelines.length)
		{
			var layers = passTimelines[i].layers;
			var flags = passBack[i];
			for (j in 0...layers.length)
				layers[j].visible = mode == 0 ? true : (mode == 2 ? flags[j] : !flags[j]);
		}
	}

	public function playAnim(name:String, force:Bool = false, special:Bool = false):Void
	{
		if (!animation.exists(name))
			return;

		animation.play(name, force);
		specialAnim = special;

		var o:Array<Float> = offsets.get(name);
		if (o != null)
			offset.set(o[0], o[1]);
		else
			offset.set(0, 0);
	}

	public function dance():Void
	{
		specialAnim = false;
		if (hasDanceLR)
		{
			danced = !danced;
			playAnim(danced ? 'danceRight' : 'danceLeft', true);
		}
		else
			playAnim(idleAnim, true);
	}

	public inline function curAnimName():String
		return animation.curAnim == null ? '' : animation.curAnim.name;

	public inline function isSinging():Bool
		return curAnimName().startsWith('sing');

	public inline function animFinished():Bool
		return animation.curAnim == null || animation.curAnim.finished;

	override function update(elapsed:Float):Void
	{
		var n:String = curAnimName();

		if (isSinging())
			holdTimer += elapsed;
		else
			holdTimer = 0;

		if (isPlayer)
		{
			// depois da animacao de erro volta pro idle
			if (n.endsWith('miss') && animFinished())
				dance();
		}
		else if (isSinging() && holdTimer >= Conductor.stepCrochet * singSteps * 0.001)
		{
			dance();
			holdTimer = 0;
		}

		// animacoes especiais (hey, sad...) voltam pro idle quando terminam
		if (specialAnim && animFinished())
			dance();

		super.update(elapsed);
	}
}
