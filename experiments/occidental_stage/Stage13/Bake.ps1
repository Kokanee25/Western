param([string]$Python="$HOME/projects/coat-runtime/Scripts/python.exe",[switch]$Audit)
$ErrorActionPreference='Stop'
$original=$env:OPENBLAS_NUM_THREADS
$omp=$env:OMP_NUM_THREADS
if (Test-Path "$PSScriptRoot/../Restore-Motion.ps1") { & "$PSScriptRoot/../Restore-Motion.ps1" -Stage Stage12 }
Push-Location $PSScriptRoot
try {
    if (!(Test-Path ../Stage12/wool.bin)) {throw 'Keep the original Stage12 folder alongside Stage13 to rebuild.'}
    $engine='..\Gore01\engine\Godot_v4.8-stable_win64_console.exe'
    if (!(Test-Path -LiteralPath $engine)) { $engine='godot.exe' }
    if (!(Test-Path -LiteralPath $Python)) { $Python='python.exe' }
    $env:OPENBLAS_NUM_THREADS='1'
    $env:OMP_NUM_THREADS='1'
    function Invoke-CoatAnalysis([string[]]$Options) {
        & $Python -u @Options
        if($LASTEXITCODE){throw "Failed to run $Options"}
    }
    & $engine --headless --path . --audio-driver Dummy --log-file "$PWD/export.log" --script extract.gd -- export
    if($LASTEXITCODE -or !(Select-String -Path export.log -Pattern '^POSES PASS' -Quiet)){throw 'Pose export failed'}
    Invoke-CoatAnalysis @('shrug.py')
    Invoke-CoatAnalysis @('fair.py')
    Invoke-CoatAnalysis @('contact.py')
    if ($Audit) {
        Invoke-CoatAnalysis @('measure.py','../Stage12/wool.bin','before')
        Invoke-CoatAnalysis @('measure.py','wool.bin','after')
        Invoke-CoatAnalysis @('report.py')
        & $engine --headless --path . --audio-driver Dummy --log-file "$PWD/midpoint.log" --script extract.gd -- export midpoint
        if($LASTEXITCODE -or !(Select-String -Path midpoint.log -Pattern '^POSES PASS' -Quiet)){throw 'Subframe export failed'}
        Invoke-CoatAnalysis @('measure.py','wool.bin','midpoint')
    }
} finally {
    $env:OPENBLAS_NUM_THREADS=$original
    $env:OMP_NUM_THREADS=$omp
    Pop-Location
}
