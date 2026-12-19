param([string]$File='Walnut-Coat.mp4')
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    if (Test-Path -LiteralPath $File) {throw 'Choose a new -File for this render.'}
    & ffmpeg -nostdin -v error -n -threads 2 -framerate 30 -start_number 0 -i take/j%04d.jpg -frames:v 211 -an -c:v libopenh264 -b:v 6900k -pix_fmt yuv420p -movflags +faststart $File
    if ($LASTEXITCODE) {throw 'Encoding failed'}
    $count=& ffprobe -v error -select_streams v:0 -count_frames -show_entries stream=nb_read_frames -of csv=p=0 $File
    if ($LASTEXITCODE -or $count -ne '211') {throw 'Unexpected number of frames'}
    Write-Output "Verified $count frames in $File"
} finally {Pop-Location}
