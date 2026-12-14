package;
import flixel.FlxBasic;
class FlxVideo extends FlxBasic {
	#if VIDEOS_ALLOWED
	public var finishCallback:Void->Void = null;
	public function new(name:String) {
		super();
		#if android
		var self = this;
		new flixel.util.FlxTimer().start(0.01, function(_) {
			LnctVideo.playFile(name, function() { if (self.finishCallback != null) self.finishCallback(); });
		});
		#else
		new flixel.util.FlxTimer().start(0.01, function(_) { if (finishCallback != null) finishCallback(); });
		#end
	}
	public static function onFocus() {}
	public static function onFocusLost() {}
	#end
}
