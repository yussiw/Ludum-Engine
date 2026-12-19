package play;

import flixel.FlxBasic;

/**
 * Desenha UMA parte de um personagem (so o fundo/cabelo, ou so o corpo) na ordem em que for
 * adicionado ao estado. O personagem em si continua unico: so anima uma vez e usa um atlas so.
 * (o personagem fica com visible = false pra nao ser desenhado inteiro pelo grupo)
 */
class LayerPass extends FlxBasic
{
	var target:Character;
	var mode:Int;

	public function new(target:Character, mode:Int)
	{
		super();
		this.target = target;
		this.mode = mode;
		active = false;
	}

	override public function draw():Void
	{
		target.setLayerPass(mode);
		target.draw();
	}
}
