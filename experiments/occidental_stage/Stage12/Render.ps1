param([string]$OutputDir='.')
$ErrorActionPreference='Stop'
if (Test-Path "$PSScriptRoot/../Restore-Motion.ps1") { & "$PSScriptRoot/../Restore-Motion.ps1" -Stage Stage12 }
Push-Location $PSScriptRoot
try {
    $engine='..\Gore01\engine\Godot_v4.8-stable_win64_console.exe'
    if (!(Test-Path -LiteralPath $engine)) { $engine='godot.exe' }
    foreach($take in 'performance','reference','elbow'){
        $options=@('film')
        if ($take -ne 'performance') { $options+='detail' }
        if ($take -eq 'reference') { $options+='legacy' }
        & $engine --windowed --resolution 1280x720 --audio-driver Dummy --disable-vsync --path . --log-file "$PWD/$take.log" -- @options
        if ($LASTEXITCODE -or !(Select-String -Path "$take.log" -Pattern '^PASS$' -Quiet) -or (Select-String -Path "$take.log" -Pattern 'ERROR:' -Quiet)) {throw "Check $take.log"}
    }
    & .\Encode.ps1 -OutputDir $OutputDir
} finally {Pop-Location}
