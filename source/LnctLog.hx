package;
class LnctLog {
 static var jniLog:Dynamic=null;
 public static function log(msg:String):Void {
  #if android
  try { if(jniLog==null) jniLog=lime.system.JNI.createStaticMethod('com/frazerip/latenightcitytales/MainActivity','lnctLog','(Ljava/lang/String;)V'); if(jniLog!=null) jniLog(msg); } catch(e:Dynamic) { lime.utils.Log.println('[LNCT] JNI fail '+Std.string(e)); }
  try { var dir=SUtil.getPath()+'logs'; if(!sys.FileSystem.exists(dir)) sys.FileSystem.createDirectory(dir); var f=sys.io.File.append(dir+'/lnct.txt',false); f.writeString(Date.now().toString()+' '+msg+'\n'); f.close(); } catch(e:Dynamic) {}
  #end
  lime.utils.Log.println('[LNCT] '+msg);
 }
}
