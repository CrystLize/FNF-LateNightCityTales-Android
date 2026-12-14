package ::APP_PACKAGE::;

import android.os.Build;
import android.os.Bundle;
import android.util.Log;
import android.view.View;
import android.view.Window;
import android.view.KeyEvent;
import android.view.WindowManager;
import java.io.File;
import java.io.FileOutputStream;
import java.io.FileWriter;
import java.io.InputStream;
import java.util.zip.ZipEntry;
import java.util.zip.ZipInputStream;
import android.graphics.SurfaceTexture;
import android.media.MediaPlayer;
import android.view.Surface;

/** LNCT MainActivity: stock SDL flow + extractAsset helper. */
public class MainActivity extends org.haxe.lime.GameActivity {

	private static MainActivity instance;


	/** Stream-copy an APK asset to internal storage in 64KB chunks,
	 *  avoiding a 47MB allocation in the hxcpp GC heap (device crash:
	 *  AllocLarge -> GC marking corrupt BitmapData during extraction). */
	public static boolean extractAsset(String assetPath, String outPath) {
		if (instance == null) return false;
		try {
			File out = new File(outPath);
			File parent = out.getParentFile();
			if (parent != null && !parent.exists()) parent.mkdirs();
			InputStream in = instance.getAssets().open(assetPath);
			FileOutputStream fos = new FileOutputStream(out);
			byte[] buf = new byte[65536];
			int n;
			while ((n = in.read(buf)) > 0) fos.write(buf, 0, n);
			fos.close();
			in.close();
			Log.v("LNCT", "extractAsset done " + assetPath + " -> " + outPath + " (" + out.length() + " bytes)");
			return out.length() > 0;
		} catch (Exception e) {
			Log.e("LNCT", "extractAsset failed " + assetPath, e);
			return false;
		}
	}

	/** Stream-unzip a bundled APK asset into internal storage (64KB
	 *  chunks, Java heap only). Avoids reading the whole 125MB
	 *  lnct_mods.zip into the hxcpp GC heap on first launch. */
	public static boolean extractZipAsset(String assetPath, String outDir) {
		if (instance == null) return false;
		try {
			File base = new File(outDir);
			String basePath = base.getCanonicalPath();
			ZipInputStream zin = new ZipInputStream(instance.getAssets().open(assetPath));
			byte[] buf = new byte[65536];
			ZipEntry entry;
			int count = 0;
			while ((entry = zin.getNextEntry()) != null) {
				File out = new File(base, entry.getName());
				if (!out.getCanonicalPath().startsWith(basePath)) continue;
				if (entry.isDirectory()) { out.mkdirs(); continue; }
				File parent = out.getParentFile();
				if (parent != null && !parent.exists()) parent.mkdirs();
				FileOutputStream fos = new FileOutputStream(out);
				int n;
				while ((n = zin.read(buf)) > 0) fos.write(buf, 0, n);
				fos.close();
				count++;
			}
			zin.close();
			Log.v("LNCT", "extractZipAsset done " + count + " files -> " + outDir);
			return count > 0;
		} catch (Exception e) {
			Log.e("LNCT", "extractZipAsset failed " + assetPath, e);
			return false;
		}
	}

	public static synchronized void lnctLog(String msg) {
		Log.i("LNCT", msg);
		// External app-specific dir: no permission needed, readable by
		// the user via rish/Termux at
		// /sdcard/Android/data/com.frazerip.latenightcitytales/files/lnct.txt
		// (internal files/logs/lnct.txt gave permission denied).
		try {
			if (instance != null) {
				File dir = instance.getExternalFilesDir(null);
				if (dir != null) {
					if (!dir.exists()) dir.mkdirs();
					FileWriter w = new FileWriter(new File(dir, "lnct.txt"), true);
					w.write(System.currentTimeMillis() + " " + msg + "\n");
					w.flush(); w.close();
				}
			}
		} catch (Exception e) { Log.e("LNCT", "lnctLog file fail", e); }
	}


    // LNCT in-game video: MediaPlayer -> SurfaceTexture -> GL OES texture.
    private static MediaPlayer lnctPlayer;
    private static SurfaceTexture lnctTex;
    private static Surface lnctSurface;
    private static volatile int lnctVideoState = 0; //0 idle 1 playing 2 done 3 error
    private static final float[] lnctMatrix = new float[16];
    public static synchronized boolean startVideo(String path, int texId) {
        try {
            stopVideo();
            android.opengl.Matrix.setIdentityM(lnctMatrix, 0);
            lnctTex = new SurfaceTexture(texId);
            lnctSurface = new Surface(lnctTex);
            lnctPlayer = new MediaPlayer();
            lnctPlayer.setSurface(lnctSurface);
            lnctPlayer.setDataSource(path);
            lnctPlayer.setOnCompletionListener(mp -> lnctVideoState = 2);
            lnctPlayer.setOnErrorListener((mp,w,e) -> { lnctVideoState = 3; return true; });
            lnctPlayer.prepare();
            lnctPlayer.start();
            lnctVideoState = 1;
            lnctLog("video start " + path + " tex=" + texId);
            return true;
        } catch (Exception e) { Log.e("LNCT","startVideo fail",e); lnctVideoState=3; return false; }
    }
    public static synchronized void updateVideoTex() {
        try { if (lnctTex != null) { lnctTex.updateTexImage(); lnctTex.getTransformMatrix(lnctMatrix); } } catch (Exception e) {}
    }
    public static float videoMatrixElem(int i) { return (i>=0 && i<16) ? lnctMatrix[i] : 0f; }
    public static int pollVideoState() { return lnctVideoState; }
    public static synchronized void stopVideo() {
        try { if (lnctPlayer != null) { lnctPlayer.stop(); lnctPlayer.release(); } } catch (Exception e) {}
        try { if (lnctSurface != null) lnctSurface.release(); } catch (Exception e) {}
        try { if (lnctTex != null) lnctTex.release(); } catch (Exception e) {}
        lnctPlayer=null; lnctSurface=null; lnctTex=null; lnctVideoState=0;
    }

	@Override
	protected void onCreate(Bundle state) {
		instance = this;
		try { java.io.File d=getExternalFilesDir(null); if(d!=null){ if(!d.exists()) d.mkdirs(); new java.io.FileWriter(new java.io.File(d,"lnct.txt"),false).close(); } } catch(Exception e) {}
		lnctLog("onCreate v1.4.2 externalLogDir=" + getExternalFilesDir(null));
		super.onCreate(state);
	}

	@Override
	protected void onResume() { lnctLog("onResume");
		super.onResume();
	}

	/** LNCT: tombol back HP = Esc keyboard, jangan minimize game.
	 *
	 *  Kenapa override onBackPressed saja tidak cukup: KeyEvent BACK
	 *  diterima SDLSurface.onKey -> SDL native, lalu SDL memanggil
	 *  SDLActivity.pressBackButton() -> superOnBackPressed() yang
	 *  langsung memanggil Activity.onBackPressed(), MEM-BYPASS
	 *  override di MainActivity ini. Jadi BACK harus dicegat sebelum
	 *  sampai ke surface/SDL, di dispatchKeyEvent.
	 *
	 *  ESCAPE dikirim langsung ke SDL native (onNativeKeyDown/Up),
	 *  bukan KeyEvent sintetis lewat dispatchKeyEvent yang bergantung
	 *  fokus view/source dan bisa tidak sampai ke surface. Di Haxe,
	 *  ESCAPE terikat ke controls.BACK dan controls.PAUSE. */
	@Override
	public boolean dispatchKeyEvent(KeyEvent event) {
		if (event.getKeyCode() == KeyEvent.KEYCODE_BACK) {
			if (event.getAction() == KeyEvent.ACTION_DOWN && event.getRepeatCount() == 0) {
				lnctLog("back -> ESCAPE down");
				org.libsdl.app.SDLActivity.onNativeKeyDown(KeyEvent.KEYCODE_ESCAPE);
			} else if (event.getAction() == KeyEvent.ACTION_UP) {
				lnctLog("back -> ESCAPE up");
				org.libsdl.app.SDLActivity.onNativeKeyUp(KeyEvent.KEYCODE_ESCAPE);
			}
			return true; // konsumsi: jangan diteruskan ke SDL/framework
		}
		return super.dispatchKeyEvent(event);
	}

	/** Jalur cadangan bila framework tetap memanggil onBackPressed
	 *  (mis. gesture back): perlakukan sama, jangan super. */
	@Override
	public void onBackPressed() {
		lnctLog("onBackPressed -> ESCAPE");
		org.libsdl.app.SDLActivity.onNativeKeyDown(KeyEvent.KEYCODE_ESCAPE);
		org.libsdl.app.SDLActivity.onNativeKeyUp(KeyEvent.KEYCODE_ESCAPE);
	}

	@Override
	public void onWindowFocusChanged(boolean hasFocus) {
		super.onWindowFocusChanged(hasFocus);
	}
}
