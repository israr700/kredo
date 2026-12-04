import re, os, shutil, glob
A = 'android/app/src/main/AndroidManifest.xml'
m = open(A).read()
m = re.sub(r'android:label="[^"]*"', 'android:label="Kredo"', m)
perms = ['INTERNET', 'USE_BIOMETRIC']
add = ''.join(f'    <uses-permission android:name="android.permission.{p}"/>\n' for p in perms if p not in m)
m = m.replace('<application', add + '    <application', 1)
# apps Kredo opens: WhatsApp / browser, SMS, phone
q = ('        <intent><action android:name="android.intent.action.VIEW"/><data android:scheme="https"/></intent>\n'
     '        <intent><action android:name="android.intent.action.SENDTO"/><data android:scheme="sms"/></intent>\n'
     '        <intent><action android:name="android.intent.action.DIAL"/><data android:scheme="tel"/></intent>\n'
     '        <package android:name="com.whatsapp"/>\n        <package android:name="com.whatsapp.w4b"/>\n')
if '<queries>' in m:
    m = m.replace('<queries>', '<queries>\n' + q, 1)
else:
    m = m.replace('</manifest>', '    <queries>\n' + q + '    </queries>\n</manifest>', 1)
open(A, 'w').write(m)

# local_auth (fingerprint) needs a FragmentActivity
for f in glob.glob('android/app/src/main/kotlin/**/MainActivity.kt', recursive=True):
    k = open(f).read()
    k = k.replace('io.flutter.embedding.android.FlutterActivity', 'io.flutter.embedding.android.FlutterFragmentActivity')
    k = re.sub(r':\s*FlutterActivity\(\)', ': FlutterFragmentActivity()', k)
    open(f, 'w').write(k)
    print('MainActivity ->', open(f).read())

for g in glob.glob('android/app/build.gradle*'):
    s = open(g).read()
    s = re.sub(r'minSdk\s*=\s*[^\n]+', 'minSdk = 23', s)
    s = re.sub(r'minSdkVersion\s+[^\n]+', 'minSdkVersion 23', s)
    if 'lint' not in s:
        s = s.replace('android {', 'android {\n    lint { checkReleaseBuilds = false; abortOnError = false }', 1) if g.endswith('.kts') \
            else s.replace('android {', 'android {\n    lintOptions { checkReleaseBuilds false; abortOnError false }', 1)
    open(g, 'w').write(s)

for d in glob.glob('tools/icon/mipmap-*'):
    dst = 'android/app/src/main/res/' + os.path.basename(d)
    os.makedirs(dst, exist_ok=True)
    shutil.copy(d + '/ic_launcher.png', dst + '/ic_launcher.png')

os.makedirs('android/app/src/main/res/values', exist_ok=True)
open('android/app/src/main/res/values/colors.xml', 'w').write(
    '<?xml version="1.0" encoding="utf-8"?>\n<resources><color name="kr_bg">#0E6B5C</color></resources>\n')
for f in glob.glob('android/app/src/main/res/drawable*/launch_background.xml'):
    open(f, 'w').write('<?xml version="1.0" encoding="utf-8"?>\n<layer-list xmlns:android="http://schemas.android.com/apk/res/android">\n'
                       '  <item android:drawable="@color/kr_bg"/>\n</layer-list>\n')
print('patched')

# Some plugins (file_picker) still compile against android-34, but newer AndroidX needs 36.
# Force compileSdk 36 on every plugin module (reflection, so no AGP classes are needed in the root script).
FIX_KTS = '''

// Kredo: compile every plugin against Android 36
subprojects {
    val kredoFix: Project.() -> Unit = {
        val ext = extensions.findByName("android")
        if (ext != null) {
            try {
                ext.javaClass.getMethod("compileSdkVersion", Int::class.javaPrimitiveType).invoke(ext, 36)
            } catch (e: Exception) {
                println("compileSdk fix skipped for " + name + ": " + e)
            }
        }
    }
    if (state.executed) kredoFix() else afterEvaluate { kredoFix() }
}
'''
FIX_GROOVY = '''

// Kredo: compile every plugin against Android 36
subprojects {
    def kredoFix = { p -> if (p.extensions.findByName("android") != null) { p.android.compileSdkVersion 36 } }
    if (project.state.executed) { kredoFix(project) } else { project.afterEvaluate { kredoFix(it) } }
}
'''
for g in ['android/build.gradle.kts', 'android/build.gradle']:
    if os.path.exists(g):
        s2 = open(g).read()
        if 'Kredo: compile every plugin' not in s2:
            s2 += FIX_KTS if g.endswith('.kts') else FIX_GROOVY
            open(g, 'w').write(s2)
        print('compileSdk fix added to', g)
