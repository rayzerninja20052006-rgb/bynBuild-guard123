package com.example.secure_guard
import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.content.Intent
import android.view.accessibility.AccessibilityEvent

class AppLockService: AccessibilityService(){
 private var lastPackage=""
 override fun onAccessibilityEvent(event:AccessibilityEvent?){if(event?.eventType!=AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED)return
  val pkg=event.packageName?.toString()?:return
  if(pkg==packageName){lastPackage=pkg;return}
  val p=getSharedPreferences("secure_guard",Context.MODE_PRIVATE);val protected=p.getStringSet("protected",emptySet())?:emptySet();val unlocked=p.getString("unlocked_package","")?:""
  if(pkg==lastPackage)return
  lastPackage=pkg
  if(pkg in protected && pkg!=unlocked && p.contains("credential_hash")){
   val i=packageManager.getLaunchIntentForPackage(packageName)?:return;i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP);i.putExtra("LOCK_PACKAGE",pkg);startActivity(i)
  }else if(pkg!=unlocked){p.edit().remove("unlocked_package").apply()}
 }
 override fun onInterrupt(){}
}
