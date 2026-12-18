package states;

import flixel.FlxG;
import flixel.FlxState;
import flixel.FlxSprite;
import flixel.FlxObject;
import objects.Character;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.tweens.FlxTween;
import haxe.Json;

private class PlayNote extends FlxSprite
{
    public var strumTime:Float;
    public var lane:Int;
    public var hit:Bool = false;
    public var mustPress:Bool;
    public var sustainLength:Float;
    public var sustainBody:FlxSprite;

    public function new(time:Float, lane:Int, mustPress:Bool, sustainLength:Float, atlas:FlxAtlasFrames)
    {
        super();
        strumTime = time;
        this.lane = lane;
        this.mustPress = mustPress;
        this.sustainLength = sustainLength;
        frames = atlas;
        if (sustainLength > 0) {
            sustainBody = new FlxSprite();
            sustainBody.makeGraphic(18, Std.int(Math.max(2, sustainLength * 0.45)), 0xFFB8D8FF);
            sustainBody.alpha = 0.65;
        }
        var prefixes = ["purple0000", "blue0000", "green0000", "red0000"];
        animation.addByPrefix("scroll", prefixes[lane], 24, false);
        animation.play("scroll");
        setGraphicSize(56, 56);
        updateHitbox();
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
    var score:Int = 0;
    var misses:Int = 0;
    var health:Float = 1;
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
    var noteAtlas:FlxAtlasFrames;
    var dad:Character;
    var bf:Character;
    var gf:Character;
    var camFollow:FlxObject;
    var vocals:flixel.sound.FlxSound;
    var stageZoom:Float = 0.9;
    var songEvents:Array<Dynamic> = [];
    var eventIndex:Int = 0;
    var lastBeat:Int = -1;

    override public function create():Void
    {
        super.create();
        FlxG.camera.bgColor = FlxColor.BLACK;
        TransitionSubState.init();
        noteAtlas = FlxAtlasFrames.fromSparrow("assets/images/default.png", "assets/images/default.xml");

        chart = Json.parse(openfl.utils.Assets.getText("assets/songs/" + SONG + "/charts/normal.json"));
        backend.Conductor.changeBPM(chart.bpm == null ? 100 : chart.bpm);
        sections = chart.notes;
        for (s in sections)
        {
            var count = 0;
            if (s.mustHitSection == true)
                for (n in s.sectionNotes)
                    if (Std.int(n[1]) < 4) count++;
            sectionNoteCounts.push(count);
        }


        var stageName:String = chart.stage != null ? chart.stage : "default";
        var stageData:Dynamic = Json.parse(openfl.utils.Assets.getText("assets/data/stages/" + stageName + ".json"));
        stageZoom = stageData.zoom == null ? 0.9 : stageData.zoom;
        FlxG.camera.zoom = stageZoom;
        var front:Array<FlxSprite> = [];
        for (o in (cast stageData.objects:Array<Dynamic>)) {
            var imagePath = "assets/images/" + o.image + ".png";
            if (!openfl.utils.Assets.exists(imagePath)) continue;
            var stageSprite = new FlxSprite(o.x, o.y, openfl.utils.Assets.getBitmapData(imagePath));
            var scroll:Float = o.scroll == null ? 1 : o.scroll;
            stageSprite.scrollFactor.set(scroll, scroll);
            if (o.scale != null) stageSprite.scale.set(o.scale, o.scale);
            stageSprite.updateHitbox();
            if (o.front == true) front.push(stageSprite); else add(stageSprite);
        }
        var playerId:String = chart.player1 != null ? chart.player1 : "bf";
        var opponentId:String = chart.player2 != null ? chart.player2 : "dad";
        var bfPos:Array<Float> = stageData.bf;
        var dadPos:Array<Float> = stageData.dad;
        var gfPos:Array<Float> = stageData.gf;
        dad = Character.create(dadPos[0], dadPos[1], opponentId, false);
        bf = Character.create(bfPos[0], bfPos[1], playerId, true);
        gf = Character.create(gfPos[0], gfPos[1], "gf", false);
        add(gf);
        add(dad);
        add(bf);
        for (stageFront in front) add(stageFront);
        camFollow = new FlxObject(0, 0, 1, 1);
        add(camFollow);
        focusCamera(false);
        FlxG.camera.follow(camFollow, LOCKON, 0.04);

        var laneWidth = 112;
        var startX = (FlxG.width - laneWidth * 4) / 2;
        for (i in 0...4)
        {
            var receptor = new FlxSprite(startX + i * laneWidth, 125);
            receptor.frames = noteAtlas;
            var arrows = ["arrowLEFT0000", "arrowDOWN0000", "arrowUP0000", "arrowRIGHT0000"];
            var dirs = ["left", "down", "up", "right"];
            receptor.animation.addByPrefix("static", arrows[i], 24, false);
            receptor.animation.addByPrefix("press", dirs[i] + " press", 24, false);
            receptor.animation.addByPrefix("confirm", dirs[i] + " confirm", 24, false);
            receptor.animation.play("static");
            receptor.animation.finishCallback = function(name:String) {
                if (name != "static") receptor.animation.play("static");
            };
            receptor.setGraphicSize(70, 70);
            receptor.updateHitbox();
            receptor.alpha = 0.65;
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
        var voicesPath = "assets/songs/" + SONG + "/audio/Voices.ogg";
        if (openfl.utils.Assets.exists(voicesPath)) vocals = FlxG.sound.load(voicesPath);
        var eventPath = "assets/songs/" + SONG + "/events.json";
        if (openfl.utils.Assets.exists(eventPath)) songEvents = Json.parse(openfl.utils.Assets.getText(eventPath)).events;
        FlxG.sound.playMusic("assets/songs/" + SONG + "/audio/Inst.ogg", 1, false, null, true);
        if (vocals != null) vocals.play();
        songStarted = true;
        loadSection(0);
    }


    function focusCamera(playerSide:Bool):Void
    {
        if (camFollow == null || bf == null || dad == null) return;
        var target = playerSide ? bf : dad;
        var mid = target.getMidpoint();
        camFollow.setPosition(mid.x + (playerSide ? -100 : 150), mid.y - 100);
        FlxG.camera.zoom = stageZoom;
    }

    function processSongEvents():Void
    {
        while (eventIndex < songEvents.length && songEvents[eventIndex].t <= songTime) {
            var event = songEvents[eventIndex++];
            if (event.e == "Play Anim") {
                var slot = Std.int(Std.parseFloat(Std.string(event.v1)));
                var target:Character = slot == 0 ? dad : (slot == 1 ? bf : gf);
                if (target != null) target.playAnim(Std.string(event.v2));
            }
        }
    }

    function loadSection(index:Int):Void
    {
        if (index >= sections.length) return;
        var sec = sections[index];
        var mustHit:Bool = sec.mustHitSection == true;
        focusCamera(mustHit);
        if (!mustHit && dad != null) dad.danceIfIdle();
        for (raw in sec.sectionNotes)
        {
            var rawLane = Std.int(raw[1]);
            if (rawLane < 0) continue;
            var lane = rawLane % 4;
            var mustPress = rawLane < 4 ? mustHit : !mustHit;
            var note = new PlayNote(raw[0], lane, mustPress, raw[2] == null ? 0 : raw[2], noteAtlas);
            var laneWidth = 80;
            note.x = (mustPress ? 660 : 80) + lane * laneWidth;
            note.y = -60;
            if (note.sustainBody != null) add(note.sustainBody);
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
            if (n.mustPress && !n.hit && n.lane == lane && Math.abs(n.strumTime - songTime) <= HIT_WINDOW)
                if (target == null || n.strumTime < target.strumTime) target = n;
        if (target != null)
        {
            target.hit = true;
            target.kill();
            if (target.sustainBody != null) target.sustainBody.kill();
            bf.sing(lane);
            combo++;
            score += 350;
            health = Math.min(2, health + 0.023);
            sectionRemaining--;
            if (sectionRemaining <= 0 && sectionHadNotes)
                showComboGroup();
        }
        receptors[lane].animation.play(target == null ? "press" : "confirm", true);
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
            if (vocals != null) vocals.stop();
            TransitionSubState.go(new TitleState());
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

        if (songStarted) {
            songTime = FlxG.sound.music.time;
            if (vocals != null && vocals.playing && Math.abs(vocals.time - songTime) > 45) vocals.time = songTime;
            processSongEvents();
            var beat = Std.int(songTime / (60000 / (chart.bpm == null ? 100 : chart.bpm)));
            if (beat != lastBeat) {
                lastBeat = beat;
                if (gf != null) gf.dance();
                if (dad != null) dad.danceIfIdle();
                if (bf != null) bf.danceIfIdle();
            }
        }

        for (n in notes)
        {
            if (n == null || !n.exists || n.hit) continue;
            n.y = 195 + (n.strumTime - songTime) * SPEED;
            if (n.sustainBody != null) {
                n.sustainBody.x = n.x + (n.width - n.sustainBody.width) * 0.5;
                n.sustainBody.y = n.y - n.sustainBody.height + n.height * 0.5;
            }
            if (!n.mustPress && songTime >= n.strumTime) {
                n.hit = true;
                n.kill();
                if (n.sustainBody != null) n.sustainBody.kill();
                if (dad != null) dad.sing(n.lane);
                continue;
            }
            if (n.mustPress && n.y > FlxG.height)
            {
                n.kill();
                if (n.sustainBody != null) n.sustainBody.kill();
                combo = 0;
                misses++;
                health = Math.max(0, health - 0.047);
                if (bf != null) bf.sing(n.lane, true);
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
            TransitionSubState.go(new TitleState());
        }
    }

    override public function destroy():Void
    {
        if (comboTween != null) comboTween.cancel();
        if (vocals != null) vocals.stop();
        super.destroy();
    }
}