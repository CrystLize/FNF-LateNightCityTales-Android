package;

import lime.app.Application;
import openfl.events.UncaughtErrorEvent;
import openfl.utils.Assets as OpenFlAssets;
import openfl.Lib;
import haxe.CallStack.StackItem;
import haxe.CallStack;
import haxe.io.Path;
import sys.FileSystem;
import sys.io.File;
import openfl.system.System;
import flixel.FlxG;

using StringTools;

/**
 * Late Night City Tales Android port: internal-storage only.
 * Based on MaysLastPlay Psych Engine SUtil (Saw / M.A. Jigsaw), modified so the
 * game never uses external storage: assets are embedded in the APK and all
 * writable data (mods/, crash/, logs/, saves/) lives in the app's own
 * internal storage directory.
 */
class SUtil
{
	private static var aDir:String = null;

	public static function getPath():String
	{
		#if android
		if (aDir != null && aDir.length > 0)
			return aDir;
		var dir:String = lime.system.System.applicationStorageDirectory;
		if (dir == null || dir.length == 0)
			dir = Sys.getCwd();
		return aDir = Path.addTrailingSlash(dir);
		#else
		return '';
		#end
	}

	public static function doTheCheck()
	{
		#if android
		// No external-storage permission and no extracted-files requirement:
		// create the writable folders inside internal app storage.
		for (folder in ['mods', 'crash', 'logs', 'saves'])
		{
			var path:String = getPath() + folder;
			if (!FileSystem.exists(path))
			{
				try { FileSystem.createDirectory(path); } catch (e:Dynamic) {}
			}
		}
		#end
	}

	public static function gameCrashCheck()
	{
		Lib.current.loaderInfo.uncaughtErrorEvents.addEventListener(UncaughtErrorEvent.UNCAUGHT_ERROR, onCrash);
	}

	public static function onCrash(e:UncaughtErrorEvent):Void
	{
		var callStack:Array<StackItem> = CallStack.exceptionStack(true);
		var dateNow:String = Date.now().toString();
		dateNow = StringTools.replace(dateNow, " ", "_");
		dateNow = StringTools.replace(dateNow, ":", "'");

		var path:String = "crash/" + "crash_" + dateNow + ".txt";
		var errMsg:String = "";

		for (stackItem in callStack)
		{
			switch (stackItem)
			{
				case FilePos(s, file, line, column):
					errMsg += file + " (line " + line + ")\n";
				default:
					Sys.println(stackItem);
			}
		}

		errMsg += e.error;

		try
		{
			if (!FileSystem.exists(SUtil.getPath() + "crash"))
				FileSystem.createDirectory(SUtil.getPath() + "crash");
			File.saveContent(SUtil.getPath() + path, errMsg + "\n");
		}
		catch (err:Dynamic) {}

		Sys.println(errMsg);
		SUtil.applicationAlert("Uncaught Error :(!", errMsg);
		System.exit(0);
	}

	private static function applicationAlert(title:String, description:String)
	{
		Application.current.window.alert(description, title);
	}

	#if android
	public static function saveContent(fileName:String = 'file', fileExtension:String = '.json', fileData:String = 'you forgot something to add in your code')
	{
		if (!FileSystem.exists(SUtil.getPath() + 'saves'))
			FileSystem.createDirectory(SUtil.getPath() + 'saves');

		File.saveContent(SUtil.getPath() + 'saves/' + fileName + fileExtension, fileData);
		SUtil.applicationAlert('Done :)!', 'File Saved Successfully!');
	}

	public static function saveClipboard(fileData:String = 'you forgot something to add in your code')
	{
		openfl.system.System.setClipboard(fileData);
		SUtil.applicationAlert('Done :)!', 'Data Saved to Clipboard Successfully!');
	}

	public static function copyContent(copyPath:String, savePath:String)
	{
		if (!FileSystem.exists(savePath))
			File.saveBytes(savePath, OpenFlAssets.getBytes(copyPath));
	}
	#end
}
