package states;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxObject;
import flixel.FlxSprite;
import flixel.FlxState;
import flixel.FlxSubState;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.math.FlxMath;
import flixel.sound.FlxSound;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.ui.FlxBar;
import flixel.util.FlxColor;
import flixel.util.FlxSave;
import flixel.util.FlxSort;
import play.BuildManager;
import play.Character;
import scripting.ScriptHandler;
import play.Conductor;
import play.HealthIcon;
import play.LayerPass;
import play.Note;
import play.Song;
import play.Week;
import play.Week.WeekData;
import play.StrumNote;
import substates.DialogueSubState;
import substates.GameOverSubState;
import substates.PauseSubState;
import substates.TransitionSubState;
import substates.VideoSubState;

using StringTools;

typedef CutsceneStep =
{
	var kind:String;
	var id:String;
}

@:keep
class PlayState extends FlxState
{
	public static var playlist:Array<String> = ['bopeebo', 'fresh'];
	public static var playlistIndex:Int = 0;
	public static var difficulty:String = 'normal';

	public static var currentWeek:Null<WeekData> = null;
	public static var skipCutscenes:Bool = false;

	public static function startWeek(id:String):Bool
	{
		var w:Null<WeekData> = Week.load(id);
		if (w == null)
		{
			trace('week "$id" nao encontrada');
			return false;
		}
		currentWeek = w;
		playlist = w.songs;
		playlistIndex = 0;
		difficulty = w.difficulty;
		TransitionSubState.go(new PlayState());
		return true;
	}

	public static function startPlaylist(songs:Array<String>, diff:String = 'normal'):Void
	{
		currentWeek = null;
		playlist = songs;
		playlistIndex = 0;
		difficulty = diff;
		TransitionSubState.go(new PlayState());
	}

	static inline var STRUM_Y:Float = 50;
	static inline var PLAYER_ICON:String = 'bf-old';

	public static var ghostTapping:Bool = false;
	static var optionsLoaded:Bool = false;
	static inline var CAM_LERP:Float = 0.04;

	static inline var HEALTH_SICK:Float = 0.04;
	static inline var HEALTH_GOOD:Float = 0.02;
	static inline var HEALTH_BAD:Float = 0.0;
	static inline var HEALTH_SHIT:Float = 0.0;
	static inline var HEALTH_HOLD:Float = 0.0075;
	static inline var HEALTH_MISS:Float = -0.06;
	static inline var HEALTH_GHOST:Float = -0.04;
	static inline var HEALTH_DROP:Float = -0.04;

	static inline var WIN_FPS:Int = 24;
	static inline var WIN_SCALE:Float = 0.6;
	static inline var WIN_INPUT_DELAY:Float = 1;

	public var song:Song;
	public var scripts:ScriptHandler;
	public var songSpeed:Float = 1;
	var stepHeight:Float = 0;

	public var camGame:FlxCamera;
	public var camHUD:FlxCamera;
	public var camFollow:FlxObject;
	public var defaultCamZoom:Float = 0.9;
	public var camZooming:Bool = false;

	public var dad:Character;
	public var bf:Character;
	public var gf:Character;
	public var gfSpeed:Int = 1;

	var unspawnNotes:Array<Note> = [];
	var spawnIndex:Int = 0;
	var liveNotes:Array<Note> = [];
	public var strumGroup:FlxTypedGroup<StrumNote>;
	public var playerStrums:Array<StrumNote> = [];
	public var opponentStrums:Array<StrumNote> = [];

	public var opponentStrumAnims:Bool = false;
	var sustainGroup:FlxTypedGroup<Note>;
	var noteGroup:FlxTypedGroup<Note>;

	public var healthBarBG:FlxSprite;
	public var healthBar:FlxBar;
	public var iconP1:HealthIcon;
	public var iconP2:HealthIcon;
	var iconScale:Float = 1;
	var comboGroup:FlxTypedGroup<FlxSprite>;

	public var health:Float = 1;

	public var combo:Int = 0;
	var sectionHits:Int = 0;
	var sectionMisses:Int = 0;
	public var curSection:Int = -1;

	public var vocals:FlxSound;
	var countingDown:Bool = false;
	var countdownTick:Int = 0;
	var songStarted:Bool = false;
	var lastMusicTime:Float = -1;
	public var curStep:Int = -9999;
	public var curBeat:Int = -9999;
	var ending:Bool = false;
	var dying:Bool = false;
	var winActive:Bool = false;
	var winLeaving:Bool = false;
	public var inCutscene:Bool = false;
	var deferred:Array<Void->Void> = [];
	var winTimer:Float = 0;
	var eventIndex:Int = 0;
	var camEventIndex:Int = 0;

	var keysHeld:Array<Bool> = [false, false, false, false];
	var keysPressed:Array<Bool> = [false, false, false, false];
	var keysReleased:Array<Bool> = [false, false, false, false];

	override public function create():Void
	{
		super.create();

		Note.resetCache();
		StrumNote.resetCache();

		if (FlxG.sound.music != null)
		{
			FlxG.sound.music.onComplete = null;
			FlxG.sound.music.stop();
		}

		persistentUpdate = true;
		persistentDraw = true;
		TransitionSubState.openIn(this);

		loadOptions();
		song = new Song(playlist[playlistIndex], difficulty);
		Conductor.changeBPM(song.bpm);
		Conductor.songPosition = 0;
		songSpeed = FlxMath.roundDecimal(song.speed, 2);
		stepHeight = 0.45 * Conductor.stepCrochet * songSpeed;

		camGame = FlxG.camera;
		camHUD = new FlxCamera();
		camHUD.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(camHUD, false);

		scripts = new ScriptHandler();
		scripts.setupPlayState(this);
		scripts.loadFolder('assets/scripts');
		scripts.loadFolder('assets/songs/' + song.id + '/scripts');
		scripts.loadEvents([for (e in song.events) e.e]);
		callScripts('onCreate');

		var stageName:String = song.chart.stage != null ? song.chart.stage : (song.meta.stage != null ? song.meta.stage : 'default');
		var build = BuildManager.current;
		if (build != null && build.stage != null)
			stageName = build.stage;
		buildStage(stageName);
		buildCamera();
		buildStrums();
		buildHud();
		generateSong();

		callScripts('onCreatePost');

		var skipIntro:Bool = skipCutscenes;
		skipCutscenes = false;
		beginIntro(skipIntro);
	}

	function callScripts(fn:String, ?args:Array<Dynamic>):Bool
		return scripts != null ? scripts.call(fn, args) : false;

	override public function destroy():Void
	{
		if (scripts != null)
		{
			scripts.call('onDestroy');
			scripts.destroy();
			scripts = null;
		}
		super.destroy();
	}

	function buildStage(name:String):Void
	{
		var st:Dynamic = Paths.parseJson(Paths.json('stages/$name'));
		defaultCamZoom = st.zoom != null ? st.zoom : 0.9;

		var objs:Array<Dynamic> = st.objects != null ? st.objects : [];
		var front:Array<Dynamic> = [];
		for (o in objs)
		{
			if (o.front == true)
				front.push(o);
			else
				add(makeStageObject(o));
		}

		var p1:String = song.chart.player1 != null ? song.chart.player1 : 'bf';
		var p2:String = song.chart.player2 != null ? song.chart.player2 : 'dad';
		var gfId:String = 'gf';
		var gdx:Float = 0;
		var gdy:Float = 0;
		var extra:Array<Dynamic> = cast Reflect.field(song.chart, 'chars');
		if (extra != null && extra.length > 0)
		{
			gfId = extra[0].id != null ? extra[0].id : 'gf';
			gdx = extra[0].dx != null ? extra[0].dx : 0;
			gdy = extra[0].dy != null ? extra[0].dy : 0;
		}

		gf = new Character(st.gf[0] + gdx, st.gf[1] + gdy, gfId);
		gf.scrollFactor.set(0.95, 0.95);

		if (BuildManager.current == null || BuildManager.current.gf)
		{
			var pod:FlxSprite = new FlxSprite().loadGraphic(Paths.image('characters/gf/podium'));
			var pj:Dynamic = st.podium;
			var offX:Float = (pj != null && pj.offsetX != null) ? pj.offsetX : 0;
			var offY:Float = (pj != null && pj.offsetY != null) ? pj.offsetY : 0;

			var podX:Float = (pj != null && pj.x != null) ? pj.x : -18;
			var podY:Float = (pj != null && pj.y != null) ? pj.y : 267;
			pod.x = gf.x + podX + offX;
			pod.y = gf.y + podY + offY;
			pod.scrollFactor.set(0.95, 0.95);
			pod.antialiasing = true;
			pod.active = false;
			if (gf.hasLayerPasses())
			{
				gf.visible = false;
				add(new LayerPass(gf, 2));
				add(pod);
				add(gf);
				add(new LayerPass(gf, 1));
			}
			else
			{
				add(pod);
				add(gf);
			}
		}

		dad = new Character(st.dad[0], st.dad[1], p2);
		add(dad);

		bf = new Character(st.bf[0], st.bf[1], p1, true);
		add(bf);

		for (o in front)
			add(makeStageObject(o));
	}

	function makeStageObject(o:Dynamic):FlxSprite
	{
		var s:FlxSprite = new FlxSprite(o.x, o.y).loadGraphic(Paths.image(o.image));
		var sc:Float = o.scale != null ? o.scale : 1;
		if (sc != 1)
		{
			s.setGraphicSize(Std.int(s.width * sc));
			s.updateHitbox();
		}
		var sf:Float = o.scroll != null ? o.scroll : 1;
		s.scrollFactor.set(sf, sf);
		s.antialiasing = true;
		s.active = false;
		return s;
	}

	function buildCamera():Void
	{
		camFollow = new FlxObject(0, 0, 1, 1);
		add(camFollow);
		setCamTarget('dad');

		camGame.follow(camFollow, LOCKON, CAM_LERP);
		camGame.zoom = defaultCamZoom;
		camGame.focusOn(camFollow.getPosition());
	}

	function setCamTarget(who:String):Void
	{
		switch (who)
		{
			case 'bf' | 'boyfriend' | 'player':
				var m = bf.getGraphicMidpoint();
				camFollow.setPosition(m.x - 100, m.y - 100);
				m.put();
			case 'gf':
				var m = gf.getGraphicMidpoint();
				camFollow.setPosition(m.x, m.y);
				m.put();
			default:
				var m = dad.getGraphicMidpoint();
				camFollow.setPosition(m.x + 150, m.y - 100);
				m.put();
		}
	}

	function buildStrums():Void
	{
		strumGroup = new FlxTypedGroup<StrumNote>();
		strumGroup.cameras = [camHUD];
		add(strumGroup);

		for (player in 0...2)
		{
			for (i in 0...4)
			{
				var x:Float = 50 + Note.SWAG_WIDTH * i + (FlxG.width / 2) * player;
				var s:StrumNote = new StrumNote(x, STRUM_Y - 10, i, player == 1);
				s.alpha = 0;
				FlxTween.tween(s, {y: STRUM_Y, alpha: 1}, 1, {ease: FlxEase.circOut, startDelay: 0.5 + (0.2 * i)});
				strumGroup.add(s);
				(player == 1 ? playerStrums : opponentStrums).push(s);
			}
		}

		sustainGroup = new FlxTypedGroup<Note>();
		sustainGroup.cameras = [camHUD];
		add(sustainGroup);

		noteGroup = new FlxTypedGroup<Note>();
		noteGroup.cameras = [camHUD];
		add(noteGroup);
	}

	function buildHud():Void
	{
		healthBarBG = new FlxSprite(0, FlxG.height * 0.9).loadGraphic(Paths.image('hud/healthBar'));
		healthBarBG.screenCenter(X);
		healthBarBG.scrollFactor.set();
		healthBarBG.cameras = [camHUD];
		add(healthBarBG);

		healthBar = new FlxBar(healthBarBG.x + 4, healthBarBG.y + 4, FlxBarFillDirection.RIGHT_TO_LEFT, Std.int(healthBarBG.width - 8),
			Std.int(healthBarBG.height - 8), this, 'health', 0, 2);
		healthBar.scrollFactor.set();

		healthBar.createFilledBar(FlxColor.fromRGB(255, 0, 0), FlxColor.fromRGB(102, 255, 51));
		healthBar.cameras = [camHUD];
		add(healthBar);

		iconP1 = new HealthIcon(PLAYER_ICON);
		iconP1.flipX = true;
		iconP2 = new HealthIcon(dad.icon);
		iconP1.cameras = [camHUD];
		iconP2.cameras = [camHUD];
		add(iconP1);
		add(iconP2);

		if (BuildManager.current != null && !BuildManager.current.healthBar)
			healthBarBG.visible = healthBar.visible = iconP1.visible = iconP2.visible = false;

		comboGroup = new FlxTypedGroup<FlxSprite>();
		comboGroup.cameras = [camHUD];
		add(comboGroup);

		updateIcons(0);
	}

	function generateSong():Void
	{
		var id:String = song.id;

		FlxG.sound.cache(Paths.inst(id));
		vocals = new FlxSound();
		try
		{
			if (Paths.exists(Paths.voices(id)))
				vocals.loadEmbedded(Paths.voices(id));
		}
		catch (e:Dynamic)
		{
			trace('sem vocais: $e');
		}
		FlxG.sound.list.add(vocals);

		for (section in song.chart.notes)
		{
			for (n in section.sectionNotes)
			{
				var time:Float = n[0];
				var raw:Int = Std.int(n[1]);
				var dir:Int = raw % 4;
				var sus:Float = n.length > 2 ? n[2] : 0;

				var gottaHit:Bool = true;
				if (raw > 3 && section.mustHitSection)
					gottaHit = false;
				else if (raw < 4 && !section.mustHitSection)
					gottaHit = false;

				var head:Note = new Note(time, dir, null, false, stepHeight);
				head.mustPress = gottaHit;
				head.sustainLength = sus;
				unspawnNotes.push(head);

				var pieces:Int = Math.floor(sus / Conductor.stepCrochet);
				var prev:Note = head;
				for (i in 0...pieces)
				{
					var piece:Note = new Note(time + Conductor.stepCrochet * i + Conductor.stepCrochet, dir, prev, true, stepHeight, i == pieces - 1);
					piece.mustPress = gottaHit;
					piece.parent = head;
					head.children.push(piece);
					unspawnNotes.push(piece);
					prev = piece;
				}
			}
		}

		unspawnNotes.sort((a, b) -> a.strumTime < b.strumTime ? -1 : (a.strumTime > b.strumTime ? 1 : 0));
	}

	function beginIntro(skip:Bool):Void
	{
		Conductor.songPosition = -Conductor.crochet * 5;

		if (callScripts('onStartCountdown'))
			return;

		runCutscenes(skip || BuildManager.current != null ? [] : cutsceneSteps(false), startCountdown);
	}

	function cutsceneSteps(atEnd:Bool):Array<CutsceneStep>
	{
		var steps:Array<CutsceneStep> = [];
		var first:Bool = playlistIndex == 0;
		var last:Bool = playlistIndex + 1 >= playlist.length;
		var w:Null<WeekData> = currentWeek;

		if (!atEnd)
		{
			if (first && w != null)
				addSteps(steps, w.videoStart, w.dialogueStart);
			addSteps(steps, song.meta.videoStart, song.meta.dialogueStart);
		}
		else
		{
			addSteps(steps, song.meta.videoEnd, song.meta.dialogueEnd);
			if (last && w != null)
				addSteps(steps, w.videoEnd, w.dialogueEnd);
		}
		return steps;
	}

	function addSteps(steps:Array<CutsceneStep>, video:Null<String>, dialogue:Null<String>):Void
	{
		if (video != null && video != '')
			steps.push({kind: 'video', id: video});
		if (dialogue != null && dialogue != '')
			steps.push({kind: 'dialogue', id: dialogue});
	}

	function runCutscenes(steps:Array<CutsceneStep>, done:Void->Void):Void
	{
		if (steps.length == 0)
		{
			done();
			return;
		}
		var s:CutsceneStep = steps.shift();
		var next:Void->Void = function() runCutscenes(steps, done);
		if (s.kind == 'video')
			playVideo(s.id, next);
		else
			startDialogue(s.id, next);
	}

	public function startDialogue(id:String, ?onFinish:Void->Void):Void
	{
		if (!DialogueSubState.available(id))
		{
			trace('dialogo "$id" nao encontrado, pulando');
			if (onFinish != null)
				onFinish();
			return;
		}
		openCutscene(function() return new DialogueSubState(id, function() cutsceneClosed(onFinish)));
	}

	public function playVideo(id:String, ?onFinish:Void->Void):Void
	{
		if (!VideoSubState.available(id))
		{
			trace(VideoSubState.supported() ? 'video "$id" nao encontrado, pulando' : 'build sem hxvlc, pulando o video "$id"');
			if (onFinish != null)
				onFinish();
			return;
		}
		openCutscene(function() return new VideoSubState(id, function() cutsceneClosed(onFinish)));
	}

	function openCutscene(make:Void->FlxSubState):Void
	{
		inCutscene = true;
		deferred.push(function()
		{
			persistentUpdate = false;
			openSubState(make());
		});
	}

	function cutsceneClosed(onFinish:Void->Void):Void
	{
		deferred.push(function()
		{
			inCutscene = false;
			persistentUpdate = true;
			if (onFinish != null)
				onFinish();
		});
	}

	public function startCountdown():Void
	{
		if (countingDown || songStarted)
			return;
		countingDown = true;
		countdownTick = 0;
		Conductor.songPosition = -Conductor.crochet * 5;
	}

	function doCountdownTick(tick:Int):Void
	{
		switch (tick)
		{
			case 0:
				FlxG.sound.play(Paths.sound('playstate/intro3'), 0.6);
			case 1:
				popCountdownSprite('ready');
				FlxG.sound.play(Paths.sound('playstate/intro2'), 0.6);
			case 2:
				popCountdownSprite('set');
				FlxG.sound.play(Paths.sound('playstate/intro1'), 0.6);
			case 3:
				popCountdownSprite('go');
				FlxG.sound.play(Paths.sound('playstate/introGo'), 0.6);
		}
	}

	function popCountdownSprite(name:String):Void
	{
		var s:FlxSprite = new FlxSprite().loadGraphic(Paths.image('hud/$name'));
		s.scrollFactor.set();
		s.screenCenter();
		s.antialiasing = true;
		s.cameras = [camHUD];
		add(s);
		FlxTween.tween(s, {y: s.y + 100, alpha: 0}, Conductor.crochet / 1000, {
			ease: FlxEase.cubeInOut,
			onComplete: function(_)
			{
				remove(s, true);
				s.destroy();
			}
		});
	}

	function startSong():Void
	{
		countingDown = false;
		songStarted = true;

		FlxG.sound.playMusic(Paths.inst(song.id), 1, false);
		FlxG.sound.music.onComplete = endSong;
		vocals.play();
		vocals.volume = 1;
		lastMusicTime = -1;

		callScripts('onSongStart');
	}

	function endSong():Void
	{
		if (ending || dying)
			return;
		ending = true;
		callScripts('onSongEnd');

		FlxG.sound.music.volume = 0;
		FlxG.sound.music.onComplete = null;
		vocals.stop();

		runCutscenes(BuildManager.current != null ? [] : cutsceneSteps(true), finishSong);
	}

	function finishSong():Void
	{
		if (playlistIndex + 1 < playlist.length)
		{
			playlistIndex++;
			TransitionSubState.go(new PlayState());
		}
		else
		{
			playlistIndex = 0;

			var build = BuildManager.current;
			if (build != null)
			{
				TransitionSubState.go(build.menu ? new TitleState() : new PlayState());
				return;
			}

			var weekId:String = currentWeek != null ? currentWeek.id : '';
			if (callScripts('onWeekEnd', [weekId]))
				return;
			exitWeek();
		}
	}

	public function exitWeek():Void
	{
		playlistIndex = 0;
		var next:Null<String> = currentWeek != null ? currentWeek.next : null;
		if (next != null && next != '' && startWeek(next))
			return;
		currentWeek = null;

		if (Week.winScreenEnabled() && showWinScreen())
			return;

		TransitionSubState.go(new TitleState());
	}

	public function showWinScreen():Bool
	{
		if (winActive)
			return true;
		if (!Paths.exists(Paths.xml('hud/win')))
		{
			trace('winScreen: hud/win.xml nao encontrado, pulando a tela de vitoria');
			return false;
		}

		winActive = true;
		winLeaving = false;
		winTimer = 0;

		camHUD.visible = false;

		var camWin:FlxCamera = new FlxCamera();
		camWin.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(camWin, false);

		var win:FlxSprite = new FlxSprite();
		win.frames = FlxAtlasFrames.fromSparrow(Paths.image('hud/win'), Paths.xml('hud/win'));
		win.animation.add('win', [for (i in 0...win.frames.numFrames) i], WIN_FPS, true);
		win.scale.set(WIN_SCALE, WIN_SCALE);
		win.updateHitbox();
		win.screenCenter();
		win.antialiasing = true;
		win.scrollFactor.set();
		win.cameras = [camWin];
		add(win);
		win.animation.play('win');

		if (bf.animation.exists('hey'))
			bf.playAnim('hey', true, true);

		return true;
	}

	function updateWinScreen(elapsed:Float):Void
	{
		winTimer += elapsed;
		if (winLeaving || winTimer < WIN_INPUT_DELAY)
			return;

		var k = FlxG.keys;
		if (k.justPressed.ENTER || k.justPressed.ESCAPE || k.justPressed.SPACE || FlxG.mouse.justPressed
			|| FlxG.touches.justStarted().length > 0 #if android || FlxG.android.justReleased.BACK #end)
		{
			winLeaving = true;
			TransitionSubState.go(new TitleState());
		}
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);

		if (subState == null && deferred.length > 0)
			deferred.shift()();

		if (winActive)
			updateWinScreen(elapsed);

		if (FlxG.keys.justPressed.G && !dying && !ending && !winActive)
			toggleGhostTapping();

		if (FlxG.keys.justPressed.ESCAPE || FlxG.keys.justPressed.ENTER #if android || FlxG.android.justReleased.BACK #end)
		{
			if (!dying && !ending && !winActive && !inCutscene)
			{
				persistentUpdate = false;
				openSubState(new PauseSubState());
				return;
			}
		}

		callScripts('onUpdate', [elapsed]);

		updateSongPosition(elapsed);
		updateSteps();
		updateSection();
		runEvents();
		spawnNotes();
		updateNotes();

		if (songStarted && !dying && !winActive)
		{
			readInput();
			keyShit();
		}

		updateCameraZoom(elapsed);
		updateIcons(elapsed);

		if (health < 0)
			health = 0;
		if (health > 2)
			health = 2;

		if (health <= 0 && !dying && !ending && !winActive
			&& (BuildManager.current == null || BuildManager.current.gameover))
			gameOver();
	}

	function updateSongPosition(elapsed:Float):Void
	{
		if (countingDown)
		{
			Conductor.songPosition += elapsed * 1000;

			while (countdownTick <= 3 && Conductor.songPosition >= -Conductor.crochet * (4 - countdownTick))
			{
				doCountdownTick(countdownTick);
				countdownTick++;
			}

			if (Conductor.songPosition >= 0)
				startSong();
		}
		else if (songStarted && FlxG.sound.music != null && FlxG.sound.music.playing)
		{
			var t:Float = FlxG.sound.music.time;
			if (t != lastMusicTime)
			{
				lastMusicTime = t;
				Conductor.songPosition = t;
			}
			else
				Conductor.songPosition += elapsed * 1000;
		}
	}

	function updateSteps():Void
	{
		var step:Int = Math.floor(Conductor.songPosition / Conductor.stepCrochet);
		if (step == curStep)
			return;
		curStep = step;
		stepHit();

		if (curStep % 4 == 0)
		{
			curBeat = Std.int(Math.floor(curStep / 4));
			beatHit();
		}
	}

	function stepHit():Void
	{
		callScripts('onStepHit', [curStep]);
		if (songStarted && FlxG.sound.music != null && vocals != null && vocals.playing)
		{
			if (Math.abs(vocals.time - FlxG.sound.music.time) > 25)
				vocals.time = FlxG.sound.music.time;
		}
	}

	function beatHit():Void
	{
		callScripts('onBeatHit', [curBeat]);
		iconScale = 1.2;

		if (camZooming && camGame.zoom < 1.35 && curBeat % 4 == 0)
		{
			camGame.zoom += 0.015;
			camHUD.zoom += 0.03;
		}

		if (curBeat % gfSpeed == 0 && !busy(gf))
			gf.dance();
		if (!dad.isSinging() && !busy(dad))
			dad.dance();
		if (!bf.isSinging() && !busy(bf))
			bf.dance();

		if (songStarted && curSection >= 0 && song.chart.notes[curSection].mustHitSection && curBeat % 4 == 3)
			endOfSequence();
	}

	inline function busy(c:Character):Bool
		return c.specialAnim && !c.animFinished();

	function updateSection():Void
	{
		if (!songStarted && !countingDown)
			return;

		var sec:Int = Conductor.songPosition < 0 ? 0 : Math.floor(Conductor.songPosition / (Conductor.stepCrochet * 16));
		if (sec >= song.chart.notes.length)
			sec = song.chart.notes.length - 1;
		if (sec == curSection)
			return;

		curSection = sec;
		sectionHits = 0;
		sectionMisses = 0;
		setCamTarget(song.chart.notes[sec].mustHitSection ? 'bf' : 'dad');
	}

	function runEvents():Void
	{
		var pos:Float = Conductor.songPosition;

		while (eventIndex < song.events.length && song.events[eventIndex].t <= pos)
		{
			var e:EventData = song.events[eventIndex++];
			switch (e.e)
			{
				case 'Play Anim':
					var c:Character = charByRef(e.v1);
					if (c != null && (e.v2 != 'hey' || BuildManager.current == null || BuildManager.current.hey))
						c.playAnim(e.v2, true, true);
				case 'Set GF Speed':
					var v:Null<Int> = Std.parseInt(e.v1);
					gfSpeed = (v == null || v < 1) ? 1 : v;
			}

			if (scripts != null)
				scripts.triggerEvent(e.e, e.v1, e.v2);
		}

		while (camEventIndex < song.camEvents.length && song.camEvents[camEventIndex].t <= pos)
		{
			var c:CamEventData = song.camEvents[camEventIndex++];
			if (c.target != null)
				setCamTarget(c.target);
			if (c.zoom != null)
				defaultCamZoom = c.zoom;
		}
	}

	function charByRef(ref:String):Character
	{
		return switch (ref.toLowerCase())
		{
			case '0' | 'dad' | 'opponent': dad;
			case '1' | 'bf' | 'boyfriend' | 'player': bf;
			case '2' | 'gf' | 'girlfriend': gf;
			default: null;
		}
	}

	function spawnNotes():Void
	{
		var window:Float = (FlxG.height + 250) / (0.45 * songSpeed);
		while (spawnIndex < unspawnNotes.length && unspawnNotes[spawnIndex].strumTime - Conductor.songPosition < window)
		{
			var n:Note = unspawnNotes[spawnIndex++];
			liveNotes.push(n);
			(n.isSustainNote ? sustainGroup : noteGroup).add(n);
		}
	}

	function removeNote(n:Note):Void
	{
		liveNotes.remove(n);
		(n.isSustainNote ? sustainGroup : noteGroup).remove(n, true);
		n.destroy();
	}

	function updateNotes():Void
	{
		var pos:Float = Conductor.songPosition;
		var i:Int = liveNotes.length;
		while (i-- > 0)
		{
			var n:Note = liveNotes[i];
			var strum:StrumNote = (n.mustPress ? playerStrums : opponentStrums)[n.noteData];

			n.y = strum.y + (n.strumTime - pos) * 0.45 * songSpeed + n.noteYOff;
			n.x = strum.x;
			if (n.isSustainNote)
				n.x += (Note.SWAG_WIDTH - n.width) * 0.5;
			n.updateHitState(pos);

			if (!n.mustPress)
			{
				if (pos >= n.strumTime)
				{
					opponentHit(n);
					removeNote(n);
					continue;
				}
				if (n.isSustainNote && pos >= n.strumTime - stepHeight / (0.45 * songSpeed))
					n.clipToStrum(strum.y);
				continue;
			}

			if (n.isSustainNote && (n.wasGoodHit || keysHeld[n.noteData]) && n.sustainActive)
				n.clipToStrum(strum.y);

			if (n.isSustainNote && n.wasGoodHit && pos >= n.strumTime)
			{
				removeNote(n);
				continue;
			}

			if (n.tooLate && !n.wasGoodHit && !n.missHandled)
			{
				n.missHandled = true;
				handleLateNote(n);
			}

			if (n.y < -n.height - 150)
				removeNote(n);
		}
	}

	function handleLateNote(n:Note):Void
	{
		if (!n.isSustainNote)
		{
			n.alpha = 0.3;
			noteMiss(n.noteData, false);
			for (c in n.children)
				c.setInactive();
		}
		else if (n.sustainActive)
		{
			if (n.parent != null)
			{
				if (n.parent.wasGoodHit && missesOn())
					health += HEALTH_DROP;
				for (c in n.parent.children)
					c.setInactive();
			}
			if (missesOn())
				vocals.volume = 0;
		}
	}

	function opponentHit(n:Note):Void
	{
		callScripts('onOpponentNoteHit', [n]);
		camZooming = true;

		if (!n.isEnd)
		{
			dad.playAnim('sing' + Note.DIRS[n.noteData], true);
			dad.holdTimer = 0;
		}

		if (opponentStrumAnims)
		{
			var s:StrumNote = opponentStrums[n.noteData];
			s.playAnim('confirm', true);
			s.resetTimer = 0.15;
		}

		vocals.volume = 1;
	}

	static function loadOptions():Void
	{
		if (optionsLoaded)
			return;
		optionsLoaded = true;
		try
		{
			var sv:FlxSave = new FlxSave();
			if (sv.bind('ludumengine_options'))
				ghostTapping = sv.data.ghostTapping == true;
			sv.close();
		}
		catch (_:Dynamic) {}
	}

	static function saveOptions():Void
	{
		try
		{
			var sv:FlxSave = new FlxSave();
			if (sv.bind('ludumengine_options'))
			{
				sv.data.ghostTapping = ghostTapping;
				sv.flush();
			}
			sv.close();
		}
		catch (_:Dynamic) {}
	}

	function toggleGhostTapping():Void
	{
		ghostTapping = !ghostTapping;
		saveOptions();
	}

	function readInput():Void
	{
		var k = FlxG.keys;
		keysHeld = [k.anyPressed([A, LEFT]), k.anyPressed([S, DOWN]), k.anyPressed([W, UP]), k.anyPressed([D, RIGHT])];
		keysPressed = [k.anyJustPressed([A, LEFT]), k.anyJustPressed([S, DOWN]), k.anyJustPressed([W, UP]), k.anyJustPressed([D, RIGHT])];
		keysReleased = [k.anyJustReleased([A, LEFT]), k.anyJustReleased([S, DOWN]), k.anyJustReleased([W, UP]), k.anyJustReleased([D, RIGHT])];

		for (t in FlxG.touches.list)
		{
			#if (flixel >= "5.9.0")
			var tx:Float = t.gameX;
			#else
			var tx:Float = t.screenX;
			#end
			var lane:Int = Std.int(FlxMath.bound(Math.floor(tx / (FlxG.width / 4)), 0, 3));
			if (t.pressed)
				keysHeld[lane] = true;
			if (t.justPressed)
				keysPressed[lane] = true;
			if (t.justReleased)
				keysReleased[lane] = true;
		}
	}

	function keyShit():Void
	{
		var anyHold:Bool = keysHeld.contains(true);
		var anyPress:Bool = keysPressed.contains(true);

		if (anyHold)
		{
			for (n in liveNotes.copy())
			{
				if (n.isSustainNote && n.mustPress && n.canBeHit && n.sustainActive && !n.wasGoodHit && keysHeld[n.noteData] && n.prevNote.wasGoodHit)
					hitNote(n);
			}
		}

		if (anyPress)
		{
			var possible:Array<Note> = [null, null, null, null];
			var dupes:Array<Note> = [];

			for (n in liveNotes)
			{
				if (n.isSustainNote || !n.mustPress || !n.canBeHit || n.tooLate || n.wasGoodHit)
					continue;
				var cur:Note = possible[n.noteData];
				if (cur == null)
					possible[n.noteData] = n;
				else if (Math.abs(n.strumTime - cur.strumTime) < 10)
					dupes.push(n);
				else if (n.strumTime < cur.strumTime)
					possible[n.noteData] = n;
			}

			for (d in dupes)
				removeNote(d);

			for (dir in 0...4)
			{
				if (!keysPressed[dir])
					continue;

				if (possible[dir] != null)
					hitNote(possible[dir]);
				else if (!ghostTapping)
					noteMiss(dir, true);
			}
		}

		if (bf.holdTimer > Conductor.stepCrochet * 4 * 0.001 && !anyHold && bf.isSinging() && !bf.curAnimName().endsWith('miss'))
			bf.dance();

		for (s in playerStrums)
		{
			var name:String = s.animName;
			if (keysHeld[s.ID] && name != 'confirm' && name != 'pressed')
				s.playAnim('pressed');
			if (!keysHeld[s.ID])
				s.playAnim('static');
		}
	}

	function hitNote(n:Note):Void
	{
		callScripts('onNoteHit', [n]);
		var diff:Float = n.strumTime - Conductor.songPosition;

		if (!n.isSustainNote)
		{
			var rating:String = Conductor.judge(diff);
			switch (rating)
			{
				case 'sick':
					health += HEALTH_SICK;
					combo++;
				case 'good':
					health += HEALTH_GOOD;
					combo++;
				case 'bad':
					health += HEALTH_BAD;
					combo++;
				default:
					health += HEALTH_SHIT;
					combo = 0;
			}
			sectionHits++;
		}
		else
			health += HEALTH_HOLD;

		n.wasGoodHit = true;

		bf.playAnim('sing' + Note.DIRS[n.noteData], true);
		bf.holdTimer = 0;
		playerStrums[n.noteData].playAnim('confirm', true);
		vocals.volume = 1;

		if (!n.isSustainNote)
			removeNote(n);
	}

	inline function missesOn():Bool
		return BuildManager.current == null || BuildManager.current.misses;

	function noteMiss(dir:Int, ghost:Bool):Void
	{
		if (!missesOn())
			return;
		callScripts('onNoteMiss', [dir, ghost]);
		health += ghost ? HEALTH_GHOST : HEALTH_MISS;

		if (combo > 5)
			gf.playAnim('sad', true, true);
		combo = 0;
		sectionMisses++;

		FlxG.sound.play(Paths.sound('playstate/missnote' + FlxG.random.int(1, 3)), FlxG.random.float(0.1, 0.2));
		bf.playAnim('sing' + Note.DIRS[dir] + 'miss', true);
		vocals.volume = 0;
	}

	function endOfSequence():Void
	{
		if (combo <= 0 || sectionHits == 0)
			return;

		if (sectionMisses == 0 && (BuildManager.current == null || BuildManager.current.hey))
			bf.playAnim('hey', true, true);
		vocals.volume = 1;

		showCombo();
	}

	function showCombo():Void
	{
		if (BuildManager.current != null && BuildManager.current.comboStyle == 'text')
		{
			var t:flixel.text.FlxText = new flixel.text.FlxText(FlxG.width * 0.75, FlxG.height / 2, 0, Std.string(combo), 48);
			t.scrollFactor.set();
			comboGroup.add(t);
			FlxTween.tween(t, {alpha: 0}, 0.2, {startDelay: Conductor.crochet / 1000, onComplete: function(_) killCombo(t)});
			return;
		}

		var rating:String = 'shit';
		if (combo > 60)
			rating = 'sick';
		else if (combo > 12)
			rating = 'good';
		else if (combo > 4)
			rating = 'bad';

		var baseX:Float = FlxG.width * 0.75;
		var crochet:Float = Conductor.crochet / 1000;

		var r:FlxSprite = new FlxSprite().loadGraphic(Paths.image('hud/combo/$rating'));
		r.screenCenter();
		r.x = baseX - 40;
		r.y -= 60;
		r.acceleration.y = 550;
		r.velocity.y -= FlxG.random.int(140, 175);
		r.velocity.x -= FlxG.random.int(0, 10);
		r.setGraphicSize(Std.int(r.width * 0.7));
		r.updateHitbox();

		var c:FlxSprite = new FlxSprite().loadGraphic(Paths.image('hud/combo/combo'));
		c.screenCenter();
		c.x = baseX;
		c.acceleration.y = 600;
		c.velocity.y -= 150;
		c.velocity.x += FlxG.random.int(1, 10);
		c.setGraphicSize(Std.int(c.width * 0.7));
		c.updateHitbox();

		for (s in [c, r])
		{
			s.antialiasing = true;
			s.scrollFactor.set();
			comboGroup.add(s);
			FlxTween.tween(s, {alpha: 0}, 0.2, {startDelay: crochet, onComplete: function(_) killCombo(s)});
		}

		var shown:Int = combo % 1000;
		var digits:Array<Int> = [Math.floor(shown / 100), Math.floor((shown % 100) / 10), shown % 10];
		for (i in 0...3)
		{
			var num:FlxSprite = new FlxSprite().loadGraphic(Paths.image('hud/num/num' + digits[i]));
			num.screenCenter();
			num.x = baseX + (43 * i) - 90;
			num.y += 80;
			num.antialiasing = true;
			num.scrollFactor.set();
			num.setGraphicSize(Std.int(num.width * 0.5));
			num.updateHitbox();
			num.acceleration.y = FlxG.random.int(200, 300);
			num.velocity.y -= FlxG.random.int(140, 160);
			num.velocity.x = FlxG.random.float(-5, 5);
			comboGroup.add(num);
			FlxTween.tween(num, {alpha: 0}, 0.2, {startDelay: crochet * 2, onComplete: function(_) killCombo(num)});
		}
	}

	function killCombo(s:FlxSprite):Void
	{
		comboGroup.remove(s, true);
		s.destroy();
	}

	inline function decay(target:Float, cur:Float, rate:Float, elapsed:Float):Float
		return target + (cur - target) * Math.pow(rate, elapsed * 60);

	function updateCameraZoom(elapsed:Float):Void
	{
		if (!camZooming)
			return;
		camGame.zoom = decay(defaultCamZoom, camGame.zoom, 0.95, elapsed);
		camHUD.zoom = decay(1, camHUD.zoom, 0.95, elapsed);
	}

	function updateIcons(elapsed:Float):Void
	{
		iconScale = decay(1, iconScale, 0.85, elapsed);
		iconP1.setScaleBounce(iconScale);
		iconP2.setScaleBounce(iconScale);

		var pct:Float = FlxMath.bound(health / 2 * 100, 0, 100);
		var edge:Float = healthBar.x + healthBar.width * (FlxMath.remapToRange(pct, 0, 100, 100, 0) * 0.01);

		iconP1.x = edge - 26;
		iconP2.x = edge - (iconP2.width - 26);
		iconP1.y = healthBar.y - iconP1.height * 0.5;
		iconP2.y = healthBar.y - iconP2.height * 0.5;

		iconP1.setLosing(pct < 20);
		iconP2.setLosing(pct > 80);
	}

	override function openSubState(subState:FlxSubState):Void
	{
		if (subState is PauseSubState && FlxG.sound.music != null)
		{
			FlxG.sound.music.pause();
			vocals.pause();
		}
		super.openSubState(subState);
	}

	override function closeSubState():Void
	{
		super.closeSubState();
		persistentUpdate = true;
		if (!dying && !ending && !inCutscene && songStarted && FlxG.sound.music != null)
		{
			FlxG.sound.music.resume();
			vocals.resume();
			lastMusicTime = -1;
		}
	}

	function gameOver():Void
	{
		dying = true;
		persistentUpdate = false;

		if (FlxG.sound.music != null)
			FlxG.sound.music.stop();
		vocals.stop();

		bf.visible = false;
		camHUD.visible = false;
		openSubState(new GameOverSubState(bf.x, bf.y, defaultCamZoom));
	}
}