param([switch]$Render)
$ErrorActionPreference = "Stop"
Push-Location $PSScriptRoot
$oldApp = $env:APPDATA
$oldLocal = $env:LOCALAPPDATA
try {
    $env:APPDATA = (New-Item -ItemType Directory -Force -Path ".test-user").FullName
    $env:LOCALAPPDATA = $env:APPDATA
    $engine = "..\Gore01\engine\Godot_v4.8-stable_win64_console.exe"
    if (!(Test-Path -LiteralPath $engine)) { $engine = "godot.exe" }
    function Invoke-StageCheck([string]$Name,[string[]]$Options) {
        $log = Join-Path $PWD "$Name.log"
        & $engine --path . --audio-driver Dummy --log-file $log @Options
        if ($LASTEXITCODE -ne 0 -or !(Select-String -Path $log -Pattern "^(CONTROLS )?PASS$" -Quiet) -or (Select-String -Path $log -Pattern "ERROR:" -Quiet)) {
            throw "Check failed. See $log"
        }
    }
    Invoke-StageCheck "controls" @("--headless","--script","controls_test.gd")
    $opts = @("--headless","--","test")
    if ($Render) {
        $opts = @("--windowed","--resolution","1280x720","--disable-vsync","--","film","test")
    }
    Invoke-StageCheck "blouse" $opts
    Invoke-StageCheck "pullover" ($opts + @("pull"))
} finally {
    $env:APPDATA = $oldApp
    $env:LOCALAPPDATA = $oldLocal
    Pop-Location
}
