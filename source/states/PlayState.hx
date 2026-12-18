package states;

import flixel.FlxG;
import flixel.FlxState;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.tweens.FlxTween;
import haxe.Json;

private class PlayNote extends FlxSprite
{
    public var strumTime:Float;
    public var lane:Int;
    public var hit:Bool = false;

    public function new(time:Float, lane:Int)
    {
        super();
        strumTime = time;
        this.lane = lane;
        makeGraphic(54, 22, [FlxColor.CYAN, FlxColor.LIME, FlxColor.YELLOW, FlxColor.MAGENTA][lane]);
    }
}

class PlayState extends FlxState
{
    static inline var SONG:String = "bopeebo";
    static inline var SPEED:Float = 0.45;
    static inline var HIT_WINDOW:Float = 150;

    var songTime:Float = -2000;
    var notes:Array<PlayNote> = [];
    var receptors:Array<FlxSprite> = [];
    var laneHeld:Array<Bool> = [false, false, false, false];
    var combo:Int = 0;
    var sectionRemaining:Int = 0;
    var sectionHadNotes:Bool = false;
    var comboGroup:FlxText;
    var comboTween:FlxTween;
    var songStarted:Bool = false;
    var songEnded:Bool = false;
    var inst:flixel.sound.FlxSound;
    var chart:Dynamic;
    var sections:Array<Dynamic> = [];
    var sectionIndex:Int = 0;
    var sectionNoteCounts:Array<Int> = [];
    var mobileZones:Array<FlxSprite> = [];

    override public function create():Void
    {
        super.create();
        FlxG.camera.bgColor = FlxColor.BLACK;

        chart = Json.parse(openfl.utils.Assets.getText("assets/songs/" + SONG + "/charts/normal.json"));
        sections = chart.notes;
        for (s in sections)
        {
            var count = 0;
            if (s.mustHitSection == true)
                for (n in s.sectionNotes)
                    if (Std.int(n[1]) < 4) count++;
            sectionNoteCounts.push(count);
        }

        var laneWidth = 112;
        var startX = (FlxG.width - laneWidth * 4) / 2;
        for (i in 0...4)
        {
            var receptor = new FlxSprite(startX + i * laneWidth, 145);
            receptor.makeGraphic(70, 18, 0xFF555555);
            add(receptor);
            receptors.push(receptor);

            var zone = new FlxSprite(i * (FlxG.width / 4), FlxG.height - 170);
            zone.makeGraphic(FlxG.width / 4, 170, 0x223399CC);
            add(zone);
            mobileZones.push(zone);
        }

        comboGroup = new FlxText(0, 250, FlxG.width, "", 42);
        comboGroup.setFormat("assets/fonts/vcr.ttf", 42, FlxColor.WHITE, CENTER, OUTLINE, FlxColor.BLACK);
        comboGroup.alpha = 0;
        add(comboGroup);

        var hint = new FlxText(0, FlxG.height - 32, FlxG.width, "TOQUE NAS FAIXAS  |  ESC: VOLTAR", 16);
        hint.setFormat("assets/fonts/ui.ttf", 16, FlxColor.WHITE, CENTER);
        add(hint);

        inst = FlxG.sound.load("assets/songs/" + SONG + "/audio/Inst.ogg");
        FlxG.sound.playMusic("assets/songs/" + SONG + "/audio/Inst.ogg", 1, false, null, true);
        songStarted = true;
        loadSection(0);
    }

    function loadSection(index:Int):Void
    {
        if (index >= sections.length) return;
        var sec = sections[index];
        var mustHit:Bool = sec.mustHitSection == true;
        if (!mustHit) {
            sectionRemaining = 0;
            sectionHadNotes = false;
            return;
        }
        for (raw in sec.sectionNotes)
        {
            var lane = Std.int(raw[1]);
            if (lane >= 4) continue;
            var note = new PlayNote(raw[0], lane);
            var laneWidth = 112;
            note.x = (FlxG.width - laneWidth * 4) / 2 + lane * laneWidth + 8;
            note.y = -40;
            add(note);
            notes.push(note);
        }
        sectionRemaining = sectionNoteCounts[index];
        sectionHadNotes = sectionRemaining > 0;
    }

    function pressLane(lane:Int):Void
    {
        if (lane < 0 || lane > 3) return;
        laneHeld[lane] = true;
        var target:PlayNote = null;
        for (n in notes)
            if (!n.hit && n.lane == lane && Math.abs(n.strumTime - songTime) <= HIT_WINDOW)
                if (target == null || n.strumTime < target.strumTime) target = n;
        if (target != null)
        {
            target.hit = true;
            target.kill();
            combo++;
            sectionRemaining--;
            if (sectionRemaining <= 0 && sectionHadNotes)
                showComboGroup();
        }
        receptors[lane].color = FlxColor.WHITE;
    }

    function showComboGroup():Void
    {
        comboGroup.text = "COMBO GROUP\n" + combo;
        comboGroup.alpha = 1;
        comboGroup.scale.set(1.25, 1.25);
        if (comboTween != null) comboTween.cancel();
        FlxTween.tween(comboGroup, {alpha: 0, y: comboGroup.y - 55}, 1.1, {onComplete: function(_) {
            comboGroup.y = 250;
        }});
    }

    override public function update(elapsed:Float):Void
    {
        super.update(elapsed);
        if (FlxG.keys.justPressed.ESCAPE)
        {
            FlxG.sound.music.stop();
            FlxG.switchState(new TitleState());
            return;
        }

        if (FlxG.keys.justPressed.A || FlxG.keys.justPressed.LEFT) pressLane(0);
        if (FlxG.keys.justPressed.S || FlxG.keys.justPressed.DOWN) pressLane(1);
        if (FlxG.keys.justPressed.W || FlxG.keys.justPressed.UP) pressLane(2);
        if (FlxG.keys.justPressed.D || FlxG.keys.justPressed.RIGHT) pressLane(3);

        #if mobile
        for (touch in FlxG.touches.list)
            if (touch.justPressed)
                pressLane(Std.int(touch.x / (FlxG.width / 4)));
        #end

        if (songStarted)
            songTime = FlxG.sound.music.time;

        for (n in notes)
        {
            if (n == null || !n.exists || n.hit) continue;
            n.y = 145 + (n.strumTime - songTime) * SPEED;
            if (n.y > FlxG.height)
            {
                n.kill();
                combo = 0;
                sectionRemaining--;
                if (sectionRemaining <= 0 && sectionHadNotes)
                    showComboGroup();
            }
        }

        if (sectionRemaining <= 0 && sectionIndex < sections.length - 1)
        {
            sectionIndex++;
            loadSection(sectionIndex);
        }

        for (i in 0...4)
        {
            if (laneHeld[i]) {
                receptors[i].color = 0xFF555555;
                laneHeld[i] = false;
            }
        }
        if (!songEnded && FlxG.sound.music != null && !FlxG.sound.music.playing && songTime > 0)
        {
            songEnded = true;
            FlxG.switchState(new TitleState());
        }
    }

    override public function destroy():Void
    {
        if (comboTween != null) comboTween.cancel();
        super.destroy();
    }
}