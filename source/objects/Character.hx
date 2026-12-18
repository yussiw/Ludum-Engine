package objects;

import animate.FlxAnimate;
import animate.FlxAnimateAssets;
import animate.FlxAnimateFrames;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.graphics.FlxGraphic;
import flixel.util.FlxColor;
import haxe.Json;
import openfl.Assets;

class Character extends FlxAnimate
{
    public static final SING_ANIMS:Array<String> = ["singLEFT", "singDOWN", "singUP", "singRIGHT"];
    public var id:String;
    public var isPlayer:Bool;
    public var icon:String = "face";
    public var healthColor:FlxColor = FlxColor.RED;
    public var holdTimer:Float = 0;
    public var singSteps:Float = 4;

    var idle:String = "idle";
    var offsets:Map<String, Array<Float>> = new Map();
    var danceRight:Bool = false;
    var hasDanceSides:Bool = false;
    var swapSing:Bool = false;

    public function new(x:Float, y:Float, id:String, isPlayer:Bool)
    {
        super(x, y);
        this.id = id;
        this.isPlayer = isPlayer;
        var path = "assets/data/characters/" + id + ".json";
        if (!Assets.exists(path)) path = "assets/data/characters/bf.json";
        var data:Dynamic = Json.parse(Assets.getText(path));

        if (data.atlas != null) {
            frames = loadAnimate(Std.string(data.atlas));
        } else if (data.image != null) {
            var image = "assets/images/" + data.image;
            frames = FlxAtlasFrames.fromSparrow(image + ".png", image + ".xml");
        }

        if (data.scale != null) scale.set(data.scale, data.scale);
        flipX = data.flipX == true;
        swapSing = data.swapSing == true;
        if (data.icon != null) icon = data.icon;
        if (data.idle != null) idle = data.idle;
        if (data.singSteps != null) singSteps = data.singSteps;
        if (data.healthColor != null) {
            var color:Array<Int> = data.healthColor;
            healthColor = FlxColor.fromRGB(color[0], color[1], color[2]);
        }

        for (animData in (cast data.anims:Array<Dynamic>)) {
            var fps:Int = animData.fps == null ? 24 : animData.fps;
            var loop:Bool = animData.loop == true;
            if (isAnimate && animData.label != null) {
                if (animData.indices != null)
                    anim.addByFrameLabelIndices(animData.name, animData.label, animData.indices, fps, loop);
                else
                    anim.addByFrameLabel(animData.name, animData.label, fps, loop);
            } else if (isAnimate && animData.symbol != null) {
                if (animData.indices != null)
                    anim.addBySymbolIndices(animData.name, animData.symbol, animData.indices, fps, loop);
                else
                    anim.addBySymbol(animData.name, animData.symbol, fps, loop);
            } else if (animData.indices != null) {
                animation.addByIndices(animData.name, animData.prefix, animData.indices, "", fps, loop);
            } else if (animData.prefix != null) {
                animation.addByPrefix(animData.name, animData.prefix, fps, loop);
            }
            var off:Array<Float> = animData.offsets == null ? [0, 0] : animData.offsets;
            offsets.set(animData.name, off);
        }
        hasDanceSides = animation.exists("danceLeft") && animation.exists("danceRight");
        dance();
        updateHitbox();
    }

    function loadAnimate(key:String):FlxAnimateFrames
    {
        var base = "assets/images/" + key + "/";
        var animationPath = base + "Animation.json";
        if (!Assets.exists(animationPath)) return null;
        var maps:Array<Dynamic> = [];
        var index = 1;
        while (Assets.exists(base + "spritemap" + index + ".json") && Assets.exists(base + "spritemap" + index + ".png")) {
            var graphic = FlxG.bitmap.add(Assets.getBitmapData(base + "spritemap" + index + ".png"), false, key + "_spritemap" + index);
            maps.push({source: graphic, json: Assets.getText(base + "spritemap" + index + ".json")});
            index++;
        }
        if (maps.length == 0) return null;
        var old = FlxAnimateAssets.exists;
        FlxAnimateAssets.exists = function(p, type) return p.length > 260 ? false : old(p, type);
        return FlxAnimateFrames.fromAnimate(Assets.getText(animationPath),
            maps, null, key);
    }

    public function playAnim(name:String, force:Bool = true):Void
    {
        if (!animation.exists(name)) return;
        animation.play(name, force);
        var off = offsets.get(name);
        if (off != null) offset.set(off[0], off[1]);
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
            if (holdTimer >= backend.Conductor.stepCrochet * 0.001 * singSteps) {
                dance();
                holdTimer = 0;
            }
        } else holdTimer = 0;
    }
}