package substates;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxSubState;
import flixel.math.FlxMath;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import util.Pointer;
import Paths.ModInfo;

typedef ModEntry =
{
	var id:Null<String>;
	var name:String;
	var desc:String;
}

/**
 * Menu rapido de mods (abre com M no PC, ou deslizando o dedo da direita pra esquerda no celular).
 * So um mod fica escolhido por vez. Cima/baixo + ENTER, ou toque no mod. ESC / M / voltar fecha.
 */
class ModsMenuSubState extends FlxSubState
{
	static inline var ROW_H:Float = 84;
	static inline var LIST_TOP:Float = 130;
	static inline var LIST_BOTTOM:Float = 660;
	static inline var TAP_MAX:Float = 14;

	var entries:Array<ModEntry> = [];
	var names:Array<FlxText> = [];
	var descs:Array<FlxText> = [];
	var cur:Int = 0;
	var activeIndex:Int = 0;
	var scroll:Float = 0;
	var maxScroll:Float = 0;

	var pressing:Bool = false;
	var dragged:Bool = false;
	var startX:Float = 0;
	var startY:Float = 0;
	var lastY:Float = 0;
	var closing:Bool = false;

	override public function create():Void
	{
		super.create();

		var bg:FlxSprite = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		bg.scale.set(FlxG.width, FlxG.height);
		bg.updateHitbox();
		bg.alpha = 0.9;
		bg.scrollFactor.set();
		add(bg);

		var title:FlxText = new FlxText(0, 22, FlxG.width, 'MODS', 48);
		title.alignment = CENTER;
		title.scrollFactor.set();
		add(title);

		var back:FlxText = new FlxText(24, 34, 260, '< VOLTAR', 28);
		back.scrollFactor.set();
		add(back);

		var hint:FlxText = new FlxText(0, 84, FlxG.width, 'So um mod por vez  -  cima/baixo + ENTER ou toque pra escolher', 20);
		hint.alignment = CENTER;
		hint.color = 0xFFAAAAAA;
		hint.scrollFactor.set();
		add(hint);

		entries.push({id: null, name: 'Jogo base (sem mod)', desc: 'So o jogo original'});
		var active:Null<ModInfo> = Paths.activeMod();
		for (m in Paths.mods)
			entries.push({id: m.id, name: m.name, desc: m.description});
		for (i in 0...entries.length)
		{
			if (active != null && entries[i].id == active.id)
				activeIndex = i;
		}
		cur = activeIndex;

		for (e in entries)
		{
			var n:FlxText = new FlxText(70, 0, FlxG.width - 140, e.name, 32);
			n.scrollFactor.set();
			var d:FlxText = new FlxText(70, 0, FlxG.width - 140, e.desc, 20);
			d.color = 0xFF999999;
			d.scrollFactor.set();
			add(n);
			add(d);
			names.push(n);
			descs.push(d);
		}

		if (Paths.mods.length == 0)
		{
			var none:FlxText = new FlxText(70, LIST_TOP + ROW_H * 1.2, FlxG.width - 140, 'Nenhum mod encontrado. Coloque a pasta do mod em:\n' + (Paths.modsRoot != null ? Paths.modsRoot : '(pasta de mods indisponivel)'), 20);
			none.color = 0xFFAAAAAA;
			none.scrollFactor.set();
			add(none);
		}

		maxScroll = Math.max(0, entries.length * ROW_H - (LIST_BOTTOM - LIST_TOP));
		ensureVisible();
		layout();
	}

	function layout():Void
	{
		for (i in 0...entries.length)
		{
			var y:Float = LIST_TOP + i * ROW_H - scroll;
			names[i].y = y;
			descs[i].y = y + 42;
			var show:Bool = y >= LIST_TOP - 8 && y <= LIST_BOTTOM - 40;
			names[i].visible = show;
			descs[i].visible = show;

			names[i].text = (i == activeIndex ? '* ' : '   ') + entries[i].name;
			names[i].color = i == cur ? FlxColor.YELLOW : FlxColor.WHITE;
		}
	}

	function ensureVisible():Void
	{
		var top:Float = cur * ROW_H;
		if (top < scroll)
			scroll = top;
		else if (top + ROW_H > scroll + (LIST_BOTTOM - LIST_TOP))
			scroll = top + ROW_H - (LIST_BOTTOM - LIST_TOP);
		scroll = FlxMath.bound(scroll, 0, maxScroll);
	}

	function move(d:Int):Void
	{
		cur = (cur + d + entries.length) % entries.length;
		ensureVisible();
		layout();
	}

	function choose(i:Int):Void
	{
		if (i < 0 || i >= entries.length)
			return;
		closing = true;
		if (i == activeIndex)
		{
			close();
			return;
		}
		Paths.selectMod(entries[i].id);
		// recarrega o titulo com os assets do mod escolhido
		FlxG.resetState();
	}

	function tap(x:Float, y:Float):Void
	{
		if (x < 300 && y < 100)
		{
			closing = true;
			close();
			return;
		}
		if (y >= LIST_TOP && y < LIST_BOTTOM)
		{
			var idx:Int = Math.floor((y - LIST_TOP + scroll) / ROW_H);
			if (idx >= 0 && idx < entries.length)
			{
				cur = idx;
				layout();
				choose(idx);
			}
		}
	}

	override public function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (closing)
			return;

		if (FlxG.keys.justPressed.ESCAPE || FlxG.keys.justPressed.M || FlxG.keys.justPressed.BACKSPACE #if android || FlxG.android.justReleased.BACK #end)
		{
			closing = true;
			close();
			return;
		}
		if (FlxG.keys.justPressed.UP || FlxG.keys.justPressed.W)
			move(-1);
		if (FlxG.keys.justPressed.DOWN || FlxG.keys.justPressed.S)
			move(1);
		if (FlxG.keys.justPressed.ENTER)
		{
			choose(cur);
			return;
		}

		// toque/mouse: arrastar rola a lista, toque curto escolhe
		if (Pointer.read())
		{
			if (!pressing)
			{
				pressing = true;
				dragged = false;
				startX = Pointer.x;
				startY = Pointer.y;
				lastY = Pointer.y;
			}
			else
			{
				if (dragged || Math.abs(Pointer.y - startY) > TAP_MAX)
				{
					dragged = true;
					scroll = FlxMath.bound(scroll - (Pointer.y - lastY), 0, maxScroll);
					layout();
				}
				lastY = Pointer.y;
			}
		}
		else if (pressing)
		{
			pressing = false;
			if (!dragged)
				tap(startX, startY);
		}
	}
}
