# Builds SameSheet.apk next to this file. Caches stay on drive D, because C is nearly full.
$ErrorActionPreference = 'Stop'
$flutter = 'D:\flutter\flutter_windows_3.41.9-stable\flutter\bin\flutter.bat'
New-Item -ItemType Directory -Force D:\Android\gradle, D:\Android\tmp | Out-Null
$env:GRADLE_USER_HOME = 'D:\Android\gradle'
# Java opens its internal sockets here; the default temp folder does not always allow it.
$env:JAVA_TOOL_OPTIONS = '-Djdk.net.unixdomain.tmpdir=D:\Android\tmp'
Set-Location $PSScriptRoot
& $flutter build apk --release --target-platform 'android-arm,android-arm64'
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
Copy-Item build\app\outputs\flutter-apk\app-release.apk SameSheet.apk -Force
Get-Item SameSheet.apk | Select-Object FullName, Length | Format-List
