param([string]$OutputDir = ".")
$ErrorActionPreference = "Stop"
Push-Location $PSScriptRoot
try {
    $dest = (New-Item -ItemType Directory -Path $OutputDir -Force).FullName
    $codec = @("-an", "-c:v", "libopenh264", "-b:v", "6000k", "-pix_fmt", "yuv420p", "-movflags", "+faststart")
    function Write-ReviewVideo([string]$Name, [int]$Count, [string[]]$Inputs) {
        $out = Join-Path $dest "$Name.mp4"
        if (Test-Path -LiteralPath $out) { throw "Already exists. Choose a new -OutputDir for $Name." }
        & ffmpeg -hide_banner -nostdin -v error -n @Inputs -frames:v $Count @codec $out
        if ($LASTEXITCODE -ne 0) { throw "Could not encode $Name" }
        $actual = & ffprobe -v error -select_streams v:0 -count_frames -show_entries stream=nb_read_frames -of csv=p=0 $out
        if ($LASTEXITCODE -ne 0 -or $actual -ne "$Count") { throw "Unexpected frame count for $Name ($actual)" }
        Write-Output "$Name verified $actual frames"
    }
    $b = @("-threads","2","-framerate","30","-start_number","0","-i","take/b%04d.jpg")
    $p = @("-threads","2","-framerate","30","-start_number","0","-i","take/p%04d.jpg")
    Write-ReviewVideo "Blouse" 307 $b
    Write-ReviewVideo "Pullover" 259 $p
    $font = (Join-Path $env:WINDIR 'Fonts\segoeuib.ttf').Replace('\','/').Replace(':','\:')
    $filter = "[0:v]scale=960:540[a];[1:v]scale=960:540,tpad=stop_mode=clone:stop=48[b];" +
        "[a][b]hstack,pad=1920:614:0:74:color=0x190f15," +
        "drawtext=fontfile='$font':text='01    /    Pearl buttons':fontcolor=0xffe2bf:fontsize=26:x=30:y=20," +
        "drawtext=fontfile='$font':text='02    /    Silk pullover':fontcolor=0x9ae4df:fontsize=26:x=986:y=20," +
        "drawbox=x=958:y=0:w=4:h=ih:color=0x301d24:t=fill"
    Write-ReviewVideo "Both" 307 ($b + $p + @("-filter_complex_threads","2","-filter_complex",$filter))
} finally {
    Pop-Location
}
