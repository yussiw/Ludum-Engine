package substates;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxSubState;
import flixel.text.FlxText;
import flixel.text.FlxText.FlxTextAlign;
import flixel.util.FlxColor;
import play.BuildManager;
import util.Pointer;

class BuildsMenuSubState extends FlxSubState
{
	static inline var TOP:Float = 150;
	static inline var ROW:Float = 56;
	static inline var VISIBLE:Int = 10;

	var builds:Array<String>;
	var items:Array<FlxText> = [];
	var cur:Int = 0;
	var bar:FlxSprite;
	var icons:Array<FlxSprite> = [];
	var pressing:Bool = false;
	var px:Float = 0;
	var py:Float = 0;

	override public function create():Void
	{
		super.create();
		var bg:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0xF2101014);
		add(bg);
		bar = new FlxSprite(440, TOP).makeGraphic(400, 48, FlxColor.WHITE);
		add(bar);
		addText(32, 32, 200, '<', 32, LEFT);
		addText(0, 56, FlxG.width, 'builds', 40, CENTER);

		builds = BuildManager.list();
		for (name in builds)
		{
			items.push(addText(440, 0, 400, name, 28, CENTER));
			var icon:FlxSprite = new FlxSprite(452, 0).loadGraphic(BuildManager.icon(name));
			icon.setGraphicSize(32, 32);
			icon.updateHitbox();
			add(icon);
			icons.push(icon);
		}
		refresh();
	}

	function addText(x:Float, y:Float, width:Float, text:String, size:Int, align:FlxTextAlign):FlxText
	{
		var t:FlxText = new FlxText(x, y, width, text, size);
		t.setFormat(Paths.font('ui'), size, FlxColor.WHITE, align);
		t.antialiasing = true;
		add(t);
		return t;
	}

	function refresh():Void
	{
		var first:Int = cur < VISIBLE ? 0 : cur - VISIBLE + 1;
		bar.visible = items.length > 0;
		bar.y = TOP + (cur - first) * ROW - 4;
		for (i in 0...items.length)
		{
			items[i].y = TOP + (i - first) * ROW;
			icons[i].y = items[i].y + 4;
			items[i].visible = i >= first && i < first + VISIBLE;
			icons[i].visible = items[i].visible;
			items[i].color = i == cur ? 0xFF101014 : FlxColor.WHITE;
		}
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		var k = FlxG.keys.justPressed;
		if (k.ESCAPE || k.BACKSPACE #if android || FlxG.android.justReleased.BACK #end)
		{
			close();
			return;
		}
		if (builds.length > 0)
		{
			if (k.UP || k.W || k.DOWN || k.S)
			{
				cur = (cur + (k.UP || k.W ? builds.length - 1 : 1)) % builds.length;
				refresh();
			}
			if (k.ENTER)
			{
				BuildManager.start(builds[cur]);
				return;
			}
		}
		if (Pointer.read())
		{
			pressing = true;
			px = Pointer.x;
			py = Pointer.y;
		}
		else if (pressing)
		{
			pressing = false;
			if (px < 300 && py < 100)
			{
				close();
				return;
			}
			for (i in 0...items.length)
				if (items[i].visible && py >= items[i].y && py < items[i].y + ROW)
				{
					BuildManager.start(builds[i]);
					return;
				}
		}
	}
}
