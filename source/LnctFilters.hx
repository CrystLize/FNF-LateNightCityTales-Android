package;

import openfl.display.BitmapData;
import openfl.display.DisplayObjectRenderer;
import openfl.display.Shader;
import openfl.filters.BitmapFilter;
import openfl.filters.BitmapFilterShader;

/**
 * LNCT: pengganti BlurFilter/GlowFilter OpenFL untuk kamera.
 *
 * v1.4.4 memakai Gaussian separable 9-tap dengan jarak tap
 * 0.75 sigma. Untuk sigma besar (blur tutorial 10 -> sigma 7.1,
 * glow note 32 -> sigma 11.4) jarak antar-tap 5-9 px, sehingga
 * hasilnya berupa salinan diskrit/ghosting yang terlihat
 * pixelated, apalagi sampling koordinat waktu itu mediump.
 *
 * Sekarang Kawase blur 4-pass: tiap pass rata-rata 4 tap diagonal
 * pada offset (i + 0.5) * k, i = 0..3, dengan k = sigma / 4.5826
 * (sigma^2 = jumlah kuadrat offset = 21 k^2). Komposisi 4 pass
 * menyebar tiap piksel ke 256 titik sampel, jadi tidak ada ghost
 * diskrit. Tap diagonal pada offset pecahan mengandalkan sampling
 * LINEAR (BitmapFilter.__smooth default true -> applyBitmapData
 * memakai LINEAR selama stage quality bukan LOW).
 *
 * Biaya: blur 4 pass x 4 tap = 16 fetch/piksel (sebelumnya
 * 2 x 9 = 18), glow 4 pass x 4 tap + combine = 18 fetch
 * (sebelumnya 2 x 9 + combine = 20). Trade-off-nya +2 pass
 * fullscreen (bandwidth baca/tulis buffer kamera) ditukar dengan
 * fetch yang sedikit lebih sedikit dan hasil jauh lebih halus;
 * tetap jauh di bawah GlowFilter OpenFL lama (19 pass/kamera).
 * Ekor kernel Kawase lebih pendek dari Gaussian 3-sigma
 * (support ~1.75 sigma), jadi glow terasa sedikit lebih rapat
 * pada radius yang sama; pemetaan sigma lama dipertahankan.
 *
 * Instance dibuat sekali lalu di-cache oleh PlayState; parameter
 * diperbarui lewat setParams() dengan dirty-check. Pelepasan
 * (detach) saat blur < 0.5 atau alpha glow <= 0.01 dilakukan
 * PlayState. Catatan: DisplayObject.set_filters meng-clone
 * filter tiap assignment (FlxCamera.update tiap frame), clone
 * membawa nilai parameter terkini dari instance cache.
 */
class LnctBlurFilter extends BitmapFilter
{
	public var blurX(default, null):Float = 0;
	public var blurY(default, null):Float = 0;

	var shader:LnctKawaseBlurShader = new LnctKawaseBlurShader();

	public function new(blurX:Float = 0, blurY:Float = 0)
	{
		super();
		__needSecondBitmapData = true;
		__preserveObject = false;
		__numShaderPasses = 4;
		setParams(blurX, blurY);
	}

	public function setParams(newBlurX:Float, newBlurY:Float):Void
	{
		if (Math.abs(newBlurX - blurX) < 0.001 && Math.abs(newBlurY - blurY) < 0.001)
			return;
		blurX = newBlurX;
		blurY = newBlurY;
		// LNCT: extension 0 agar blur tidak nembus blackbar letterbox;
		// efek terpotong tepat di batas area game 16:9.
		__leftExtension = __rightExtension = 0;
		__topExtension = __bottomExtension = 0;
		__renderDirty = true;
	}

	override public function clone():BitmapFilter
	{
		return new LnctBlurFilter(blurX, blurY);
	}

	@:noCompletion private override function __initShader(renderer:DisplayObjectRenderer, pass:Int, sourceBitmapData:BitmapData):Shader
	{
		// sigma = 0.71 * blur (pemetaan lama); k = sigma / sqrt(21)
		var step:Float = pass + 0.5;
		shader.uOffset.value = [step * 0.71 * blurX / 4.5826, step * 0.71 * blurY / 4.5826];
		return shader;
	}
}

class LnctGlowFilter extends BitmapFilter
{
	public var color(default, null):Int = 0xFF0000;
	public var alpha(default, null):Float = 1;
	public var blur(default, null):Float = 0;
	public var strength(default, null):Float = 1;

	var shaderAlpha:LnctGlowAlphaShader = new LnctGlowAlphaShader();
	var shaderCombine:LnctGlowCombineShader = new LnctGlowCombineShader();

	public function new(color:Int = 0xFF0000, alpha:Float = 1, blur:Float = 0, strength:Float = 1)
	{
		super();
		__needSecondBitmapData = true;
		__preserveObject = true;
		__numShaderPasses = 5;
		setParams(color, alpha, blur, strength);
	}

	public function setParams(newColor:Int, newAlpha:Float, newBlur:Float, newStrength:Float):Void
	{
		if (newColor == color && Math.abs(newAlpha - alpha) < 0.0001
			&& Math.abs(newBlur - blur) < 0.001 && Math.abs(newStrength - strength) < 0.0001)
			return;
		color = newColor;
		alpha = newAlpha;
		blur = newBlur;
		strength = newStrength;
		// LNCT: extension 0 agar glow tidak nembus blackbar letterbox.
		__leftExtension = __rightExtension = 0;
		__topExtension = __bottomExtension = 0;
		__renderDirty = true;
	}

	override public function clone():BitmapFilter
	{
		return new LnctGlowFilter(color, alpha, blur, strength);
	}

	@:noCompletion private override function __initShader(renderer:DisplayObjectRenderer, pass:Int, sourceBitmapData:BitmapData):Shader
	{
		if (pass >= 4)
		{
			shaderCombine.sourceBitmap.input = sourceBitmapData;
			return shaderCombine;
		}
		var r:Float = ((color >> 16) & 0xFF) / 255.0;
		var g:Float = ((color >> 8) & 0xFF) / 255.0;
		var b:Float = (color & 0xFF) / 255.0;
		// sigma = 0.356 * blur (pemetaan lama); k = sigma / sqrt(21)
		var offset:Float = (pass + 0.5) * 0.356 * blur / 4.5826;
		shaderAlpha.uOffset.value = [offset, offset];
		shaderAlpha.uColor.value = [r, g, b, alpha];
		shaderAlpha.uStrength.value = [strength];
		shaderAlpha.uFinal.value = [pass == 3 ? 1.0 : 0.0];
		return shaderAlpha;
	}
}

// Kawase: rata-rata 4 tap diagonal pada offset uOffset (texel).
private class LnctKawaseBlurShader extends BitmapFilterShader
{
	@:glFragmentSource('
		#pragma header

		uniform vec2 uOffset;

		void main(void)
		{
			vec2 d = uOffset / openfl_TextureSize;
			vec4 sum = texture2D(openfl_Texture, openfl_TextureCoordv + vec2(d.x, d.y));
			sum += texture2D(openfl_Texture, openfl_TextureCoordv + vec2(-d.x, d.y));
			sum += texture2D(openfl_Texture, openfl_TextureCoordv + vec2(d.x, -d.y));
			sum += texture2D(openfl_Texture, openfl_TextureCoordv + vec2(-d.x, -d.y));
			gl_FragColor = sum * 0.25;
		}
	')

	public function new()
	{
		super();
		uOffset.value = [0.0, 0.0];
	}
}

private class LnctGlowAlphaShader extends BitmapFilterShader
{
	@:glFragmentSource('
		#pragma header

		uniform vec2 uOffset;
		uniform vec4 uColor;
		uniform float uStrength;
		uniform float uFinal;

		void main(void)
		{
			vec2 d = uOffset / openfl_TextureSize;
			float a = texture2D(openfl_Texture, openfl_TextureCoordv + vec2(d.x, d.y)).a;
			a += texture2D(openfl_Texture, openfl_TextureCoordv + vec2(-d.x, d.y)).a;
			a += texture2D(openfl_Texture, openfl_TextureCoordv + vec2(d.x, -d.y)).a;
			a += texture2D(openfl_Texture, openfl_TextureCoordv + vec2(-d.x, -d.y)).a;
			a *= 0.25;
			if (uFinal > 0.5)
				a = clamp(a * uStrength, 0.0, 1.0) * uColor.a;
			gl_FragColor = vec4(uColor.rgb * a, a);
		}
	')

	public function new()
	{
		super();
		uOffset.value = [0.0, 0.0];
		uColor.value = [1.0, 0.0, 0.0, 1.0];
		uStrength.value = [1.0];
		uFinal.value = [0.0];
	}
}

private class LnctGlowCombineShader extends BitmapFilterShader
{
	@:glFragmentSource('
		#pragma header

		uniform sampler2D sourceBitmap;

		void main(void)
		{
			vec4 src = texture2D(sourceBitmap, openfl_TextureCoordv);
			vec4 glow = texture2D(openfl_Texture, openfl_TextureCoordv);
			gl_FragColor = src + glow * (1.0 - src.a);
		}
	')

	public function new()
	{
		super();
	}
}
