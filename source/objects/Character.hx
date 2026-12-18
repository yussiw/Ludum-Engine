package objects;

import backend.CharData;
import backend.Conductor;
import Paths;
import animate.FlxAnimate;
import flixel.util.FlxColor;

@:keep
class Character extends FlxAnimate
{
    public static final SING_ANIMS:Array<String> = ["singLEFT", "singDOWN", "singUP", "singRIGHT"];
    public var id:String;
    public var isPlayer:Bool;
    public var holdTimer:Float = 0;
    public var singSteps:Float = 4;
    public var icon:String = "face";
    public var healthColor:FlxColor = FlxColor.RED;

    var offsets:Map<String, Array<Float>> = new Map();
    var idle:String = "idle";
    var swapSing:Bool = false;
    var hasDanceSides:Bool = false;
    var danceRight:Bool = false;

    public static function create(x:Float, y:Float, id:String, isPlayer:Bool):Character
        return new Character(x, y, id, isPlayer);

    public function new(x:Float, y:Float, id:String, isPlayer:Bool)
    {
        super(x, y);
        this.id = id;
        this.isPlayer = isPlayer;
        var data = Paths.json("data/characters/" + id + ".json");
        if (data == null) data = CharData.load("bf");
        if (data == null) {
            trace('Dados do personagem não encontrados: $id');
            return;
        }

        if (data.atlas != null) frames = Paths.animate(Std.string(data.atlas));
        else if (data.image != null) frames = Paths.sparrow(Std.string(data.image));

        if (data.scale != null) scale.set(data.scale, data.scale);
        flipX = data.flipX == true;
        swapSing = data.swapSing == true;
        if (data.icon != null) icon = data.icon;
        if (data.idle != null) idle = data.idle;
        if (data.singSteps != null) singSteps = data.singSteps;
        healthColor = isPlayer ? 0xFF66FF33 : 0xFFFF0000;
        if (data.healthColor != null) {
            var color:Array<Int> = data.healthColor;
            if (color.length >= 3) healthColor = FlxColor.fromRGB(color[0], color[1], color[2]);
        }

        var animations:Array<Dynamic> = data.anims == null ? [] : cast data.anims;
        for (animData in animations) {
            var fps:Int = animData.fps == null ? 24 : animData.fps;
            var loop:Bool = animData.loop == true;
            if (isAnimate && animData.label != null) {
                if (animData.indices != null) anim.addByFrameLabelIndices(animData.name, animData.label, animData.indices, fps, loop);
                else anim.addByFrameLabel(animData.name, animData.label, fps, loop);
            } else if (isAnimate && animData.symbol != null) {
                if (animData.indices != null) anim.addBySymbolIndices(animData.name, animData.symbol, animData.indices, fps, loop);
                else anim.addBySymbol(animData.name, animData.symbol, fps, loop);
            } else if (animData.indices != null)
                animation.addByIndices(animData.name, animData.prefix, animData.indices, "", fps, loop);
            else if (animData.prefix != null)
                animation.addByPrefix(animData.name, animData.prefix, fps, loop);
            var off:Array<Float> = animData.offsets == null ? [0, 0] : animData.offsets;
            offsets.set(animData.name, off);
        }
        hasDanceSides = animation.exists("danceLeft") && animation.exists("danceRight");
        dance();
        updateHitbox();
    }

    public function playAnim(name:String, force:Bool = true):Void
    {
        if (!animation.exists(name)) return;
        animation.play(name, force);
        var offsetData = offsets.get(name);
        if (offsetData != null) offset.set(offsetData[0], offsetData[1]);
    }

    public function dance():Void
    {
        if (hasDanceSides) {
            danceRight = !danceRight;
            playAnim(danceRight ? "danceRight" : "danceLeft");
        } else playAnim(idle);
    }

    public function danceIfIdle():Void
    {
        var current = animation.curAnim == null ? null : animation.curAnim.name;
        if (current == null || !StringTools.startsWith(current, "sing")) dance();
    }

    public function sing(lane:Int, miss:Bool = false):Void
    {
        if (lane < 0 || lane > 3) return;
        if (swapSing && (lane == 0 || lane == 3)) lane = 3 - lane;
        holdTimer = 0;
        playAnim(SING_ANIMS[lane] + (miss ? "miss" : ""));
    }

    override function update(elapsed:Float):Void
    {
        super.update(elapsed);
        var current = animation.curAnim == null ? null : animation.curAnim.name;
        if (current != null && StringTools.startsWith(current, "sing")) {
            holdTimer += elapsed;
            if (holdTimer >= Conductor.stepCrochet * 0.001 * singSteps) {
                dance();
                holdTimer = 0;
            }
        } else holdTimer = 0;
    }
}