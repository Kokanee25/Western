param([string]$OutputDir = ".")
$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot
try {
    $dest=(New-Item -ItemType Directory -Path $OutputDir -Force).FullName
    function Write-StageVideo([string]$Title, [int]$Frames, [string[]]$Inputs) {
        $file=Join-Path $dest "$Title.mp4"
        if (Test-Path -LiteralPath $file) { throw "Select a fresh -OutputDir. Found $file" }
        & ffmpeg -hide_banner -nostdin -v error -n @Inputs -frames:v $Frames -an -c:v libopenh264 -b:v 6500k -pix_fmt yuv420p -movflags +faststart $file
        if ($LASTEXITCODE) { throw "Encoding failed for $Title" }
        $actual=& ffprobe -v error -select_streams v:0 -count_frames -show_entries stream=nb_read_frames -of csv=p=0 $file
        if ($LASTEXITCODE -or $actual -ne "$Frames") { throw "Expected $Frames frames for $Title, decoded $actual" }
        Write-Output "$Title verified $actual frames"
    }
    $normal=@("-threads","2","-framerate","30","-start_number","0","-i","take/b%04d.jpg")
    $detail=@("-threads","2","-framerate","30","-start_number","0","-i","take/bd%04d.jpg")
    Write-StageVideo "Pearl-Buttons" 307 $normal
    Write-StageVideo "Pearl-Detail" 285 $detail
    if (Test-Path -LiteralPath ../Stage09/Pearl-Buttons.mp4) {
        $font = (Join-Path $env:WINDIR 'Fonts\segoeuib.ttf').Replace('\','/').Replace(':','\:')
        $filter="[0:v]scale=960:540[a];[1:v]scale=960:540[b];[a][b]hstack,pad=1920:614:0:74:color=0x1a1014," +
            "drawtext=fontfile='$font':text='09    /    Previous':fontcolor=0xc4acac:fontsize=26:x=30:y=20," +
            "drawtext=fontfile='$font':text='10    /    Hand clearance':fontcolor=0xffdfb8:fontsize=26:x=990:y=20," +
            "drawbox=x=958:y=0:w=4:h=ih:color=0x301d24:t=fill"
        Write-StageVideo "Pearl-Compare" 307 (@("-threads","2","-i","../Stage09/Pearl-Buttons.mp4") + $normal + @("-filter_complex_threads","2","-filter_complex",$filter))
    }
} finally { Pop-Location }
