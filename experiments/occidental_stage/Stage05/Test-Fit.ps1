param([string]$Engine="$PSScriptRoot/../Gore01/engine/Godot_v4.8-stable_win64_console.exe")
$ErrorActionPreference='Stop'
$previous=$env:APPDATA
try {
$env:APPDATA=(New-Item -ItemType Directory -Force -Path "$PSScriptRoot/.test-user").FullName
foreach ($mode in 'check','alt'){
    $options=@('test','dense')
    if($mode -eq 'alt'){$options+='variant'}
    $out="$PSScriptRoot/$mode.out"
    $err="$PSScriptRoot/$mode.err"
    & $Engine --headless --path $PSScriptRoot --log-file "$PSScriptRoot/$mode.log" --quit-after 1250 -- @options 1> $out 2> $err
    if($LASTEXITCODE -or !(Select-String -LiteralPath $out -Pattern '^PASS') -or (Select-String -LiteralPath $err -Pattern 'ERROR:')){
        throw "Failed $mode. See $out and $err"
    }
    Get-Content -LiteralPath $out -Tail 6
}
} finally {
    $env:APPDATA=$previous
}
