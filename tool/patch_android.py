"""flutter create sonrası Android ayarlarını otomatik yapar:
- core library desugaring (flutter_local_notifications için)
- bildirim / internet / açılışta alarm izinleri ve alıcılar
- release derlemede bildirim sınıflarının küçültülmemesi (proguard)
- uygulama adı "Green Life"
"""
import pathlib
import re
import shutil
import sys

root = pathlib.Path("android/app")
kts = root / "build.gradle.kts"
groovy = root / "build.gradle"
manifest = root / "src/main/AndroidManifest.xml"

DESUGAR = "com.android.tools:desugar_jdk_libs:2.1.4"


SIGN_GROOVY = """    signingConfigs {
        debug {
            storeFile file('greenlife-test.keystore')
            storePassword 'android'
            keyAlias 'androiddebugkey'
            keyPassword 'android'
        }
    }

    buildTypes {"""

SIGN_KTS = """    signingConfigs {
        getByName("debug") {
            storeFile = file("greenlife-test.keystore")
            storePassword = "android"
            keyAlias = "androiddebugkey"
            keyPassword = "android"
        }
    }

    buildTypes {"""


def patch_signing(p, s):
    """Sabit test anahtarı: her derlemede aynı SHA-1 (Google girişi için gerekli)."""
    shutil.copy("tool/debug.keystore", root / "greenlife-test.keystore")
    if "greenlife-test.keystore" in s:
        return s
    sign = SIGN_KTS if p.suffix == ".kts" else SIGN_GROOVY
    if "buildTypes {" not in s:
        sys.exit("buildTypes bulunamadı")
    return s.replace("    buildTypes {", sign, 1)


def patch_gradle():
    if kts.exists():
        p, s = kts, kts.read_text()
        if "isCoreLibraryDesugaringEnabled" not in s:
            s = re.sub(r"compileOptions\s*\{", "compileOptions {\n        isCoreLibraryDesugaringEnabled = true", s, count=1)
            s = re.sub(
                r'(signingConfig\s*=\s*signingConfigs\.getByName\("debug"\))',
                r'\1\n            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")',
                s,
                count=1,
            )
            s += f'\ndependencies {{\n    coreLibraryDesugaring("{DESUGAR}")\n}}\n'
    elif groovy.exists():
        p, s = groovy, groovy.read_text()
        if "coreLibraryDesugaringEnabled" not in s:
            s = re.sub(r"compileOptions\s*\{", "compileOptions {\n        coreLibraryDesugaringEnabled true", s, count=1)
            s = re.sub(
                r"(signingConfig\s*=?\s*signingConfigs\.debug)",
                r"\1\n            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'",
                s,
                count=1,
            )
            s += f"\ndependencies {{\n    coreLibraryDesugaring '{DESUGAR}'\n}}\n"
    else:
        sys.exit("build.gradle bulunamadı")
    if "desugaring" not in s.lower():
        sys.exit("desugaring eklenemedi")
    # Yeni eklentiler (androidx) Android SDK 35 ile derlenmeyi istiyor.
    s = re.sub(r"compileSdk(Version)?\s*=?\s*flutter\.compileSdkVersion", "compileSdk = 35" if p.suffix == ".kts" else "compileSdk 35", s)
    s = patch_signing(p, s)
    p.write_text(s)
    print("gradle düzenlendi:", p)


def patch_manifest():
    s = manifest.read_text()
    perms = (
        '\n    <uses-permission android:name="android.permission.INTERNET"/>'
        '\n    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>'
        '\n    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED"/>'
        '\n    <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>'
        '\n    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>'
    )
    if "POST_NOTIFICATIONS" not in s:
        s = re.sub(r"(<manifest[^>]*>)", r"\1" + perms, s, count=1)
    receivers = """
        <receiver android:exported="false"
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false"
            android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
            </intent-filter>
        </receiver>
    """
    if "ScheduledNotificationReceiver" not in s:
        s = s.replace("</application>", receivers + "</application>", 1)
    queries = """
    <queries>
        <intent>
            <action android:name="android.intent.action.VIEW" />
            <data android:scheme="https" />
        </intent>
    </queries>
"""
    if "android.intent.action.VIEW" not in s.split("<application")[0] and "<queries>" not in s:
        s = s.replace("</manifest>", queries + "</manifest>", 1)
    elif "<queries>" in s and 'android:scheme="https"' not in s:
        s = s.replace("<queries>", "<queries>\n        <intent>\n            <action android:name=\"android.intent.action.VIEW\" />\n            <data android:scheme=\"https\" />\n        </intent>", 1)
    s = s.replace('android:label="green_life"', 'android:label="Green Life"')
    manifest.write_text(s)
    print("manifest düzenlendi")


def write_proguard():
    (root / "proguard-rules.pro").write_text(
        "-keep class com.dexterous.** { *; }\n"
        "-keep class com.google.gson.** { *; }\n"
        "-keepattributes Signature\n"
        "-keepattributes *Annotation*\n"
        "-dontwarn com.google.android.play.core.**\n"
    )


def copy_icons():
    """Flutter logosu yerine Green Life simgesi (tool/icon/make_icon.py ile üretildi)."""
    src = pathlib.Path("tool/icon/res")
    dst = root / "src/main/res"
    for f in src.rglob("*"):
        if f.is_file():
            out = dst / f.relative_to(src)
            out.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(f, out)
    print("uygulama simgesi kopyalandı")


MAIN_ACTIVITY = """package com.greenlife.green_life

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val manager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "green_life/light")
            .setStreamHandler(object : EventChannel.StreamHandler {
                private var listener: SensorEventListener? = null

                override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                    val sensor = manager.getDefaultSensor(Sensor.TYPE_LIGHT)
                    if (sensor == null) {
                        events.error("no-sensor", "Işık sensörü yok", null)
                        return
                    }
                    listener = object : SensorEventListener {
                        override fun onSensorChanged(e: SensorEvent) = events.success(e.values[0].toDouble())
                        override fun onAccuracyChanged(s: Sensor?, a: Int) {}
                    }
                    manager.registerListener(listener, sensor, SensorManager.SENSOR_DELAY_UI)
                }

                override fun onCancel(arguments: Any?) {
                    listener?.let { manager.unregisterListener(it) }
                    listener = null
                }
            })
    }
}
"""


def write_activity():
    """Işık ölçer için sensör kanalı (ek paket gerekmez)."""
    p = root / "src/main/kotlin/com/greenlife/green_life/MainActivity.kt"
    if not p.exists():
        sys.exit("MainActivity.kt bulunamadı")
    p.write_text(MAIN_ACTIVITY)
    print("MainActivity yazıldı")


patch_gradle()
write_activity()
patch_manifest()
write_proguard()
copy_icons()
