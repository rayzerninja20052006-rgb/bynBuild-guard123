package com.example.secure_guard

import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import android.provider.Settings
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest

class MainActivity: FlutterActivity() {
 private val channel="secure_guard/native"
 private var nativeChannel: MethodChannel? = null
 private val prefs by lazy { getSharedPreferences("secure_guard", Context.MODE_PRIVATE) }
 override fun configureFlutterEngine(engine: FlutterEngine) { super.configureFlutterEngine(engine); nativeChannel=MethodChannel(engine.dartExecutor.binaryMessenger,channel); nativeChannel!!.setMethodCallHandler { call,result ->
  when(call.method){
   "getApps" -> { val pm=packageManager; val list=pm.getInstalledApplications(PackageManager.GET_META_DATA).filter{it.packageName!=packageName && pm.getLaunchIntentForPackage(it.packageName)!=null}.map{mapOf("package" to it.packageName,"label" to pm.getApplicationLabel(it).toString())}.sortedBy{it["label"].toString()}; result.success(list) }
   "getProtectedApps" -> result.success(prefs.getStringSet("protected", emptySet())?.toList()?: emptyList<String>())
   "setProtectedApps" -> { val l=(call.arguments as? List<String>) ?: emptyList(); prefs.edit().putStringSet("protected",l.toSet()).apply(); result.success(true) }
   "setCredential" -> { val type=call.argument<String>("type")!!;val value=call.argument<String>("value")!!;prefs.edit().putString("credential_type",type).putString("credential_hash",hash(value)).apply();result.success(true) }
   "hasCredential" -> result.success(prefs.contains("credential_hash"))
   "getCredentialType" -> result.success(prefs.getString("credential_type","pin"))
   "verifyCredential" -> {val type=call.argument<String>("type");val value=call.argument<String>("value")?:"";result.success(type==prefs.getString("credential_type","") && hash(value)==prefs.getString("credential_hash",null))}
   "isAccessibilityEnabled" -> result.success(isServiceEnabled())
   "openAccessibilitySettings" -> {startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS));result.success(true)}
   "getPendingLock" -> result.success(intent.getStringExtra("LOCK_PACKAGE"))
   "clearPendingLock" -> {val p=intent.getStringExtra("LOCK_PACKAGE");prefs.edit().putString("unlocked_package",p).apply();intent.removeExtra("LOCK_PACKAGE");result.success(true)}
   "lockDevice" -> {val d=getSystemService(Context.DEVICE_POLICY_SERVICE) as DevicePolicyManager;val c=ComponentName(this,GuardAdminReceiver::class.java);if(d.isAdminActive(c)){d.lockNow();result.success(true)}else{startActivity(Intent(DevicePolicyManager.ACTION_ADD_DEVICE_ADMIN).putExtra(DevicePolicyManager.EXTRA_DEVICE_ADMIN,c).putExtra(DevicePolicyManager.EXTRA_ADD_EXPLANATION,"السماح للتطبيق بقفل شاشة الهاتف"));result.error("ADMIN_REQUIRED","فعّل مسؤول الجهاز ثم أعد المحاولة",null)}}
   "biometric" -> biometric(result)
   else -> result.notImplemented()
  }
 } }
 private fun hash(v:String)=MessageDigest.getInstance("SHA-256").digest(v.toByteArray()).joinToString(""){"%02x".format(it)}
 private fun isServiceEnabled():Boolean { val enabled=Settings.Secure.getString(contentResolver,Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES)?:return false;return enabled.contains("$packageName/${AppLockService::class.java.name}") }
 private fun biometric(result:MethodChannel.Result){val executor=ContextCompat.getMainExecutor(this);val prompt=BiometricPrompt(this,executor,object:BiometricPrompt.AuthenticationCallback(){override fun onAuthenticationSucceeded(r:BiometricPrompt.AuthenticationResult){result.success(true)};override fun onAuthenticationError(code:Int,msg:CharSequence){result.error("BIOMETRIC",msg.toString(),null)};override fun onAuthenticationFailed(){}});val info=BiometricPrompt.PromptInfo.Builder().setTitle("التحقق من الهوية").setSubtitle("استخدم بصمة الإصبع أو وسيلة المصادقة المدعومة").setNegativeButtonText("إلغاء").build();prompt.authenticate(info)}
 override fun onNewIntent(intent:Intent){super.onNewIntent(intent);setIntent(intent); intent.getStringExtra("LOCK_PACKAGE")?.let { nativeChannel?.invokeMethod("lockRequested",it) }}
}
