package;

import flixel.FlxG;
import flixel.FlxGame;
import flixel.FlxState;
import openfl.Assets;
import openfl.Lib;
import openfl.display.FPS;
import openfl.display.Sprite;
import openfl.events.Event;
import openfl.display.StageScaleMode;

/**
 * Late Night City Tales on the Psych Engine 0.5.2h Modified (Android) base.
 * Internal storage only: SUtil.getPath() is the app-internal directory,
 * Chapter 1 mods are extracted there on first launch (LnctMods), and the
 * shared/songs/nightmare libraries are loaded on demand (PRELOAD_ALL off,
 * every library preload=false) before the game starts.
 */
class Main extends Sprite
{
	var gameWidth:Int = 1280;
	var gameHeight:Int = 720;
	var initialState:Class<FlxState> = WarningState;
	var zoom:Float = -1;
	var framerate:Int = 60;
	var skipSplash:Bool = true;
	var startFullscreen:Bool = false;
	public static var fpsVar:FPS;

	public static function main():Void
	{
		Lib.current.addChild(new Main());
	}

	public function new()
	{
		super();

		SUtil.gameCrashCheck();
		LnctLog.log('Main new, internal path: ' + SUtil.getPath());

		if (stage != null)
		{
			init();
		}
		else
		{
			addEventListener(Event.ADDED_TO_STAGE, init);
		}
	}

	private function init(?E:Event):Void
	{
		if (hasEventListener(Event.ADDED_TO_STAGE))
		{
			removeEventListener(Event.ADDED_TO_STAGE, init);
		}

		setupGame();
	}

	private function setupGame():Void
	{
		var stageWidth:Int = Lib.current.stage.stageWidth;
		var stageHeight:Int = Lib.current.stage.stageHeight;

		if (zoom == -1)
		{
			var ratioX:Float = stageWidth / gameWidth;
			var ratioY:Float = stageHeight / gameHeight;
			zoom = Math.min(ratioX, ratioY); // 16:9 letterbox, keep 1280x720
		}

		LnctLog.log('setupGame stage=' + stageWidth + 'x' + stageHeight + ' game=' + gameWidth + 'x' + gameHeight);
		SUtil.doTheCheck();

		// First launch: extract bundled Chapter 1 mods into internal mods/,
		// then load the non-preloaded libraries, then start the game.
		LnctMods.ensureExtracted(function()
		{
			loadLibraries(['shared', 'songs', 'nightmare'], function()
			{
				startGame();
			});
		});
	}

	function loadLibraries(names:Array<String>, done:Void->Void):Void
	{
		if (names.length == 0)
		{
			done();
			return;
		}
		var name:String = names.shift();
		LnctLog.log('loading library ' + name);
		Assets.loadLibrary(name).onComplete(function(_)
		{
			LnctLog.log('library loaded ' + name);
			loadLibraries(names, done);
		}).onError(function(e)
		{
			LnctLog.log('library load failed ' + name + ': ' + e);
			loadLibraries(names, done);
		});
	}

	function startGame():Void
	{
		#if !debug
		initialState = WarningState;
		#end

		ClientPrefs.loadDefaultKeys();
		Lib.current.stage.align = "tl"; Lib.current.stage.scaleMode = StageScaleMode.NO_SCALE; LnctRawGL.install();
		Lib.current.stage.color = 0x000000;
		var game = new FlxGame(gameWidth, gameHeight, initialState, framerate, framerate, skipSplash, startFullscreen); addChild(game); FlxG.scaleMode = new flixel.system.scaleModes.RatioScaleMode(false); LnctLog.log('letterbox gameSize='+FlxG.scaleMode.gameSize.x+'x'+FlxG.scaleMode.gameSize.y+' offset='+FlxG.scaleMode.offset.x+','+FlxG.scaleMode.offset.y+' scale='+FlxG.scaleMode.scale.x+' stage='+Lib.current.stage.stageWidth+'x'+Lib.current.stage.stageHeight+' windowScale='+Lib.current.stage.window.scale);
		LnctLog.log('FlxGame added stage=' + Lib.current.stage.stageWidth + 'x' + Lib.current.stage.stageHeight + ' context=' + Lib.current.stage.context3D);

		var __frames=0; addEventListener(Event.ENTER_FRAME, function(_) { __frames++; if (__frames % 300 == 0) LnctLog.log('heartbeat frames='+__frames+' stage='+Lib.current.stage.stageWidth+'x'+Lib.current.stage.stageHeight+' context='+Lib.current.stage.context3D); });
		fpsVar = new FPS(10, 3, 0xFFFFFF);
		addChild(fpsVar);
		Lib.current.stage.align = "tl";
		Lib.current.stage.scaleMode = StageScaleMode.NO_SCALE;
		if (fpsVar != null) {
			fpsVar.visible = ClientPrefs.showFPS;
		}

		#if html5
		FlxG.autoPause = false;
		FlxG.mouse.visible = false;
		#end
	}
}
