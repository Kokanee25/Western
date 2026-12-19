param([string]$OutputFolder=$PSScriptRoot)
$ErrorActionPreference='Stop'
Set-Location -LiteralPath $PSScriptRoot
function Confirm-StageMovie([string]$Path,[int]$Count){
    if ($LASTEXITCODE){throw "Encode failed for $Path"}
    $actual=ffprobe -v error -select_streams v:0 -count_frames -show_entries stream=nb_read_frames -of csv=p=0 $Path
    if($LASTEXITCODE -or [int]$actual -ne $Count){throw "Incomplete video $Path"}
    Write-Output "$Path passed with $actual frames"
}
function Write-StageMovie([string]$Name,[string]$Prefix,[int]$Start,[int]$Count,[int]$Fps){
    $out=Join-Path $OutputFolder "$Name.mp4"
    $pattern="take/$Prefix%04d.jpg"
    foreach($i in $Start..($Start+$Count-1)){
        if(!(Test-Path -LiteralPath ("take/{0}{1:d4}.jpg" -f $Prefix,$i))){throw "Missing $Prefix frame $i"}
    }
    ffmpeg -nostdin -v error -n -threads 2 -framerate $Fps -start_number $Start -i $pattern -frames:v $Count -an -c:v libopenh264 -b:v 6400k -pix_fmt yuv420p -movflags +faststart $out
    Confirm-StageMovie $out $Count
}
Write-StageMovie Stocking-Detail d 474 277 24
# The performance camera records alternate simulation ticks using their
# original tick numbers. Set the playback rate explicitly on the input.
0..225 | ForEach-Object { "file 'p{0:d4}.jpg'" -f (408+2*$_) } | Set-Content -LiteralPath take/portrait.txt -Encoding ascii
$performance=Join-Path $OutputFolder "Stocking-Performance.mp4"
ffmpeg -nostdin -v error -n -threads 2 -f concat -r 30 -i take/portrait.txt -an -c:v libopenh264 -b:v 6400k -pix_fmt yuv420p -movflags +faststart $performance
Confirm-StageMovie $performance 226
Write-StageMovie Stocking-Reverse r 237 139 15
Write-StageMovie Occidental-Stage07 f 0 480 30
if(!(Test-Path ../Stage06/take/f0375.jpg)){Write-Output 'Comparison requires the Stage 06 frames.';return}
$filter="[0:v]scale=960:540[a];[1:v]scale=960:540[b];[a][b]hstack,pad=1920:614:0:74:color=0x190f15,drawtext=fontfile='C\:/Windows/Fonts/segoeuib.ttf':text='STAGE 06    /    Before':fontcolor=0xd4bebb:fontsize=26:x=30:y=20,drawtext=fontfile='C\:/Windows/Fonts/segoeuib.ttf':text='STAGE 07    /    New stocking':fontcolor=0xffcf98:fontsize=26:x=986:y=20,drawtext=fontfile='C\:/Windows/Fonts/segoeuib.ttf':text='0.5x  SPEED':fontcolor=0xe1cdc4:fontsize=20:x=w-tw-32:y=25,drawbox=x=958:y=0:w=4:h=ih:color=0x301d24:t=fill"
$out=Join-Path $OutputFolder "Stocking-Compare.mp4"
ffmpeg -v error -n -nostdin -threads 2 -framerate 15 -start_number 237 -i ../Stage06/take/f%04d.jpg -threads 2 -framerate 15 -start_number 237 -i take/f%04d.jpg -filter_complex_threads 2 -filter_complex $filter -frames:v 139 -an -c:v libopenh264 -b:v 7800k -pix_fmt yuv420p -movflags +faststart $out
Confirm-StageMovie $out 139
