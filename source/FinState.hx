package;

import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.tweens.FlxTween;
import flixel.util.FlxTimer;

/**
 * LNCT Fin state (mod state, Android playback): final.mp4 via videoview
 * with fallback skip (LnctVideo), then thank-you + jukebox tip +
 * unlockHideStage exactly as the mod, back to TitleState.
 */
class FinState extends MusicBeatState
{
	var thanksforplaying:FlxSprite;
	var jukeBoxTag:FlxSprite;
	var jukeBox:FlxSprite;
	var jukeBoxText:FlxText;
	var jukeBoxSubText:FlxText;

	var canContinue:Bool = false;
	var videoDone:Bool = false;

	override function create()
	{
		if (FlxG.sound.music != null)
			FlxG.sound.music.volume = 0;

		thanksforplaying = new FlxSprite();
		thanksforplaying.loadGraphic(Paths.image("thankyou", "nightmare"));
		thanksforplaying.alpha = 0;
		add(thanksforplaying);

		jukeBoxTag = new FlxSprite(1300 - 19, 20);
		jukeBoxTag.makeGraphic(400 + 19, 90, 0xFF3A0078);
		jukeBoxTag.alpha = 1;
		add(jukeBoxTag);

		jukeBox = new FlxSprite(1310 - 19, 20).makeGraphic(390, 90, 0xFF000000);
		jukeBox.alpha = 1;
		add(jukeBox);

		jukeBoxText = new FlxText(1305 - 19, 32, 300, "Something strange happened", 16);
		jukeBoxText.alignment = LEFT;
		add(jukeBoxText);

		jukeBoxSubText = new FlxText(1305 - 19, 62, 300, "in the 'Freeplay' Menu...", 16);
		jukeBoxSubText.alignment = LEFT;
		add(jukeBoxSubText);

		super.create();
		#if android
		addVirtualPad(NONE, A_B);
		setMobileControlsVisible(false); // LNCT v1.4.1: sembunyi selama cutscene
		#end
		Sys.println('[LNCT] FinState create');
		LnctVideo.play('final', 120, onVideoDone);
	}

	function onVideoDone():Void
	{
		if (videoDone) return;
		videoDone = true;
		#if android
		setMobileControlsVisible(true); // LNCT v1.4.1: tampil lagi untuk layar thank-you
		#end
		FlxTween.tween(thanksforplaying, {alpha: 1}, 1.5, {onComplete: function(twn:FlxTween)
		{
			if (TitleState.unlockHideStage != true)
			{
				TipTextStart();
				TitleState.unlockHideStage = true;
				FlxG.save.data.unlockHideStage = TitleState.unlockHideStage;
				FlxG.save.flush();
			}
			new FlxTimer().start(0.5, function(tmr:FlxTimer)
			{
				canContinue = true;
			});
		}});
	}

	override function update(elapsed:Float)
	{
		if (!videoDone && LnctVideo.skipPressed(controls))
		{
			// skip() menghentikan video lalu memanggil onVideoDone().
			if (LnctVideo.isActive()) LnctVideo.skip(); else onVideoDone();
		}
		else if (canContinue && thanksforplaying.alpha == 1
			&& (FlxG.keys.justPressed.ENTER || controls.ACCEPT || FlxG.mouse.justPressed))
		{
			MusicBeatState.switchState(new TitleState());
		}
		super.update(elapsed);
	}

	public function TipTextStart():Void
	{
		FlxTween.tween(jukeBoxTag, {x: 870}, 1.2, {ease: flixel.tweens.FlxEase.circInOut});
		FlxTween.tween(jukeBox, {x: 870}, 1.5, {ease: flixel.tweens.FlxEase.circInOut});
		FlxTween.tween(jukeBoxText, {x: 910}, 1.5, {ease: flixel.tweens.FlxEase.circInOut});
		FlxTween.tween(jukeBoxSubText, {x: 910}, 1.5, {ease: flixel.tweens.FlxEase.circInOut});

		new FlxTimer().start(6, function(tmr:FlxTimer)
		{
			FlxTween.tween(jukeBoxTag, {x: 1300}, 1.8, {ease: flixel.tweens.FlxEase.circInOut});
			FlxTween.tween(jukeBox, {x: 1300}, 1.5, {ease: flixel.tweens.FlxEase.circInOut});
			FlxTween.tween(jukeBoxText, {x: 1300}, 1.2, {ease: flixel.tweens.FlxEase.circInOut});
			FlxTween.tween(jukeBoxSubText, {x: 1300}, 1.2, {ease: flixel.tweens.FlxEase.circInOut});
		});
	}
}
