package play;

import flixel.FlxBasic;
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
