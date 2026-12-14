package android;

import flixel.graphics.frames.FlxAtlasFrames;
import flixel.graphics.FlxGraphic;
import flixel.group.FlxSpriteGroup;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxEase;
import flixel.ui.FlxButton;

/**
 * Full-screen 4-lane hitbox (LNCT artwork in
 * assets/preload/images/androidcontrols/hitbox*.png, 1280x720, one
 * 320x720 column per lane: left/down/up/right).
 *
 * Idle lanes are fully invisible (idleAlpha = 0): Vikry asked for
 * hitbox-hint to truly disappear, so no faint hint artwork shows
 * while a lane is not being touched. Pressing a lane fades it up
 * to orgAlpha (the Touch Controls Opacity option).
 *
 * Dynamic variant: PlayState calls setNoteType() from goodNoteHit();
 * the lane that was pressed swaps to the artwork matching the note
 * type that was hit (black -> hitbox_dark, red -> hitbox_heart,
 * white -> hitbox_light, anything else -> normal hitbox) and swaps
 * back to normal when the finger is released / slides out.
 */
class FlxHitbox extends FlxSpriteGroup {
	public var hitbox:FlxSpriteGroup;

	public var buttonLeft:FlxButton;
	public var buttonDown:FlxButton;
	public var buttonUp:FlxButton;
	public var buttonRight:FlxButton;

	/** Lane buttons in noteData order: 0 left, 1 down, 2 up, 3 right. */
	public var buttons:Array<FlxButton> = [];

	public var orgAlpha:Float = 0.75;
	public var orgAntialiasing:Bool = true;

	static var laneNames:Array<String> = ["left", "down", "up", "right"];

	var variantFrames:Map<String, FlxAtlasFrames> = new Map();
	var curVariant:Array<String> = ["hitbox", "hitbox", "hitbox", "hitbox"];
	var alphaTweens:Array<FlxTween> = [null, null, null, null];

	public function new(?alphaAlt:Float = 0.75, ?antialiasingAlt:Bool = true) {
		super();

		orgAlpha = alphaAlt;
		orgAntialiasing = antialiasingAlt;

		// Preload all variants so the first dark/heart/light note hit
		// does not hitch on atlas loading mid-song.
		for (key in ["hitbox", "hitbox_dark", "hitbox_heart", "hitbox_light"])
			getVariantFrames(key);

		hitbox = new FlxSpriteGroup();
		buttonLeft = createhitbox(0, 0, "left", 0);
		buttonDown = createhitbox(320, 0, "down", 1);
		buttonUp = createhitbox(640, 0, "up", 2);
		buttonRight = createhitbox(960, 0, "right", 3);
		buttons = [buttonLeft, buttonDown, buttonUp, buttonRight];
		for (button in buttons)
		{
			hitbox.add(button);
			add(button);
		}
	}

	/** Alpha of a lane that is not being pressed: 0, no hint. */
	public function idleAlpha():Float
	{
		return 0;
	}

	/** Live-apply the Touch Controls Opacity option. */
	public function setOpacity(alpha:Float):Void
	{
		orgAlpha = alpha;
		for (i in 0...buttons.length)
		{
			if (alphaTweens[i] != null)
			{
				alphaTweens[i].cancel();
				alphaTweens[i] = null;
			}
			buttons[i].alpha = buttons[i].pressed ? orgAlpha : idleAlpha();
		}
	}

	/**
	 * Show the artwork for the note type just hit on this lane.
	 * No-op unless the lane is actually being touched, so keyboard /
	 * botplay hits never light the touch UI up.
	 */
	public function setNoteType(direction:Int, noteType:String):Void
	{
		if (direction < 0 || direction > 3)
			return;
		if (!buttons[direction].pressed)
			return;
		var key:String = switch (noteType)
		{
			case "black": "hitbox_dark";
			case "red": "hitbox_heart";
			case "white": "hitbox_light";
			default: "hitbox";
		};
		setVariant(direction, key);
	}

	function setVariant(direction:Int, key:String):Void
	{
		if (curVariant[direction] == key)
			return;
		curVariant[direction] = key;
		var button:FlxButton = buttons[direction];
		button.loadGraphic(FlxGraphic.fromFrame(getVariantFrames(key).getByName(laneNames[direction])));
		button.antialiasing = orgAntialiasing;
	}

	function getVariantFrames(key:String):FlxAtlasFrames
	{
		if (!variantFrames.exists(key))
			variantFrames.set(key, Paths.getSparrowAtlas('androidcontrols/' + key));
		return variantFrames.get(key);
	}

	function fadeLane(direction:Int, targetAlpha:Float, duration:Float):Void
	{
		var button:FlxButton = buttons[direction];
		if (alphaTweens[direction] != null)
			alphaTweens[direction].cancel();
		alphaTweens[direction] = FlxTween.num(button.alpha, targetAlpha, duration, {ease: FlxEase.circInOut}, function(alpha:Float) {
			button.alpha = alpha;
		});
	}

	public function createhitbox(x:Float = 0, y:Float = 0, frames:String, direction:Int = 0) {
		var button = new TouchButton(x, y);
		button.loadGraphic(FlxGraphic.fromFrame(getFrames().getByName(frames)));
		button.antialiasing = orgAntialiasing;
		button.alpha = idleAlpha();
		button.onDown.callback = function() {
			fadeLane(direction, orgAlpha, 0.075);
		};
		button.onUp.callback = function() {
			setVariant(direction, "hitbox");
			fadeLane(direction, idleAlpha(), 0.1);
		};
		button.onOut.callback = function() {
			setVariant(direction, "hitbox");
			fadeLane(direction, idleAlpha(), 0.2);
		};
		return button;
	}

	public function getFrames():FlxAtlasFrames {
		return getVariantFrames("hitbox");
	}

	override public function destroy():Void {
		for (i in 0...alphaTweens.length)
		{
			if (alphaTweens[i] != null)
				alphaTweens[i].cancel();
			alphaTweens[i] = null;
		}
		super.destroy();

		buttonLeft = null;
		buttonDown = null;
		buttonUp = null;
		buttonRight = null;
		buttons = null;
		variantFrames = null;
	}
}
