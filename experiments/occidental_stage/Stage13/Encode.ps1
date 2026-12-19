param([string]$OutputDir='.')
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    $dest=(New-Item -ItemType Directory -Force -Path $OutputDir).FullName
    function Write-JacketTake([string]$File, [string[]]$Options, [int]$Frames) {
        $out=Join-Path $dest "$File.mp4"
        if(Test-Path -LiteralPath $out){throw "Choose a fresh -OutputDir. Found $out"}
        & ffmpeg -v error -nostdin -n @Options -frames:v $Frames -an -c:v libopenh264 -b:v 7800k -pix_fmt yuv420p -movflags +faststart $out
        if ($LASTEXITCODE){throw "Failed to encode $File"}
        $count=& ffprobe -v error -select_streams v:0 -count_frames -show_entries stream=nb_read_frames -of csv=p=0 $out
        if ($LASTEXITCODE -or $count -ne "$Frames"){throw "Unexpected length $count in $out"}
        Write-Output "Verified $count frames in $File"
    }
    $a=@('-threads','2','-framerate','12','-start_number','35','-i','take/oldd%04d.jpg')
    $b=@('-threads','2','-framerate','12','-start_number','35','-i','take/jd%04d.jpg')
    Write-JacketTake 'Walnut-Performance' @('-threads','2','-framerate','30','-start_number','0','-i','take/j%04d.jpg') 211
    Write-JacketTake 'Walnut-Shoulder' $b 99
    $font=(Join-Path $env:WINDIR 'Fonts\segoeuib.ttf').Replace('\','/').Replace(':','\:')
    $filter="[0:v]scale=960:540[a];[1:v]scale=960:540[b];[a][b]hstack,pad=1920:614:0:74:color=0x201813," +
        "drawtext=fontfile='$font':text='12    /    Original shrug':fontcolor=0xd7c6ba:fontsize=26:x=32:y=20," +
        "drawtext=fontfile='$font':text='13    /    Shoulder roll':fontcolor=0xffdfa7:fontsize=26:x=992:y=20," +
        "drawbox=x=958:y=0:w=4:h=ih:color=0x201813:t=fill"
    Write-JacketTake 'Walnut-Compare' ($a+$b+@('-filter_complex_threads','2','-filter_complex',$filter)) 99
} finally {Pop-Location}
