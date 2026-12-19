param([string]$OutputFolder=$PSScriptRoot)
$ErrorActionPreference='Stop'
Set-Location -LiteralPath $PSScriptRoot
function Write-StageMovie([string]$Name,[string]$Prefix,[int]$Start,[int]$Count,[int]$Fps){
    $out=Join-Path $OutputFolder "$Name.mp4"
    $pattern="take/$Prefix%04d.jpg"
    foreach($i in $Start..($Start+$Count-1)){
        if(!(Test-Path -LiteralPath ("take/{0}{1:d4}.jpg" -f $Prefix,$i))){throw "Missing $Prefix frame $i"}
    }
    ffmpeg -nostdin -v error -n -threads 2 -framerate $Fps -start_number $Start -i $pattern -frames:v $Count -an -c:v libopenh264 -b:v 6400k -pix_fmt yuv420p -movflags +faststart $out
    if($LASTEXITCODE){throw "Encode failed for $Name"}
    $actual=ffprobe -v error -select_streams v:0 -count_frames -show_entries stream=nb_read_frames -of csv=p=0 $out
    if($LASTEXITCODE -or [int]$actual -ne $Count){throw "Incomplete video $Name"}
    Write-Output "$Name passed with $actual frames"
}
Write-StageMovie Glove-Performance p 0 391 30
Write-StageMovie Glove-Detail d 66 203 20
Write-StageMovie Occidental-Stage06 f 0 480 30
Write-StageMovie Glove-Reverse r 33 102 15
