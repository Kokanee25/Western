param([switch]$Rebake,[string]$Python="$HOME/projects/coat-runtime/Scripts/python.exe")
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    $engine = '..\Gore01\engine\Godot_v4.8-stable_win64_console.exe'
    if (!(Test-Path -LiteralPath $engine)) { $engine='godot.exe' }
    if (!(Test-Path -LiteralPath $Python)) { $Python='python.exe' }
    function Save-ContactReport([string]$Mode, [string]$Label) {
        & $engine --headless --path . --log-file "$PWD/$Mode.log" --script contact_dump.gd -- $Mode
        if ($LASTEXITCODE -or !(Select-String -Path "$Mode.log" -Pattern '^DUMP PASS' -Quiet)) { throw "Missing $Mode geometry" }
        & $Python -u contacts.py $Label
        if ($LASTEXITCODE) { throw "Check $Label.csv for contacts or inspect the Python error" }
    }
    if($Rebake){Save-ContactReport 'baseline' 'before'}
    Save-ContactReport 'verify' 'after'
} finally {Pop-Location}
