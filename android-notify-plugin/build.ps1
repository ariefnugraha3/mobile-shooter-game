$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$androidJar = "$env:LOCALAPPDATA\Android\Sdk\platforms\android-36\android.jar"
$godotZip = "$env:APPDATA\Godot\export_templates\4.7.2.stable\android_source.zip"
$outAar = Join-Path $root "..\mobile-shooter-game\addons\oneboxx_notify\bin\OneBoxxNotify.aar"

$jdkBin = "C:\Program Files\Eclipse Adoptium\jdk-21.0.7.6-hotspot\bin"
$javac = if (Test-Path "$jdkBin\javac.exe") { "$jdkBin\javac.exe" } else { (Get-Command javac).Source }
$jar = if (Test-Path "$jdkBin\jar.exe") { "$jdkBin\jar.exe" } else { (Get-Command jar).Source }

$work = Join-Path $env:TEMP "oneboxx_notify_build"
if (Test-Path $work) { Remove-Item $work -Recurse -Force }
New-Item -ItemType Directory -Force -Path "$work\classes", "$work\aar\res\drawable" | Out-Null

# Extract Godot's classes.jar from godot-lib.template_release.aar inside android_source.zip
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [System.IO.Compression.ZipFile]::OpenRead($godotZip)
try {
    $entry = $zip.GetEntry("libs/release/godot-lib.template_release.aar")
    $godotAar = "$work\godot-lib.aar"
    [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $godotAar, $true)
} finally {
    $zip.Dispose()
}

$azip = [System.IO.Compression.ZipFile]::OpenRead($godotAar)
try {
    $jentry = $azip.GetEntry("classes.jar")
    $godotJar = "$work\godot-classes.jar"
    [System.IO.Compression.ZipFileExtensions]::ExtractToFile($jentry, $godotJar, $true)
} finally {
    $azip.Dispose()
}

$sources = Get-ChildItem -Path "$root\src" -Recurse -Filter "*.java" | ForEach-Object { $_.FullName }
& $javac --release 17 -cp "$androidJar;$godotJar" -d "$work\classes" @sources
if ($LASTEXITCODE -ne 0) { throw "javac failed ($LASTEXITCODE)" }

& $jar cf "$work\aar\classes.jar" -C "$work\classes" .
if ($LASTEXITCODE -ne 0) { throw "jar failed ($LASTEXITCODE)" }

Copy-Item "$root\AndroidManifest.xml" "$work\aar\AndroidManifest.xml" -Force
Copy-Item "$root\res\drawable\ic_oneboxx_notify.xml" "$work\aar\res\drawable\ic_oneboxx_notify.xml" -Force
[System.IO.File]::WriteAllText("$work\aar\R.txt", "int drawable ic_oneboxx_notify 0x0`n", (New-Object System.Text.UTF8Encoding($false)))

New-Item -ItemType Directory -Force -Path (Split-Path $outAar) | Out-Null
if (Test-Path $outAar) { Remove-Item $outAar -Force }
[System.IO.Compression.ZipFile]::CreateFromDirectory("$work\aar", $outAar)
Remove-Item $work -Recurse -Force

$info = Get-Item $outAar
Write-Host "BUILT_AAR=$($info.FullName) ($($info.Length) bytes)"
