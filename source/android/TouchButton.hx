package android;

import flixel.FlxG;
import flixel.input.touch.FlxTouch;
import flixel.math.FlxPoint;
import flixel.ui.FlxButton;
#if FLX_MOUSE
import flixel.input.mouse.FlxMouseButton;
#end
import openfl.events.MouseEvent;

/**
 * FlxButton with per-touch ownership tracking (LNCT Bug4: hold note cuma
 * terbaca sekali).
 *
 * Stock FlxButton tracks a single `currentInput` and checks the mouse
 * before touches. On Android a touch also emulates the mouse, so when a
 * second finger taps another lane and lifts, the emulated mouse fires
 * justReleased and FlxButton calls onUp on the lane that is still being
 * held -- the hold drops even though the finger never left. A second
 * finger on the same button likewise overwrites `currentInput`, and its
 * release ends the first finger's hold.
 *
 * Fix: while any touch is active, this button only "sees" its owner
 * touch -- the first touch (by touchPointID) that pressed inside it and
 * is still inside -- and the emulated mouse is ignored. Other fingers
 * can tap/release anywhere without touching this button's state. If the
 * owner leaves while another finger is still held inside, ownership
 * transfers to that finger (one re-press frame; FlxButton's private
 * input cannot be kept pressed across the transfer).
 *
 * With no touches active (desktop / emulator mouse) behaviour is the
 * stock FlxButton behaviour.
 */
class TouchButton extends FlxButton
{
	var ownerID:Int = -1;
	var hasOwner:Bool = false;

	public function new(x:Float = 0, y:Float = 0)
	{
		super(x, y);
		#if FLX_MOUSE
		// Stock FlxButton registers a stage MOUSE_UP listener (priority 0)
		// that releases EVERY pressed button with no touch identity. On
		// Android the primary finger emulates the mouse, so lifting the
		// finger on a normal note also released a sustain lane still held
		// by another finger, and it never re-pressed (status left at
		// HIGHLIGHT). Intercept at higher priority and swallow the
		// emulated mouse-up only while this button's owner finger is
		// still held inside it; the owner's real release still arrives
		// via the touch path in update().
		if (FlxG.stage != null)
			FlxG.stage.addEventListener(MouseEvent.MOUSE_UP, blockEmulatedMouseUp, false, 100);
		#end
	}

	#if FLX_MOUSE
	function blockEmulatedMouseUp(event:MouseEvent):Void
	{
		#if FLX_TOUCH
		if (!hasOwner || FlxG.touches == null)
			return;
		for (touch in FlxG.touches.list)
		{
			if (touch.touchPointID == ownerID && touch.pressed && overlapsTouch(touch))
			{
				// stopImmediatePropagation() also blocks FlxMouse's own
				// stage MOUSE_UP listener (priority 0, same stage), which
				// left the touch-emulated mouse stuck at pressed after
				// the finger lifted. Once the released touch was cleaned
				// up and onOut reset this button to NORMAL, the stock
				// swipe-press path saw that stuck mouse still overlapping
				// and pressed the button a second time, held forever
				// (v1.4.6: one tap counted twice + stuck hold). Release
				// the mouse state manually -- the mouse really did go
				// up -- while the swallow still keeps every FlxButton
				// onUp listener from releasing touch-owned buttons.
				if (FlxG.mouse != null)
				{
					var mouseButton = FlxMouseButton.getByID(FlxMouseButtonID.LEFT);
					if (mouseButton != null)
						mouseButton.onUp();
				}
				event.stopImmediatePropagation();
				return;
			}
		}
		#end
	}
	#end

	override public function update(elapsed:Float):Void
	{
		#if FLX_TOUCH
		var touches:Array<FlxTouch> = (FlxG.touches != null) ? FlxG.touches.list : null;
		if (visible && touches != null && touches.length > 0)
		{
			var owner:FlxTouch = null;
			var candidate:FlxTouch = null;
			for (touch in touches)
			{
				if (!overlapsTouch(touch))
					continue;
				if (hasOwner && touch.touchPointID == ownerID)
					owner = touch;
				else if (candidate == null && touch.pressed)
					candidate = touch;
			}

			var chosen:FlxTouch = owner;
			if (chosen == null)
			{
				// Owner released / slid out / never existed: hand over to
				// another finger still held inside, if any.
				chosen = candidate;
				if (chosen != null)
				{
					hasOwner = true;
					ownerID = chosen.touchPointID;
					// Allow FlxButton's swipe-press to register the new
					// owner even if status was left at HIGHLIGHT by onUp.
					if (!pressed)
						status = FlxButton.NORMAL;
				}
				else
				{
					hasOwner = false;
					ownerID = -1;
				}
			}

			var ownerReleased:Bool = (chosen != null && !chosen.pressed);

			// Only the owner touch exists as far as FlxButton is
			// concerned; ignore the touch-emulated mouse meanwhile.
			FlxG.touches.list = (chosen != null) ? [chosen] : [];
			#if FLX_MOUSE
			var savedMouseButtons = mouseButtons;
			mouseButtons = [];
			#end
			super.update(elapsed);
			FlxG.touches.list = touches;
			#if FLX_MOUSE
			mouseButtons = savedMouseButtons;
			#end

			if (ownerReleased)
			{
				hasOwner = false;
				ownerID = -1;
			}
			return;
		}
		#end
		super.update(elapsed);
	}

	#if FLX_TOUCH
	function overlapsTouch(touch:FlxTouch):Bool
	{
		// LNCT v1.4.8: pad menu yang sudah di-remove (tanpa destroy)
		// bisa menunjuk camcontrol yang sudah di-destroy (scroll null);
		// getWorldPosition lalu crash Null Object Reference di
		// FlxPointer. Kamera basi dilewati saja.
		if (cameras == null)
			return false;
		for (camera in cameras)
		{
			if (camera == null || camera.scroll == null)
				continue;
			if (overlapsPoint(touch.getWorldPosition(camera, FlxPoint.weak()), true, camera))
				return true;
		}
		return false;
	}
	#end

	// LNCT v1.4.8: lepas listener MOUSE_UP stage + reset ownership
	// tanpa destroy, untuk pad menu yang di-removeVirtualPad() saja
	// (kode lain masih membaca buttonX.justPressed, jadi pad tidak
	// boleh di-destroy/null). Tanpa ini listener bocor selamanya:
	// hasOwner membeku true, touchPointID dipakai ulang lagu
	// berikutnya, dan blockEmulatedMouseUp menyentuh kamera basi.
	public function detachFromStage():Void
	{
		#if FLX_MOUSE
		if (FlxG.stage != null)
			FlxG.stage.removeEventListener(MouseEvent.MOUSE_UP, blockEmulatedMouseUp);
		#end
		hasOwner = false;
		ownerID = -1;
	}

	override public function destroy():Void
	{
		detachFromStage();
		super.destroy();
	}
}
