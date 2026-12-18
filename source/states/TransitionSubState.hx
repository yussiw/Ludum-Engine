package states;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.FlxSubState;
import flixel.tweens.FlxEase;
import flixel.util.FlxColor;
import flixel.util.FlxGradient;

class TransitionSubState extends FlxSubState
{
    public static inline var DURATION:Float = 0.4;
    static inline var EDGE:Int = 360;
    public static var busy:Bool = false;
    static var pendingIn:Bool = false;
    static var hooked:Bool = false;

    public static function init():Void
    {
        if (hooked) return;
        hooked = true;
        FlxG.signals.postStateSwitch.add(onStateSwitched);
    }

    static function onStateSwitched():Void
    {
        busy = false;
        if (!pendingIn) return;
        pendingIn = false;
        var state = FlxG.state;
        if (state == null) return;
        var transition = new TransitionSubState(false);
        transition.parentState = state;
        transition.previousPersistentUpdate = state.persistentUpdate;
        state.persistentUpdate = true;
        state.openSubState(transition);
    }

    public static function go(next:FlxState):Void
    {
        if (busy || next == null) return;
        busy = true;
        var leaf:FlxState = FlxG.state;
        while (leaf.subState != null) leaf = leaf.subState;
        var transition = new TransitionSubState(true);
        transition.next = next;
        leaf.openSubState(transition);
    }

    var isOut:Bool;
    var next:FlxState;
    var parentState:FlxState;
    var previousPersistentUpdate:Bool = false;
    var camera:FlxCamera;
    var block:FlxSprite;
    var edge:FlxSprite;
    var time:Float = 0;
    var finished:Bool = false;

    public function new(isOut:Bool)
    {
        super();
        this.isOut = isOut;
    }

    override function create():Void
    {
        super.create();
        camera = new FlxCamera();
        camera.bgColor = FlxColor.TRANSPARENT;
        FlxG.cameras.add(camera, false);
        block = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
        block.scrollFactor.set();
        block.cameras = [camera];
        add(block);
        edge = FlxGradient.createGradientFlxSprite(FlxG.width, EDGE,
            isOut ? [FlxColor.BLACK, FlxColor.TRANSPARENT] : [FlxColor.TRANSPARENT, FlxColor.BLACK]);
        edge.scrollFactor.set();
        edge.cameras = [camera];
        add(edge);
        place(0);
    }

    function place(progress:Float):Void
    {
        var height = FlxG.height;
        if (isOut) {
            block.y = -height - EDGE + (height + EDGE) * progress;
            edge.y = block.y + height;
        } else {
            block.y = (height + EDGE) * progress;
            edge.y = block.y - EDGE;
        }
    }

    override function update(elapsed:Float):Void
    {
        super.update(elapsed);
        if (finished) return;
        time += elapsed;
        var progress = Math.min(1, time / DURATION);
        place(isOut ? FlxEase.quadIn(progress) : FlxEase.quadOut(progress));
        if (progress >= 1) {
            finished = true;
            if (isOut) {
                var destination = next;
                next = null;
                pendingIn = true;
                FlxG.switchState(destination);
            } else {
                busy = false;
                close();
            }
        }
    }

    override function destroy():Void
    {
        if (parentState != null) {
            parentState.persistentUpdate = previousPersistentUpdate;
            parentState = null;
        }
        if (camera != null) {
            if (FlxG.cameras.list.indexOf(camera) >= 0)
                FlxG.cameras.remove(camera);
            camera = null;
        }
        super.destroy();
    }
}
