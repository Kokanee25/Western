param([string]$Python="$HOME/projects/coat-runtime/Scripts/python.exe",[switch]$Audit)
$ErrorActionPreference='Stop'
$threads=$env:OPENBLAS_NUM_THREADS
$omp=$env:OMP_NUM_THREADS
Push-Location $PSScriptRoot
try {
    $engine='..\Gore01\engine\Godot_v4.8-stable_win64_console.exe'
    if (!(Test-Path -LiteralPath $engine)) { $engine='godot.exe' }
    if (!(Test-Path -LiteralPath $Python)) { $Python='python.exe' }
    $env:OPENBLAS_NUM_THREADS='1'
    $env:OMP_NUM_THREADS='1'
    function Save-CoatMotion([string[]]$Options) {
        & $engine --headless --path . --audio-driver Dummy --log-file "$PWD/export.log" --script extract.gd -- export @Options
        if($LASTEXITCODE -or !(Select-String -Path export.log -Pattern '^POSES PASS' -Quiet)){throw 'Pose export failed'}
    }
    function Invoke-CoatAnalysis([string[]]$Options) {
        & $Python -u @Options
        if($LASTEXITCODE){throw "Failed to run $Options"}
    }
    Save-CoatMotion @()
    Invoke-CoatAnalysis @('wool.py')
    Copy-Item -LiteralPath wool.bin -Destination work/drape.bin -Force
    Invoke-CoatAnalysis @('finish.py')
    Copy-Item -LiteralPath wool.bin -Destination work/finish.bin -Force
    Invoke-CoatAnalysis @('settle.py')
    Invoke-CoatAnalysis @('cuff.py')
    Invoke-CoatAnalysis @('waist.py')
    if ($Audit) {
        Save-CoatMotion @('legacy')
        Invoke-CoatAnalysis @('audit.py','baseline')
        Invoke-CoatAnalysis @('audit.py','corrected')
        Invoke-CoatAnalysis @('quality.py')
    }
} finally {
    $env:OPENBLAS_NUM_THREADS=$threads
    $env:OMP_NUM_THREADS=$omp
    Pop-Location
}
