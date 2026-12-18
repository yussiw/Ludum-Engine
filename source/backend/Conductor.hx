package backend;

class Conductor
{
    public static var bpm:Float = 100;
    public static var crochet:Float = 600;
    public static var stepCrochet:Float = 150;

    public static function changeBPM(value:Float):Void
    {
        if (value <= 0) return;
        bpm = value;
        crochet = 60000 / bpm;
        stepCrochet = crochet / 4;
    }
}