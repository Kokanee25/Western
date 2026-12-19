param([ValidateSet('Stage12','Stage13')][string[]]$Stage=@('Stage12','Stage13'))
$ErrorActionPreference='Stop'
$expected=@{
    Stage12='5872637c225e9417c98b366e23c8d72609673f63f18472bd6f2df9a5443b8741'
    Stage13='60a5705b2a5c69920a6dffb944bfdac58dfb142fb123f96fc4b1effd25bd6e4c'
}
foreach($name in $Stage){
    $folder=Join-Path $PSScriptRoot $name
    $target=Join-Path $folder 'wool.bin'
    if(Test-Path -LiteralPath $target){
        Write-Output "Keeping existing $target"
        continue
    }
    $temp=Join-Path $folder ([IO.Path]::GetRandomFileName())
    try {
        $output=[IO.File]::Open($temp,[IO.FileMode]::CreateNew,[IO.FileAccess]::Write)
        try {
            foreach($part in 0..6){
                $inputFile=[IO.File]::OpenRead((Join-Path $folder "motion/wool-$part.bin"))
                try { $inputFile.CopyTo($output) } finally { $inputFile.Dispose() }
            }
        } finally { $output.Dispose() }
        if((Get-FileHash -LiteralPath $temp -Algorithm SHA256).Hash -ne $expected[$name]){
            throw "Motion checksum failed for $name"
        }
        [IO.File]::Move($temp,$target)
        Write-Output "Restored and verified $target"
    } finally {
        if(Test-Path -LiteralPath $temp){Remove-Item -LiteralPath $temp}
    }
}
