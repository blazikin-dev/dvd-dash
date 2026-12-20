# Run in a fresh checkout with PowerShell 7 on Windows x64.
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)
$work = New-Item -ItemType Directory -Path (Join-Path ([IO.Path]::GetTempPath()) ("dvd-dash-" + [guid]::NewGuid()))
function Get-VerifiedDownload($Url, $Path, $Digest) {
    curl.exe --fail --silent --show-error --location --retry 3 --output $Path $Url
    if ($LASTEXITCODE -ne 0 -or (Get-FileHash -LiteralPath $Path).Hash -ne $Digest) {
        throw "Download or SHA-256 verification failed for $Url"
    }
}

$archive = Join-Path $work 'editor.zip'
Get-VerifiedDownload 'https://cdn.blazium.app/release/0.9.83/BlaziumEditor_v0.9.83_windows.64bit.zip' $archive 'CC044A02FF699CD8D174C26234BF76982FE353374790F74C402F049FB422CEA9'
Expand-Archive -LiteralPath $archive -DestinationPath "$work/editor"
$editor = "$work/editor/BlaziumEditor_v0.9.83_windows.64bit.console.exe"
$template = 'template/windows_release_x86_64.screensaver.exe'
Get-VerifiedDownload "https://github.com/blazikin-dev/dvd-dash/releases/download/toolchain-0.9.0/windows_release_x86_64.screensaver.exe" "$work/template.exe" 'C30099A0CF6BDBABEB86B8E1D9B8A201DCC5B2C0DC492E6A09B08799E5CF0ACE'
Copy-Item "$work/template.exe" $template
$saver = 'output/DVD Dash.scr'
if (Test-Path -LiteralPath $saver) { throw 'Build from a fresh checkout without an existing export.' }
& $editor --headless --import
if ($LASTEXITCODE -ne 0) { throw 'Blazium import failed' }
& $editor --headless --export-release 'DVD Dash'
if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $saver)) { throw 'Screensaver export failed' }
if ((Get-Item $saver).Length -le (Get-Item $template).Length) { throw 'Missing embedded project data' }

$package = New-Item -ItemType Directory -Path "$work/package"
Copy-Item -LiteralPath $saver, 'template/Blazium-COPYRIGHT.txt', 'template/Blazium-LICENSE.txt' -Destination $package
@"
DVD DASH  /  Windows x64  /  by Blazikin

Extract the ZIP before launching DVD Dash.scr. Move the mouse or press a key to exit.
To install, right-click DVD Dash.scr, choose Install, then set the idle time and click Apply.
On Windows 11, Install may appear under Show more options.

https://github.com/blazikin-dev/dvd-dash
"@ | Set-Content -Encoding utf8NoBOM "$package/Start Here.txt"
$dist = New-Item -ItemType Directory -Force -Path 'output/release'
$zip = 'DVD-Dash-Windows-x64.zip'
Compress-Archive -Path "$package/*" -DestinationPath "$dist/$zip" -Force
$hash = (Get-FileHash "$dist/$zip").Hash.ToLowerInvariant()
"$hash  $zip" | Set-Content -Encoding ascii "$dist/$zip.sha256"
Copy-Item '.github/media/DVD-Dash-60s.mp4' $dist
