package;

import animate.FlxAnimateAssets;
import animate.FlxAnimateFrames;
import flixel.FlxG;
import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;
import haxe.Json;
import openfl.Assets;
import openfl.display.BitmapData;

class Paths
{
    static var sparrowCache:Map<String, FlxAtlasFrames> = new Map();
    static var animateCache:Map<String, FlxAnimateFrames> = new Map();
    static var animateHooked:Bool = false;

    public static inline function image(key:String):String
        return 'assets/images/$key.png';

    public static inline function music(key:String):String
        return 'assets/music/$key.ogg';

    public static inline function sound(key:String):String
        return 'assets/sounds/$key.ogg';

    public static inline function font(key:String):String
        return 'assets/fonts/$key.ttf';

    public static inline function data(key:String):String
        return 'assets/data/$key';

    public static function text(key:String):String
    {
        var path = 'assets/$key';
        if (!Assets.exists(path)) return null;
        return stripBom(Assets.getText(path));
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

    public static function sparrow(key:String):FlxAtlasFrames
    {
        var cached = sparrowCache.get(key);
        if (cached != null && cached.frames != null && cached.parent != null) return cached;
        var png = image(key);
        var xml = text('images/$key.xml');
        if (!Assets.exists(png) || xml == null) return null;
        var graphic:FlxGraphic = FlxG.bitmap.get(png);
        if (graphic == null) {
            var bitmap:BitmapData = Assets.getBitmapData(png);
            graphic = FlxG.bitmap.add(bitmap, false, png);
        }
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
            var jsonPath = 'assets/$base/spritemap$index.json';
            var pngPath = 'assets/$base/spritemap$index.png';
            if (!Assets.exists(jsonPath) || !Assets.exists(pngPath)) break;
            var graphicKey = pngPath;
            var graphic = FlxG.bitmap.get(graphicKey);
            if (graphic == null)
                graphic = FlxG.bitmap.add(Assets.getBitmapData(pngPath), false, graphicKey);
            maps.push({source: graphic, json: text('$base/spritemap$index.json')});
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

    public static function clearCache():Void
    {
        sparrowCache.clear();
        animateCache.clear();
    }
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
        #if android
        permissionAsked = false;
        requestStoragePermission();
        #end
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
        for (candidate in candidates) {
            if (probe(candidate)) return candidate;
        }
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
}