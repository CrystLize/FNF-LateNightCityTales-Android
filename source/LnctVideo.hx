package;
import flixel.util.FlxTimer;
import sys.FileSystem;
import lime.graphics.WebGLRenderContext;
import lime.utils.Float32Array;
import openfl.Lib;

/** In-game cutscene: MediaPlayer -> SurfaceTexture -> GL OES quad in
 *  letterbox rect. No Android VideoView activity, no hxCodec/libvlc. */
class LnctVideo
{
	static var active:Bool = false;
	static var tex:Dynamic = null;
	static var prog:Dynamic = null;
	static var vbo:Dynamic = null;
	static var finishCb:Void->Void = null;
	static var started:Bool = false; // v1.4.2: startVideo per play, bukan per tex

	public static function play(name:String, maxSeconds:Float, onDone:Void->Void):Void
	{
		if (active) skip(); // v1.4.2: jangan timpa callback/timer play lama
		var finished:Bool = false;
		var safety:FlxTimer = null;
		var finish = function()
		{
			if (finished) return;
			finished = true;
			active = false;
			started = false;
			pendingPath = null;
			finishCb = null;
			if (safety != null) safety.cancel();
			#if android
			try { var stop:Dynamic = lime.system.JNI.createStaticMethod('com/frazerip/latenightcitytales/MainActivity','stopVideo','()V'); stop(); } catch(e:Dynamic) {}
			#end
			LnctLog.log('[LNCT] video done/skip: ' + name);
			onDone();
		};
		finishCb = finish;

		// LNCT v1.4.1: nama file hasil ekstraksi diberi suffix versi.
		// Dulu ekstraksi hanya bila file belum ada, jadi Opening.mp4
		// Chinese lama (47MB) yang sudah terekstrak di storage internal
		// tetap dipakai selamanya walau APK sudah berisi versi English
		// (165MB) sejak v1.3.3. Suffix baru memaksa ekstrak ulang dari
		// asset APK; naikkan suffix ini bila file video diganti lagi.
		var out:String = SUtil.getPath() + 'assets/videos/' + name + '_en141.mp4';
		var stale:String = SUtil.getPath() + 'assets/videos/' + name + '.mp4';
		if (FileSystem.exists(stale)) {
			try { FileSystem.deleteFile(stale); LnctLog.log('[LNCT] video stale cache dihapus: ' + stale); } catch(e:Dynamic) {}
		}
		if (!FileSystem.exists(out))
		{
			var ok:Bool = false;
			#if android
			try {
				var extractAsset:Dynamic = lime.system.JNI.createStaticMethod('com/frazerip/latenightcitytales/MainActivity','extractAsset','(Ljava/lang/String;Ljava/lang/String;)Z');
				ok = extractAsset('assets/videos/' + name + '.mp4', out);
			} catch(e:Dynamic) { LnctLog.log('[LNCT] video extract fail ' + e); }
			#end
			if (!ok || !FileSystem.exists(out)) { finish(); return; }
		}
		safety = new FlxTimer().start(maxSeconds, function(_) finish());
		#if android
		// defer GL texture creation to render hook (GL thread)
		pendingPath = out;
		started = false;
		active = true;
		installHook();
		#else
		finish();
		#end
	}
	public static function playFile(path:String, onDone:Void->Void):Void
	{
		// path may be asset path; extract by basename
		var base = path.split('/').pop().split('.')[0];
		play(base, 300, onDone);
	}
	static var pendingPath:String = null;
	static var hookInstalled:Bool = false;
	static function installHook():Void
	{
		if (hookInstalled) return; hookInstalled = true;
		Lib.current.stage.window.onRender.add(function(ctx) { draw(ctx.webgl); }, false, -20);
		Lib.current.stage.addEventListener(openfl.events.Event.ENTER_FRAME, function(_) poll());
	}
	static function poll():Void
	{
		if (!active) return;
		#if android
		try {
			var pollState:Dynamic = lime.system.JNI.createStaticMethod('com/frazerip/latenightcitytales/MainActivity','pollVideoState','()I');
			var st:Int = pollState();
			if (st == 2 || st == 3) { if (finishCb != null) finishCb(); }
		} catch(e:Dynamic) {}
		#end
	}
	static function draw(gl:WebGLRenderContext):Void
	{
		if (!active || gl == null) return;
		try {
			if (!started)
			{
				if (tex != null) gl.deleteTexture(tex);
				tex = gl.createTexture();
				gl.bindTexture(0x8D65, tex);
				gl.texParameteri(0x8D65, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
				gl.texParameteri(0x8D65, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
				gl.texParameteri(0x8D65, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
				gl.texParameteri(0x8D65, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
				var id:Int = tex.id;
				LnctLog.log('[LNCT] video OES tex id=' + id);
				var start:Dynamic = lime.system.JNI.createStaticMethod('com/frazerip/latenightcitytales/MainActivity','startVideo','(Ljava/lang/String;I)Z');
				if (!start(pendingPath, id)) { if (finishCb != null) finishCb(); return; }
				started = true;
			}
			if (prog == null)
			{
				var vs = gl.createShader(gl.VERTEX_SHADER);
				gl.shaderSource(vs, 'attribute vec2 p; attribute vec2 t; varying vec2 v; uniform mat4 m; void main(){ v=(m*vec4(t,0.,1.)).xy; gl_Position=vec4(p,0.,1.); }');
				gl.compileShader(vs);
				var fs = gl.createShader(gl.FRAGMENT_SHADER);
				gl.shaderSource(fs, '#extension GL_OES_EGL_image_external : require\nprecision mediump float; varying vec2 v; uniform samplerExternalOES s; void main(){ gl_FragColor=texture2D(s,v); }');
				gl.compileShader(fs);
				prog = gl.createProgram(); gl.attachShader(prog, vs); gl.attachShader(prog, fs); gl.linkProgram(prog);
				LnctLog.log('[LNCT] video prog link=' + gl.getProgramParameter(prog, gl.LINK_STATUS) + ' fs=' + gl.getShaderInfoLog(fs));
				vbo = gl.createBuffer();
			}
			var upd:Dynamic = lime.system.JNI.createStaticMethod('com/frazerip/latenightcitytales/MainActivity','updateVideoTex','()V'); upd();
			// letterbox rect: stage 2290x1080, game 1920x1080 offset 185
			var sw = Lib.current.stage.stageWidth, sh = Lib.current.stage.stageHeight;
			var gw = sh * 16 / 9; if (gw > sw) gw = sw;
			var gh = gw * 9 / 16;
			var ox = (sw - gw) / 2, oy = (sh - gh) / 2;
			gl.viewport(Std.int(ox), Std.int(oy), Std.int(gw), Std.int(gh));
			gl.disable(gl.SCISSOR_TEST); gl.disable(gl.DEPTH_TEST); gl.disable(gl.BLEND);
			gl.colorMask(true,true,true,true);
			gl.useProgram(prog);
			gl.activeTexture(gl.TEXTURE0);
			gl.bindTexture(0x8D65, tex);
			gl.uniform1i(gl.getUniformLocation(prog,'s'), 0);
			var mat = new Float32Array(16);
			var elem:Dynamic = lime.system.JNI.createStaticMethod('com/frazerip/latenightcitytales/MainActivity','videoMatrixElem','(I)F');
			for (i in 0...16) mat[i] = elem(i);
			gl.uniformMatrix4fv(gl.getUniformLocation(prog,'m'), false, mat);
			var verts = new Float32Array([-1,-1,0,0, 1,-1,1,0, -1,1,0,1, 1,1,1,1]);
			gl.bindBuffer(gl.ARRAY_BUFFER, vbo);
			gl.bufferData(gl.ARRAY_BUFFER, verts, gl.STREAM_DRAW);
			var pa = gl.getAttribLocation(prog,'p'), ta = gl.getAttribLocation(prog,'t');
			gl.enableVertexAttribArray(pa); gl.enableVertexAttribArray(ta);
			gl.vertexAttribPointer(pa,2,gl.FLOAT,false,16,0);
			gl.vertexAttribPointer(ta,2,gl.FLOAT,false,16,8);
			gl.drawArrays(gl.TRIANGLE_STRIP,0,4);
			gl.disableVertexAttribArray(pa); gl.disableVertexAttribArray(ta);
			gl.bindBuffer(gl.ARRAY_BUFFER,null);
			gl.viewport(0,0,sw,sh);
		} catch(e:Dynamic) { LnctLog.log('[LNCT] video draw fail ' + e); if (finishCb != null) finishCb(); }
	}
	// LNCT v1.4.1: skip cutscene yang benar-benar menghentikan video
	// (MediaPlayer stop + active=false) lalu memanggil onDone sekali.
	// Dulu Opening/Fin langsung pindah state tanpa stop, jadi quad
	// video terus digambar di atas state berikutnya = terlihat tidak
	// bisa di-skip. Aman dipanggil berkali-kali / saat tidak aktif.
	public static function skip():Void
	{
		if (active && finishCb != null) finishCb();
	}

	public static inline function isActive():Bool
	{
		return active;
	}

	public static function skipPressed(controls:Controls):Bool
	{
		// LNCT v1.4.2: cutscene HANYA bisa di-skip tombol back HP
		// (sampai ke sini sebagai ESCAPE dari MainActivity dan
		// controls.BACK). Klik/tap layar, Enter, dan ACCEPT tidak
		// lagi skip, sesuai permintaan Vikry.
		return flixel.FlxG.keys.justPressed.ESCAPE; // tombol B virtual/ACCEPT/tap tidak skip
	}
}
