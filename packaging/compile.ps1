$ErrorActionPreference='Stop'
Set-Location -LiteralPath (Split-Path -Path $PSScriptRoot -Parent)
$compiler=Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$config=Get-Content -LiteralPath 'Hollowmere\project.godot' -Raw
if ($config -notmatch 'config/version="(\d+\.\d+)\.\d+"') { throw 'Missing version' }
$edition=$Matches[1]
$setup="Hollowmere_Setup_$edition.exe"
$meta="windows\Release.generated.cs"
Set-Content -LiteralPath $meta -Value ('internal static class Release { public const string Version="'+$edition+'"; }') -Encoding ASCII
$common=@('/nologo','/target:winexe','/platform:x64','/codepage:65001','/optimize+','/win32icon:windows\Hollowmere.ico','/reference:System.Windows.Forms.dll','/reference:System.Drawing.dll')
& $compiler @common /out:windows\Hollowmere.exe packaging\Launch.cs $meta
if($LASTEXITCODE -ne 0){throw "Cannot compile the launcher."}
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$dest=Join-Path $PWD 'payload.zip'
$zip=[System.IO.Compression.ZipFile]::Open($dest,[System.IO.Compression.ZipArchiveMode]::Create)
try {
    foreach($key in 'Hollowmere.exe','Hollowmere.ico','Game/Hollowmere.exe','Game/Hollowmere.pck','GODOT_LICENSE.txt','START_UA.txt','PROJECT_STATUS.md'){
        $source=Join-Path (Join-Path $PWD 'windows') $key
        [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip,$source,$key,[System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
    }
} finally { $zip.Dispose() }
& $compiler @common /reference:System.IO.Compression.dll /resource:payload.zip,game.zip /resource:windows\crest.png,crest.png "/out:$setup" packaging\Setup.cs $meta
if($LASTEXITCODE -ne 0){throw "Cannot compile the setup."}
Get-Item -LiteralPath $setup | Select-Object Name,Length

