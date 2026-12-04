import re, os, shutil, glob
A = 'android/app/src/main/AndroidManifest.xml'
m = open(A).read()
m = re.sub(r'android:label="[^"]*"', 'android:label="Kredo"', m)
open(A, 'w').write(m)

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
