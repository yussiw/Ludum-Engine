package backend;

import Paths;

class CharData
{
    public static function load(id:String):Dynamic
    {
        var data:Dynamic = Paths.json('data/characters/$id.json');
        if (data == null) return null;

        if (data.healthColor != null && Std.isOfType(data.healthColor, String)) {
            var hex:String = StringTools.replace(Std.string(data.healthColor), "#", "");
            if (hex.length == 6)
                data.healthColor = [for (i in 0...3) Std.parseInt("0x" + hex.substr(i * 2, 2))];
        }

        if (data.anims != null && !Std.isOfType(data.anims, Array)) {
            var normalized:Array<Dynamic> = [];
            for (name in Reflect.fields(data.anims)) {
                var value:Dynamic = Reflect.field(data.anims, name);
                var anim:Dynamic;
                if (Std.isOfType(value, String))
                    anim = {prefix: value};
                else if (Std.isOfType(value, Array))
                    anim = {prefix: value[0], offsets: [value.length > 1 ? value[1] : 0, value.length > 2 ? value[2] : 0]};
                else
                    anim = value;
                if (anim == null) anim = {};
                Reflect.setField(anim, "name", name);
                if (Reflect.field(anim, "fps") == null) Reflect.setField(anim, "fps", 24);
                if (Reflect.field(anim, "offsets") == null) Reflect.setField(anim, "offsets", [0, 0]);
                normalized.push(anim);
            }
            data.anims = normalized;
        }
        return data;
    }
}