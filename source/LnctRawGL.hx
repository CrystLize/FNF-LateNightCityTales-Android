package;
import lime.graphics.WebGLRenderContext;
import lime.utils.Float32Array;
import lime.utils.UInt8Array;
import openfl.Lib;
@:access(lime._internal.backend.native.NativeCFFI)
@:access(haxe.io.Bytes)
// Raw GL discriminator bypassing OpenFL display list.
// pre (priority +10, before Stage render): reset poisoned GL state.
// post (priority -10, after Stage render, before contextFlip): readPixels
//   of what OpenFL drew, then draw cyan triangle with own shader/VBO,
//   readPixels again. Logs to external lnct.txt via LnctLog.
class LnctRawGL {
 static var frames:Int = 0;
 static var prog:Dynamic = null;
 static var vbo:Dynamic = null;
 static var attrib:Int = -1;
 static var installed:Bool = false;
 public static function install():Void {
  if (installed) return; installed = true;
  var win = Lib.current.stage.window;
  win.onRender.add(function(ctx) { pre(ctx.webgl); }, false, 10);
  win.onRender.add(function(ctx) { post(ctx.webgl); }, false, -10);
  LnctLog.log('[LNCT-RAW] installed pre/post onRender hooks');
 }
 static function err(gl:WebGLRenderContext, where:String):Int {
  var e = gl.getError();
  if (frames <= 3 || e != 0) LnctLog.log('[LNCT-RAW] glError ' + where + '=' + e);
  return e;
 }
 static function pre(gl:WebGLRenderContext):Void {
  if (gl == null) return;
  var w = Lib.current.stage.stageWidth, h = Lib.current.stage.stageHeight;
  gl.viewport(0, 0, w, h);
  gl.disable(gl.SCISSOR_TEST); gl.disable(gl.DEPTH_TEST); gl.disable(gl.STENCIL_TEST); gl.disable(gl.CULL_FACE);
  gl.colorMask(true, true, true, true); gl.depthMask(true); gl.stencilMask(0xFF);
  gl.bindFramebuffer(gl.FRAMEBUFFER, null);
  gl.bindBuffer(0x88EB, null); gl.bindBuffer(0x88EC, null); // PIXEL_PACK/UNPACK_BUFFER: bila terikat, readPixels/texImage menulis ke buffer GL, bukan pointer Haxe
 }
 static function px(gl:WebGLRenderContext, x:Int, y:Int, label:String):Void {
  var buf = new UInt8Array(4); buf[0]=171; buf[1]=171; buf[2]=171; buf[3]=171; // sentinel 0xAB: tetap 171 = readPixels tidak menulis
  gl.readPixels(x, y, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, buf);
  LnctLog.log('[LNCT-RAW] readPixels ' + label + ' @' + x + ',' + y + ' = ' + buf[0] + ',' + buf[1] + ',' + buf[2] + ',' + buf[3] + ' err=' + gl.getError());
 }
 static function state(gl:WebGLRenderContext):Void {
  LnctLog.log('[LNCT-RAW] renderer=' + gl.getParameter(gl.RENDERER) + ' version=' + gl.getParameter(gl.VERSION) + ' glsl=' + gl.getParameter(gl.SHADING_LANGUAGE_VERSION));
  var vp:Dynamic = gl.getParameter(gl.VIEWPORT); var sb:Dynamic = gl.getParameter(gl.SCISSOR_BOX);
  LnctLog.log('[LNCT-RAW] viewport=' + vp[0] + ',' + vp[1] + ',' + vp[2] + ',' + vp[3] + ' scissorBox=' + sb[0] + ',' + sb[1] + ',' + sb[2] + ',' + sb[3] + ' scissorOn=' + gl.isEnabled(gl.SCISSOR_TEST) + ' blendOn=' + gl.isEnabled(gl.BLEND) + ' depthOn=' + gl.isEnabled(gl.DEPTH_TEST) + ' stencilOn=' + gl.isEnabled(gl.STENCIL_TEST) + ' cullOn=' + gl.isEnabled(gl.CULL_FACE));
  LnctLog.log('[LNCT-RAW] colorMask=' + Std.string(gl.getParameter(gl.COLOR_WRITEMASK)) + ' blendSrcRGB=' + gl.getParameter(gl.BLEND_SRC_RGB) + ' blendDstRGB=' + gl.getParameter(gl.BLEND_DST_RGB) + ' depthFunc=' + gl.getParameter(gl.DEPTH_FUNC) + ' stencilFunc=' + gl.getParameter(gl.STENCIL_FUNC) + ' fbo=' + Std.string(gl.getParameter(gl.FRAMEBUFFER_BINDING)) + ' program=' + Std.string(gl.getParameter(gl.CURRENT_PROGRAM)) + ' arrayBuffer=' + Std.string(gl.getParameter(gl.ARRAY_BUFFER_BINDING)));
 }
 static var ptrTested:Bool = false;
 static function ptrTest():Void {
  if (ptrTested) return; ptrTested = true;
  #if cpp
  var buf = new UInt8Array(8);
  for (i in 0...8) buf[i] = 171;
  var nativePtr:Float = lime._internal.backend.native.NativeCFFI.lime_bytes_get_data_pointer_offset(buf.buffer, buf.byteOffset);
  var elemPtr = cpp.Pointer.arrayElem(buf.buffer.b, 0);
  var elemAddr:Float = untyped __cpp__('(double)(uintptr_t){0}', elemPtr.ptr);
  var maskedAddr:Float = untyped __cpp__('(double)((uintptr_t){0} & (uintptr_t)0x0000FFFFFFFFFFFFULL)', elemPtr.ptr);
  LnctLog.log('[LNCT-PTR] native=' + nativePtr + ' arrayElem=' + elemAddr + ' diff=' + (nativePtr - elemAddr) + ' masked=' + maskedAddr);
  // tulis via arrayElem, baca via Haxe
  elemPtr.setAt(0, cast 66);
  LnctLog.log('[LNCT-PTR] write arrayElem 66 -> buf[0]=' + buf[0]);
  // tulis via Haxe, baca via arrayElem
  buf[1] = 77;
  LnctLog.log('[LNCT-PTR] write buf[1]=77 -> arrayElem[1]=' + elemPtr.at(1));
  // tulis via native pointer, baca via Haxe (hati-hati: hanya bila diff kecil)
  if (nativePtr != 0 && Math.abs(nativePtr - elemAddr) < 65536) {
   var np:cpp.Pointer<cpp.UInt8> = untyped __cpp__('(unsigned char*)(uintptr_t){0}', nativePtr);
   np.setAt(2, cast 88);
   LnctLog.log('[LNCT-PTR] write native 88 -> buf[2]=' + buf[2] + ' arrayElem[2]=' + elemPtr.at(2));
  } else {
   LnctLog.log('[LNCT-PTR] native pointer jauh/nol, skip write');
  }
  #end
 }
 static function post(gl:WebGLRenderContext):Void {
  if (gl == null) { LnctLog.log('[LNCT-RAW] webgl null'); return; }
  frames++;
  ptrTest();
  var w = Lib.current.stage.stageWidth, h = Lib.current.stage.stageHeight;
  var logThis = (frames <= 3 || frames == 300);
  if (logThis) {
   LnctLog.log('[LNCT-RAW] frame=' + frames + ' stage=' + w + 'x' + h + ' win=' + Lib.current.stage.window.width + 'x' + Lib.current.stage.window.height + ' scale=' + Lib.current.stage.window.scale);
   state(gl);
   px(gl, Std.int(w/2), Std.int(h/2), 'center-after-openfl');
   px(gl, 385, h - 200, 'left-after-openfl');
   px(gl, 10, 10, 'corner-after-openfl');
  }
  if (logThis) LnctLog.log('[LNCT-RAW] packBinding=' + gl.getParameter(0x88ED) + ' unpackBinding=' + gl.getParameter(0x88EF) + ' colorMask=' + Std.string(gl.getParameter(gl.COLOR_WRITEMASK)));
 }
}
