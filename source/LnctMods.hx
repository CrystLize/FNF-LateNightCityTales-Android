package;

import haxe.io.BytesInput;
import haxe.zip.Reader;
import openfl.utils.Assets as OpenFlAssets;
import sys.FileSystem;
import sys.io.File;

using StringTools;

/**
 * Bundled Chapter 1 content (the mod repo's export/.../bin/mods folder).
 * The zip ships inside the APK as the non-preloaded "lnctmods" library and
 * is extracted once, on first launch, into the app-internal mods/ folder
 * (applicationStorageDirectory), where Psych Engine 0.5.2h's WeekData and
 * Paths.mods() find it. No external storage is involved.
 */
class LnctMods
{
	public static inline var MARKER:String = '.lnct_extracted_v12_en147';
	static var attempted:Bool = false;

	public static function modsPath():String
	{
		return SUtil.getPath() + 'mods/';
	}

	public static function isExtracted():Bool
	{
		#if android
		return FileSystem.exists(modsPath() + MARKER)
			&& FileSystem.exists(modsPath() + 'weeks/0limulady.json');
		#else
		return true;
		#end
	}

	/**
	 * Ensures the bundled mods are extracted, then calls done().
	 * Extraction failure is logged and the game continues without it
	 * rather than exiting silently.
	 */
	public static function ensureExtracted(done:Void->Void):Void
	{
		if (isExtracted() || attempted)
		{
			logContents();
			done();
			return;
		}
		attempted = true;
		Sys.println('[LNCT] first run: loading bundled Chapter 1 mods library...');
		OpenFlAssets.loadLibrary('lnctmods').onComplete(function(_)
		{
			try
			{
				extract();
			}
			catch (e:Dynamic)
			{
				Sys.println('[LNCT] mods extraction failed: ' + e);
			}
			done();
		}).onError(function(e)
		{
			Sys.println('[LNCT] mods library load failed: ' + e);
			done();
		});
	}

	static function extract():Void
	{
		#if android
		// Stream-unzip in Java: never load the whole zip into hxcpp heap.
		try
		{
			var extractZip:Dynamic = lime.system.JNI.createStaticMethod('com/frazerip/latenightcitytales/MainActivity', 'extractZipAsset', '(Ljava/lang/String;Ljava/lang/String;)Z');
			var base:String = modsPath();
			if (!FileSystem.exists(base))
				FileSystem.createDirectory(base);
			var ok:Bool = extractZip('assets/assets/lnct/lnct_mods.zip', base);
			LnctLog.log('[LNCT-MODS] extractZipAsset ok=' + ok + ' base=' + base);
			if (ok)
			{
				File.saveContent(base + MARKER, 'lnct chapter1 v4 java-stream\n'); logContents();
				#if cpp
				try { cpp.vm.Gc.run(true); } catch (e:Dynamic) {}
				#end
				return;
			}
		}
		catch (e:Dynamic)
		{
			Sys.println('[LNCT] extractZipAsset JNI failed, fallback: ' + e);
		}
		#end
		var bytes = OpenFlAssets.getBytes('lnctmods:assets/lnct/lnct_mods.zip');
		if (bytes == null)
		{
			Sys.println('[LNCT] lnct_mods.zip not found in assets');
			return;
		}
		var base:String = modsPath();
		if (!FileSystem.exists(base))
			FileSystem.createDirectory(base);

		var entries = Reader.readZip(new BytesInput(bytes));
		var count:Int = 0;
		for (entry in entries)
		{
			var name:String = entry.fileName;
			if (name.indexOf('..') >= 0)
				continue;
			var out:String = base + name;
			if (name.endsWith('/'))
			{
				if (!FileSystem.exists(out))
					FileSystem.createDirectory(out);
			}
			else
			{
				var dir:String = haxe.io.Path.directory(out);
				if (dir.length > 0 && !FileSystem.exists(dir))
					createDirectories(dir);
				File.saveBytes(out, Reader.unzip(entry));
				count++;
			}
		}
		File.saveContent(base + MARKER, 'lnct chapter1 v2 files=' + count + '\n');
		Sys.println('[LNCT] extracted ' + count + ' Chapter 1 files to internal mods/');
	}

	static function createDirectories(dir:String):Void
	{
		var parts:Array<String> = dir.split('/');
		var cur:String = dir.startsWith('/') ? '' : '.';
		for (part in parts)
		{
			if (part.length == 0)
				continue;
			cur += '/' + part;
			if (!FileSystem.exists(cur))
			{
				try { FileSystem.createDirectory(cur); } catch (e:Dynamic) {}
			}
		}
	}
static function logContents():Void
	{
		#if android
		try
		{
			var base:String = modsPath();
			var listing:Array<String> = [];
			if (FileSystem.exists(base))
				for (f in FileSystem.readDirectory(base)) listing.push(f);
			LnctLog.log('[LNCT-MODS] base=' + base + ' extracted=' + isExtracted() + ' entries=' + listing.join(','));
			for (check in ['weeks/0limulady.json','weeks/1hidden.json','characters/Limulady1.json','songs/azure-encounter/Inst.ogg','data/azure-encounter/azure-encounter.json','images/characters/Limulady1.png'])
				LnctLog.log('[LNCT-MODS] check ' + check + ' exists=' + FileSystem.exists(base + check));
		}
		catch (e:Dynamic) { LnctLog.log('[LNCT-MODS] logContents fail ' + e); }
		#end
	}
}
