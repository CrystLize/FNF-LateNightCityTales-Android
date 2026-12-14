package;

import flixel.FlxG;

/**
 * LNCT Opening cutscene (mod state, Android playback): videoview with
 * fallback skip via LnctVideo, then Loading -> PlayState as in the mod.
 */
class OpeningState extends MusicBeatState
{
	var finished:Bool = false;

	override function create()
	{
		super.create();
		// LNCT v1.4.1: kontrol mobile disembunyikan selama cutscene
		// (virtual pad tidak ditambahkan sama sekali; state berikutnya
		// PlayState menambahkan androidc-nya sendiri). Skip: back
		// HP/Esc, Enter, atau tap di mana saja.
		if (FlxG.sound.music != null)
			FlxG.sound.music.volume = 0;
		Sys.println('[LNCT] OpeningState create');
		LnctVideo.play('Opening', 300, goNext);
	}

	function goNext():Void
	{
		if (finished) return;
		finished = true;
		FlxG.switchState(new LoadingState(new PlayState(), true, 'nightmare'));
	}

	override function update(elapsed:Float)
	{
		if (!finished && LnctVideo.skipPressed(controls))
		{
			// skip() menghentikan video lalu memanggil goNext();
			// fallback goNext() bila video sudah tidak aktif.
			if (LnctVideo.isActive()) LnctVideo.skip(); else goNext();
		}
		super.update(elapsed);
	}
}
