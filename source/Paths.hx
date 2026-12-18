package;

import animate.FlxAnimateAssets;
import animate.FlxAnimateFrames;
import flixel.FlxG;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;
import haxe.Json;
import openfl.Assets;
import openfl.display.BitmapData;
import openfl.media.Sound;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

class Paths
{
    static var root:String = null;
    static var active:String = "";
    static var addons:Array<String> = [];
    public static var externalReady:Bool = false;
    static var permissionAsked:Bool = false;
    static var diagnosticsText:String = "";
    static var sparrowCache:Map<String, FlxAtlasFrames> = new Map();
    static var animateCache:Map<String, FlxAnimateFrames> = new Map();
    static var animateHooked:Bool = false;

    public static function init():Void
    {
        #if sys
        diagnosticsText = "";
        #if android
        requestStoragePermission();
        #end
        root = findWritableRoot();
        #if android
        externalReady = root != null && root.indexOf(".ludumDare47") >= 0;
        #else
        externalReady = root != null;
        #end
        mkdirs(root + "mods/");
        mkdirs(root + "addons/");
        addons = listFolders(root + "addons/");
        var saved:String = FlxG.save.data.mod;
        active = saved != null && saved != "" && FileSystem.exists(root + "mods/" + saved)
            && FileSystem.isDirectory(root + "mods/" + saved) ? saved : "";
        trace('[Paths] root=$root mod=$active addons=$addons\n$diagnosticsText');
        #end
    }

    #if android
    static function requestStoragePermission():Void
    {
        if (permissionAsked) return;
        permissionAsked = true;
        try {
            var sdk = extension.androidtools.os.Build.VERSION.SDK_INT;
            if (sdk >= 33)
                extension.androidtools.Permissions.requestPermissions(['READ_MEDIA_IMAGES', 'READ_MEDIA_VIDEO', 'READ_MEDIA_AUDIO']);
            else
                extension.androidtools.Permissions.requestPermissions(['READ_EXTERNAL_STORAGE', 'WRITE_EXTERNAL_STORAGE']);
            if (sdk >= 30 && !extension.androidtools.os.Environment.isExternalStorageManager())
                extension.androidtools.Settings.requestSetting('MANAGE_APP_ALL_FILES_ACCESS_PERMISSION');
        } catch (e:Dynamic) {
            diagnosticsText += "Falha ao solicitar acesso: " + Std.string(e) + "\n";
            trace('[Paths] erro de permissão: $e');
        }
    }
    #end

    public static function retryExternal():Bool
    {
        init();
        return externalReady;
    }

    public static function diagnostics():String
        return diagnosticsText;

    static function findWritableRoot():String
    {
        #if sys
        var candidates:Array<String> = [];
        #if android
        candidates.push("/storage/emulated/0/.ludumDare47/");
        candidates.push("/sdcard/.ludumDare47/");
        #else
        candidates.push(haxe.io.Path.addTrailingSlash(haxe.io.Path.directory(Sys.programPath())) + ".ludumDare47/");
        #end
        candidates.push(haxe.io.Path.addTrailingSlash(lime.system.System.applicationStorageDirectory) + ".ludumDare47/");
        for (candidate in candidates)
            if (probe(candidate)) return candidate;
        diagnosticsText += "Nenhuma pasta externa gravável encontrada.\n";
        return candidates[candidates.length - 1];
        #else
        return null;
        #end
    }

    static function probe(path:String):Bool
    {
        #if sys
        try {
            mkdirs(path);
            FileSystem.readDirectory(path);
            var testFile = path + ".ludum_probe";
            File.saveContent(testFile, "ok");
            FileSystem.deleteFile(testFile);
            diagnosticsText += "Acesso OK: $path\n";
            return true;
        } catch (e:Dynamic) {
            diagnosticsText += "Sem acesso: $path (" + Std.string(e) + ")\n";
        }
        #end
        return false;
    }

    static function mkdirs(path:String):Void
    {
        #if sys
        try {
            if (FileSystem.exists(path)) return;
            var parent = haxe.io.Path.directory(haxe.io.Path.removeTrailingSlashes(path));
            if (parent != "" && parent != path && !FileSystem.exists(parent)) mkdirs(parent);
            FileSystem.createDirectory(path);
        } catch (e:Dynamic) {
            diagnosticsText += "Falha criando $path: " + Std.string(e) + "\n";
            trace('[Paths] Não foi possível criar $path: $e');
        }
        #end
    }

    static function listFolders(path:String):Array<String>
    {
        var result:Array<String> = [];
        #if sys
        try {
            for (name in FileSystem.readDirectory(path))
                if (!StringTools.startsWith(name, ".") && FileSystem.isDirectory(path + name))
                    result.push(name);
        } catch (e:Dynamic) {}
        #end
        result.sort(function(a, b) return a.toLowerCase() < b.toLowerCase() ? -1 : (a.toLowerCase() > b.toLowerCase() ? 1 : 0));
        return result;
    }

    public static function mods():Array<String>
    {
        #if sys
        return listFolders(root + "mods/");
        #else
        return [];
        #end
    }

    public static function listAddons():Array<String>
        return addons.copy();

    public static function currentMod():String
        return active;

    public static function setMod(name:String):Void
    {
        #if sys
        if (name != null && name != "" && mods().indexOf(name) < 0) return;
        active = name == null ? "" : name;
        FlxG.save.data.mod = active;
        FlxG.save.flush();
        clearCache();
        #end
    }

    public static function nextMod():String
    {
        var all = [""].concat(mods());
        var index = all.indexOf(active);
        setMod(all[(index + 1) % all.length]);
        return active;
    }

    public static function reload():Void
    {
        #if sys
        addons = listFolders(root + "addons/");
        if (active != "" && mods().indexOf(active) < 0) setMod("");
        #end
        clearCache();
    }

    public static function modTitle(name:String):String
    {
        if (name == null || name == "") return "Base game";
        var meta = metadata(name);
        if (meta == null) return name;
        if (meta.title != null) return meta.title;
        if (meta.name != null) return meta.name;
        return name;
    }

    static function metadata(name:String):Dynamic
    {
        #if sys
        var path = root + "mods/" + name + "/_polymod_meta.json";
        if (FileSystem.exists(path))
            try return Json.parse(File.getContent(path)) catch (e:Dynamic) {}
        #end
        return null;
    }

    static function externalPath(key:String):String
    {
        #if sys
        var clean = StringTools.replace(key, "\\", "/");
        while (StringTools.startsWith(clean, "/")) clean = clean.substr(1);
        if (StringTools.startsWith(clean, "assets/")) clean = clean.substr(7);
        if (clean.indexOf("..") >= 0) return null;
        if (active != "") {
            var path = root + "mods/" + active + "/" + clean;
            if (FileSystem.exists(path) && !FileSystem.isDirectory(path)) return path;
        }
        for (addon in addons) {
            var path = root + "addons/" + addon + "/" + clean;
            if (FileSystem.exists(path) && !FileSystem.isDirectory(path)) return path;
        }
        #end
        return null;
    }

    static inline function assetPath(key:String):String
        return StringTools.startsWith(key, "assets/") ? key : "assets/" + key;

    public static function exists(key:String):Bool
    {
        #if sys
        if (externalPath(key) != null) return true;
        #end
        return Assets.exists(assetPath(key));
    }

    public static inline function image(key:String):String
        return assetPath("images/" + key + ".png");

    public static inline function music(key:String):String
        return assetPath("music/" + key + ".ogg");

    public static inline function sound(key:String):String
        return assetPath("sounds/" + key + ".ogg");

    public static inline function font(key:String):String
        return assetPath("fonts/" + key + ".ttf");

    public static inline function data(key:String):String
        return assetPath("data/" + key);

    public static function text(key:String):String
    {
        #if sys
        var file = externalPath(key);
        if (file != null) return stripBom(File.getContent(file));
        #end
        var path = assetPath(key);
        return Assets.exists(path) ? stripBom(Assets.getText(path)) : null;
    }

    public static function json(key:String):Dynamic
    {
        var source = text(key);
        if (source == null) return null;
        try return Json.parse(source) catch (e:Dynamic) {
            trace('JSON inválido em $key: $e');
            return null;
        }
    }

    static function stripBom(value:String):String
        return value == null ? null : StringTools.replace(value, String.fromCharCode(0xFEFF), "");

    public static function bitmap(key:String):BitmapData
    {
        #if sys
        var file = externalPath("images/" + key + ".png");
        if (file != null) return BitmapData.fromFile(file);
        #end
        var path = image(key);
        return Assets.exists(path) ? Assets.getBitmapData(path) : null;
    }

    public static function graphic(key:String):FlxGraphic
    {
        var cacheKey = "ludum:" + key;
        var graphic = FlxG.bitmap.get(cacheKey);
        if (graphic != null) return graphic;
        var bitmapData = bitmap(key);
        return bitmapData == null ? null : FlxG.bitmap.add(bitmapData, false, cacheKey);
    }

    public static function sparrow(key:String):FlxAtlasFrames
    {
        var cached = sparrowCache.get(key);
        if (cached != null && cached.frames != null && cached.parent != null) return cached;
        var graphic = graphic(key);
        var xml = text('images/$key.xml');
        if (graphic == null || xml == null) return null;
        var atlas = FlxAtlasFrames.fromSparrow(graphic, xml);
        sparrowCache.set(key, atlas);
        return atlas;
    }

    public static function animate(key:String):FlxAnimateFrames
    {
        var cached = animateCache.get(key);
        if (cached != null && cached.frames != null && cached.parent != null) return cached;
        hookAnimateAssets();
        var base = 'images/$key';
        var animationJson = text('$base/Animation.json');
        if (animationJson == null) {
            trace('Atlas Animate não encontrado: $key');
            return null;
        }
        var maps:Array<Dynamic> = [];
        var index = 1;
        while (true) {
            var json = text('$base/spritemap$index.json');
            var bitmapData = bitmap('$key/spritemap$index');
            if (json == null || bitmapData == null) break;
            var graphic = FlxG.bitmap.add(bitmapData, false, 'ludum:$key:$index');
            maps.push({source: graphic, json: json});
            index++;
        }
        if (maps.length == 0) {
            trace('Atlas Animate sem spritemap: $key');
            return null;
        }
        var result = FlxAnimateFrames.fromAnimate(animationJson, maps, null, key);
        if (result != null) animateCache.set(key, result);
        return result;
    }

    static function hookAnimateAssets():Void
    {
        if (animateHooked) return;
        animateHooked = true;
        var original = FlxAnimateAssets.exists;
        FlxAnimateAssets.exists = function(path:String, type:Dynamic)
            return path.length > 260 ? false : original(path, type);
    }

    public static function audio(key:String):Sound
    {
        #if sys
        var file = externalPath(key);
        if (file != null) return Sound.fromFile(file);
        #end
        var path = assetPath(key);
        return Assets.exists(path) ? Assets.getSound(path) : null;
    }

    public static function scriptSources(key:String, addonsOnly:Bool = false):Array<{name:String, code:String}>
    {
        var result:Array<{name:String, code:String}> = [];
        #if sys
        if (!addonsOnly) {
            if (active != "") {
                var file = root + "mods/" + active + "/" + key;
                if (FileSystem.exists(file) && !FileSystem.isDirectory(file))
                    result.push({name:key, code:stripBom(File.getContent(file))});
                else if (Assets.exists(assetPath(key)))
                    result.push({name:key, code:text(key)});
            } else if (Assets.exists(assetPath(key))) {
                result.push({name:key, code:text(key)});
            }
        }
        for (addon in addons) {
            var file = root + "addons/" + addon + "/" + key;
            if (FileSystem.exists(file) && !FileSystem.isDirectory(file))
                result.push({name:"addons/" + addon + "/" + key, code:stripBom(File.getContent(file))});
        }
        #end
        return result;
    }

    public static function clearCache():Void
    {
        sparrowCache.clear();
        animateCache.clear();
    }
}