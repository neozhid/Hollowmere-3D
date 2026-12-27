$ErrorActionPreference='Stop'
Set-Location -LiteralPath (Split-Path -Path $PSScriptRoot -Parent)
$compiler=Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
$common=@('/nologo','/target:winexe','/platform:x64','/codepage:65001','/optimize+','/win32icon:windows\Hollowmere.ico','/reference:System.Windows.Forms.dll','/reference:System.Drawing.dll')
& $compiler @common /out:windows\Hollowmere.exe packaging\Launch.cs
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
& $compiler @common /reference:System.IO.Compression.dll /resource:payload.zip,game.zip /resource:windows\crest.png,crest.png /out:Hollowmere_Setup_0.3.exe packaging\Setup.cs
if($LASTEXITCODE -ne 0){throw "Cannot compile the setup."}
Get-Item -LiteralPath 'Hollowmere_Setup_0.3.exe' | Select-Object Name,Length

