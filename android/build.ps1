# يبني رصيد.apk دون Gradle باستخدام أدوات Android SDK مباشرة
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$sdk  = "$env:LOCALAPPDATA\Android\Sdk"
$bt   = "$sdk\build-tools\36.0.0"
$jar  = "$sdk\platforms\android-36\android.jar"
$web  = Join-Path $root '..'
$out  = "$root\build"
Remove-Item -Recurse -Force $out -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force "$out\assets","$out\gen","$out\obj","$out\dex","$out\res\mipmap-xxxhdpi","$out\res\mipmap-xxhdpi" | Out-Null

# أصول الويب (دون ملفات PWA غير اللازمة داخل التطبيق)
Copy-Item "$web\index.html" "$out\assets\"
Copy-Item -Recurse "$web\fonts" "$out\assets\fonts"
# الموارد
Copy-Item -Recurse "$root\res\*" "$out\res\"
Copy-Item "$web\icon-192.png" "$out\res\mipmap-xxxhdpi\ic_launcher.png"
Copy-Item "$web\icon-180.png" "$out\res\mipmap-xxhdpi\ic_launcher.png"

& "$bt\aapt2.exe" compile --dir "$out\res" -o "$out\res.zip"; if($LASTEXITCODE){throw 'aapt2 compile'}
& "$bt\aapt2.exe" link -I $jar --manifest "$root\AndroidManifest.xml" -A "$out\assets" -o "$out\base.apk" --java "$out\gen" --min-sdk-version 24 --target-sdk-version 35 "$out\res.zip"; if($LASTEXITCODE){throw 'aapt2 link'}

$src = @(Get-ChildItem -Recurse "$root\src","$out\gen" -Filter *.java | % FullName)
& javac --release 11 -encoding UTF-8 -classpath $jar -d "$out\obj" @src; if($LASTEXITCODE){throw 'javac'}
$cls = @(Get-ChildItem -Recurse "$out\obj" -Filter *.class | % FullName)
& "$bt\d8.bat" --release --min-api 24 --lib $jar --output "$out\dex" @cls; if($LASTEXITCODE){throw 'd8'}

Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$z = [IO.Compression.ZipFile]::Open("$out\base.apk", 'Update')
[void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($z, "$out\dex\classes.dex", 'classes.dex')
$z.Dispose()

& "$bt\zipalign.exe" -f -p 4 "$out\base.apk" "$out\aligned.apk"; if($LASTEXITCODE){throw 'zipalign'}
$ks = "$root\rasid.keystore"
if(!(Test-Path $ks)){ & keytool -genkeypair -keystore $ks -alias rasid -keyalg RSA -keysize 2048 -validity 10000 -storepass rasid123 -keypass rasid123 -dname "CN=Rasid, O=Rasid, C=SA"; if($LASTEXITCODE){throw 'keytool'} }
& "$bt\apksigner.bat" sign --ks $ks --ks-pass pass:rasid123 --ks-key-alias rasid --out "$root\rasid.apk" "$out\aligned.apk"; if($LASTEXITCODE){throw 'apksigner'}
& "$bt\apksigner.bat" verify --verbose "$root\rasid.apk"
Get-Item "$root\rasid.apk" | Select Name, Length

