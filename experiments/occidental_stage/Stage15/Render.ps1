param(
    [string]$Engine='..\Gore01\engine\Godot_v4.8-stable_win64_console.exe',
    [switch]$TestOnly,
    [string]$OutputDir='renders'
)
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
$prevUser=$env:APPDATA
$prevLocal=$env:LOCALAPPDATA
try {
    $env:APPDATA=(New-Item -ItemType Directory -Force -Path '.test-user').FullName
    $env:LOCALAPPDATA=$env:APPDATA
    function Invoke-SheetScene([string]$Name,[string[]]$Options) {
        $log=Join-Path $PWD "$Name.log"
        & $Engine --path . --log-file $log --quit-after 1500 @Options
        if($LASTEXITCODE -or !(Select-String -Path $log -Pattern 'PASS$' -Quiet)){throw "Check $log"}
    }
    Invoke-SheetScene 'verify' @('--headless','--','test')
    Invoke-SheetScene 'controls' @('--headless','--script','res://controls_test.gd')
    if(!$TestOnly) {
        $film=@('--windowed','--resolution','1280x720','--audio-driver','Dummy','--disable-vsync','--','film','test')
        Invoke-SheetScene 'performance' $film
        Invoke-SheetScene 'detail' ($film+@('detail'))
        & .\Encode.ps1 -OutputDir $OutputDir
    }
} finally {
    $env:APPDATA=$prevUser
    $env:LOCALAPPDATA=$prevLocal
    Pop-Location
}
