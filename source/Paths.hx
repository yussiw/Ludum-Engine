package;

import flixel.FlxG;
import flixel.system.frontEnds.AssetFrontEnd.FlxAssetType;
#if sys
import haxe.io.Path;
import openfl.display.BitmapData;
import openfl.media.Sound;
import openfl.text.Font;
import sys.FileSystem;
import sys.io.File;
#end
#if android
import lime.system.JNI;
#end

using StringTools;

typedef ModInfo =
{
	var id:String;
	var name:String;
	var description:String;
	var enabled:Bool;
}

/**
 * Caminhos dos assets + suporte a mods.
 *
 * MODS (Windows e Android)
 *  - Windows: pasta `mods/` ao lado do executavel.
 *  - Android: `/storage/emulated/0/.ludumDare47/mods/` (raiz do celular, fora de Android/data).
 *  - Cada mod e uma pasta `mods/<meumod>/` com a MESMA estrutura de `assets/`:
 *      images/, sounds/, music/, fonts/, data/characters, data/stages, songs/<musica>/...
 *    Um arquivo do mod com o mesmo caminho de um asset do jogo substitui o original;
 *    o que o mod nao tiver continua vindo do jogo.
 *  - `mods/<meumod>/pack.json` (opcional): {"name": "...", "description": "..."}.
 *  - `mods/modsList.txt` (criado sozinho): uma linha `<pasta>|1` por mod; 1 liga, 0 desliga.
 *    Quanto mais pra cima, maior a prioridade.
 *
 * Como funciona: `initMods()` troca as funcoes de `FlxG.assets` (o gancho oficial do Flixel
 * pra mods), entao QUALQUER carregamento por caminho `assets/...` (imagens, sons, json, xml,
 * atlas do flixel-animate...) olha os mods primeiro. Nao precisa mudar o resto do codigo.
 */
class Paths
{
	/** Pasta de mods no Android (raiz do armazenamento interno). */
	public static inline var ANDROID_MODS_DIR:String = '/storage/emulated/0/.ludumDare47/mods';

	/** Mods encontrados, na ordem de prioridade (primeiro = mais prioridade). */
	public static var mods:Array<ModInfo> = [];

	/** true depois de trocar de mod: o proximo TitleState limpa o cache de imagens antes de carregar. */
	public static var needsCacheClear:Bool = false;

	/** Pasta de mods em uso (null se nao deu pra criar/acessar). */
	public static var modsRoot(default, null):String = null;

	#if sys
	static var hooked:Bool = false;
	static var lookup:Map<String, String> = new Map();
	static var soundCache:Map<String, Sound> = new Map();
	static var modFileIds:Array<String> = [];
	#end

	public static inline function image(key:String):String
		return 'assets/images/$key.png';

	public static inline function xml(key:String):String
		return 'assets/images/$key.xml';

	public static inline function music(key:String):String
		return 'assets/music/$key.ogg';

	public static inline function sound(key:String):String
		return 'assets/sounds/$key.ogg';

	public static inline function font(key:String):String
		return 'assets/fonts/$key.ttf';

	public static inline function data(key:String):String
		return 'assets/data/$key';

	public static inline function json(key:String):String
		return 'assets/data/$key.json';

	public static inline function inst(song:String):String
		return 'assets/songs/$song/audio/Inst.ogg';

	public static inline function voices(song:String):String
		return 'assets/songs/$song/audio/Voices.ogg';

	public static inline function songFile(song:String, file:String):String
		return 'assets/songs/$song/$file';

	public static inline function chart(song:String, difficulty:String):String
		return 'assets/songs/$song/charts/$difficulty.json';

	/**
	 * Lista os arquivos de uma pasta (ex.: "assets/songs/bopeebo/scripts") com a extensao dada (ex.: ".hx"),
	 * juntando o jogo e TODOS os mods ligados. Devolve ids "assets/..." (leia com Paths.text).
	 * Se o mesmo arquivo existir no jogo e num mod, vale o do mod (e aparece so uma vez).
	 */
	public static function listFiles(dir:String, ext:String):Array<String>
	{
		var out:Array<String> = [];
		var rel:String = dir.startsWith('assets/') ? dir.substr(7) : dir;
		if (rel.endsWith('/'))
			rel = rel.substr(0, rel.length - 1);
		var prefix:String = 'assets/' + rel + '/';

		#if sys
		if (modsRoot != null && rel.indexOf('..') < 0)
		{
			for (m in mods)
			{
				if (!m.enabled)
					continue;
				var d:String = modsRoot + '/' + m.id + '/' + rel;
				try
				{
					if (!FileSystem.exists(d) || !FileSystem.isDirectory(d))
						continue;
					var names:Array<String> = FileSystem.readDirectory(d);
					names.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
					for (n in names)
					{
						if (n.endsWith(ext) && !FileSystem.isDirectory(d + '/' + n) && out.indexOf(prefix + n) < 0)
							out.push(prefix + n);
					}
				}
				catch (e:Dynamic) {}
			}
		}
		#end

		var base:Array<String> = [];
		for (id in openfl.utils.Assets.list())
		{
			if (id.startsWith(prefix) && id.endsWith(ext) && id.indexOf('/', prefix.length) < 0)
				base.push(id);
		}
		base.sort(function(a, b) return a < b ? -1 : (a > b ? 1 : 0));
		for (id in base)
		{
			if (out.indexOf(id) < 0)
				out.push(id);
		}
		return out;
	}


	/** Existe no jogo ou em algum mod ligado. */
	public static function exists(path:String):Bool
		return FlxG.assets.exists(path);

	/** Le um arquivo de texto (jogo ou mod) removendo o BOM, se tiver. */
	public static function text(path:String):String
	{
		if (!FlxG.assets.exists(path))
			return null;
		return stripBom(FlxG.assets.getTextUnsafe(path));
	}

	public static function parseJson(path:String):Dynamic
	{
		var t:String = text(path);
		return t == null ? null : haxe.Json.parse(t);
	}

	static function stripBom(t:String):String
	{
		if (t != null && t.length > 0 && t.charCodeAt(0) == 0xFEFF)
			return t.substr(1);
		return t;
	}

	// ------------------------------------------------------------------ mods

	/** Chame uma vez antes de carregar qualquer asset (o TitleState faz isso). */
	public static function initMods():Void
	{
		#if sys
		if (hooked)
			return;
		hooked = true;

		installHooks();
		#if android
		requestStorageAccess();
		#end
		reloadMods();

		// voltando das configuracoes (permissao) ou com mods novos na pasta: reescaneia
		FlxG.signals.focusGained.add(function() reloadMods());
		#end
	}

	/** Reescaneia a pasta de mods. Nao descarrega imagens que ja estao em uso. */
	public static function reloadMods():Void
	{
		#if sys
		lookup.clear();
		soundCache.clear();
		mods = [];
		modFileIds = [];

		modsRoot = resolveRoot();
		if (modsRoot == null)
			return;

		try
		{
			var saved:Array<{id:String, enabled:Bool}> = [];
			var listPath:String = modsRoot + '/modsList.txt';
			if (FileSystem.exists(listPath))
			{
				for (raw in File.getContent(listPath).split('\n'))
				{
					var line:String = raw.trim();
					if (line == '')
						continue;
					var parts:Array<String> = line.split('|');
					saved.push({id: parts[0].trim(), enabled: parts.length < 2 || parts[1].trim() != '0'});
				}
			}

			var found:Array<String> = [];
			for (n in FileSystem.readDirectory(modsRoot))
			{
				if (n.startsWith('.'))
					continue;
				if (FileSystem.isDirectory(modsRoot + '/' + n))
					found.push(n);
			}
			found.sort(function(a, b) return Reflect.compare(a.toLowerCase(), b.toLowerCase()));

			var done:Map<String, Bool> = new Map();
			for (s in saved)
			{
				if (found.indexOf(s.id) < 0 || done.exists(s.id))
					continue;
				done.set(s.id, true);
				mods.push(readModInfo(s.id, s.enabled));
			}
			for (f in found)
			{
				// mod novo na pasta nao vira ativo sozinho: a pessoa escolhe no menu de mods
				if (!done.exists(f))
					mods.push(readModInfo(f, false));
			}

			// so UM mod ativo por vez (o primeiro marcado vale)
			var hasActive:Bool = false;
			for (m in mods)
			{
				if (!m.enabled)
					continue;
				if (hasActive)
					m.enabled = false;
				hasActive = true;
			}

			for (m in mods)
			{
				if (m.enabled)
					collectFiles(modsRoot + '/' + m.id, '', modFileIds);
			}
		}
		catch (e:Dynamic)
		{
			trace('mods: erro ao ler $modsRoot ($e)');
		}

		saveModList();
		#end
	}

	/** Liga/desliga um mod e salva em modsList.txt. */
	public static function setModEnabled(id:String, enabled:Bool):Void
	{
		if (enabled)
			selectMod(id);
		else if (activeMod() != null && activeMod().id == id)
			selectMod(null);
	}

	/** O mod ativo (so um por vez), ou null se estiver usando so o jogo base. */
	public static function activeMod():Null<ModInfo>
	{
		for (m in mods)
		{
			if (m.enabled)
				return m;
		}
		return null;
	}

	/** Escolhe o mod ativo (null = jogo base). Salva na modsList.txt. */
	public static function selectMod(id:Null<String>):Void
	{
		#if sys
		for (m in mods)
			m.enabled = (id != null && m.id == id);
		applyModChanges();
		soundCache.clear();
		needsCacheClear = true;
		#end
	}

	/** Move um mod na lista (-1 = sobe prioridade, 1 = desce) e salva. */
	public static function moveMod(id:String, delta:Int):Void
	{
		for (i in 0...mods.length)
		{
			if (mods[i].id != id)
				continue;
			var j:Int = i + delta;
			if (j < 0 || j >= mods.length)
				return;
			var tmp:ModInfo = mods[i];
			mods[i] = mods[j];
			mods[j] = tmp;
			applyModChanges();
			return;
		}
	}

	static function applyModChanges():Void
	{
		#if sys
		saveModList();
		lookup.clear();
		modFileIds = [];
		for (m in mods)
		{
			if (m.enabled)
				collectFiles(modsRoot + '/' + m.id, '', modFileIds);
		}
		#end
	}

	#if sys
	static function saveModList():Void
	{
		if (modsRoot == null)
			return;
		try
		{
			var lines:Array<String> = [for (m in mods) m.id + '|' + (m.enabled ? '1' : '0')];
			File.saveContent(modsRoot + '/modsList.txt', lines.join('\n') + '\n');
		}
		catch (e:Dynamic) {}
	}

	static function readModInfo(id:String, enabled:Bool):ModInfo
	{
		var info:ModInfo = {id: id, name: id, description: '', enabled: enabled};
		var p:String = modsRoot + '/' + id + '/pack.json';
		try
		{
			if (FileSystem.exists(p))
			{
				var d:Dynamic = haxe.Json.parse(stripBom(File.getContent(p)));
				if (d.name != null)
					info.name = Std.string(d.name);
				if (d.description != null)
					info.description = Std.string(d.description);
			}
		}
		catch (e:Dynamic) {}
		return info;
	}

	static function collectFiles(dir:String, prefix:String, out:Array<String>):Void
	{
		for (n in FileSystem.readDirectory(dir))
		{
			var full:String = dir + '/' + n;
			if (FileSystem.isDirectory(full))
				collectFiles(full, prefix + n + '/', out);
			else if (prefix != '' || n != 'pack.json')
				out.push('assets/' + prefix + n);
		}
	}

	static function resolveRoot():Null<String>
	{
		var root:String;
		#if android
		root = ANDROID_MODS_DIR;
		#else
		root = Path.join([Path.directory(Sys.programPath()), 'mods']);
		#end
		return mkdirs(root) ? root : null;
	}

	static function mkdirs(dir:String):Bool
	{
		try
		{
			if (FileSystem.exists(dir))
				return FileSystem.isDirectory(dir);
			var parent:String = Path.directory(dir);
			if (parent != '' && parent != dir && !FileSystem.exists(parent) && !mkdirs(parent))
				return false;
			FileSystem.createDirectory(dir);
			return FileSystem.exists(dir);
		}
		catch (e:Dynamic)
			return false;
	}

	/** Caminho no disco do arquivo do mod que substitui `id` ("assets/..."), ou null. */
	static function modFile(id:String):Null<String>
	{
		if (modsRoot == null || mods.length == 0 || id == null || !id.startsWith('assets/'))
			return null;

		var cached:String = lookup.get(id);
		if (cached != null)
			return cached == '' ? null : cached;

		var found:String = '';
		var rel:String = id.substr(7);
		if (rel.indexOf('..') < 0)
		{
			for (m in mods)
			{
				if (!m.enabled)
					continue;
				var p:String = modsRoot + '/' + m.id + '/' + rel;
				if (FileSystem.exists(p) && !FileSystem.isDirectory(p))
				{
					found = p;
					break;
				}
			}
		}
		lookup.set(id, found);
		return found == '' ? null : found;
	}

	static function loadModAsset(p:String, type:FlxAssetType):Null<Any>
	{
		try
		{
			switch (type)
			{
				case IMAGE:
					return BitmapData.fromFile(p);
				case SOUND:
					var s:Sound = soundCache.get(p);
					if (s == null)
					{
						s = Sound.fromFile(p);
						if (s != null)
							soundCache.set(p, s);
					}
					return s;
				case FONT:
					return Font.fromFile(p);
				case TEXT:
					return stripBom(File.getContent(p));
				case BINARY:
					return File.getBytes(p);
				default:
					return null;
			}
		}
		catch (e:Dynamic)
		{
			trace('mods: falha ao ler $p ($e)');
		}
		return null;
	}

	static function matchesType(id:String, type:Null<FlxAssetType>):Bool
	{
		if (type == null)
			return true;
		var ext:String = Path.extension(id).toLowerCase();
		return switch (type)
		{
			case IMAGE: ext == 'png' || ext == 'jpg' || ext == 'jpeg' || ext == 'gif' || ext == 'bmp';
			case SOUND: ext == 'ogg' || ext == 'wav' || ext == 'mp3';
			case FONT: ext == 'ttf' || ext == 'otf';
			case TEXT: ext == 'json' || ext == 'xml' || ext == 'txt' || ext == 'csv' || ext == 'lua' || ext == 'hx';
			default: true;
		}
	}

	static function installHooks():Void
	{
		var a = FlxG.assets;
		var origGet = a.getAssetUnsafe;
		var origExists = a.exists;
		var origList = a.list;

		a.getAssetUnsafe = function(id:String, type:FlxAssetType, useCache:Bool = true):Null<Any>
		{
			var p:String = modFile(id);
			if (p != null)
			{
				var r:Null<Any> = loadModAsset(p, type);
				if (r != null)
					return r;
			}
			return origGet(id, type, useCache);
		};

		a.exists = function(id:String, ?type:FlxAssetType):Bool
		{
			return modFile(id) != null || origExists(id, type);
		};

		a.list = function(?type:FlxAssetType):Array<String>
		{
			var l:Array<String> = origList(type).copy();
			var seen:Map<String, Bool> = new Map();
			for (i in l)
				seen.set(i, true);
			for (i in modFileIds)
			{
				if (!seen.exists(i) && matchesType(i, type))
					l.push(i);
			}
			return l;
		};
	}
	#end

	#if android
	/** Pede "acesso a todos os arquivos" (Android 11+) ou armazenamento (Android 8 a 10). */
	static function requestStorageAccess():Void
	{
		try
		{
			var has:Dynamic = JNI.createStaticMethod('com/yussiw/ludumengine/StoragePermission', 'hasAccess', '()Z');
			if (!has())
			{
				var ask:Dynamic = JNI.createStaticMethod('com/yussiw/ludumengine/StoragePermission', 'request', '()V');
				ask();
			}
		}
		catch (e:Dynamic)
		{
			trace('mods: nao consegui pedir permissao de arquivos ($e)');
		}
	}
	#end
}
