from pathlib import Path
p=Path('android/app/src/main/AndroidManifest.xml')
s=p.read_text()
s=s.replace('<manifest xmlns:android="http://schemas.android.com/apk/res/android">','<manifest xmlns:android="http://schemas.android.com/apk/res/android">\n    <uses-permission android:name="android.permission.USE_BIOMETRIC" />')
s=s.replace('<application','<application',1)
insert='''
        <service android:name="com.example.secure_guard.AppLockService" android:permission="android.permission.BIND_ACCESSIBILITY_SERVICE" android:exported="true">
            <intent-filter><action android:name="android.accessibilityservice.AccessibilityService" /></intent-filter>
            <meta-data android:name="android.accessibilityservice" android:resource="@xml/app_lock_accessibility" />
        </service>
        <receiver android:name="com.example.secure_guard.GuardAdminReceiver" android:permission="android.permission.BIND_DEVICE_ADMIN" android:exported="true">
            <meta-data android:name="android.app.device_admin" android:resource="@xml/device_admin" />
            <intent-filter><action android:name="android.app.action.DEVICE_ADMIN_ENABLED" /></intent-filter>
        </receiver>
'''
s=s.replace('</application>',insert+'    </application>')
p.write_text(s)
# Ensure generated app module has AndroidX biometric
p=Path('android/app/build.gradle.kts')
if p.exists():
 s=p.read_text(); s=s.replace('dependencies {','dependencies {\n    implementation("androidx.biometric:biometric:1.1.0")',1); p.write_text(s)
else:
 p=Path('android/app/build.gradle'); s=p.read_text(); s=s.replace('dependencies {','dependencies {\n    implementation "androidx.biometric:biometric:1.1.0"',1); p.write_text(s)
