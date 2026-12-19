param([string]$OutputDir='.')
$ErrorActionPreference='Stop'
Push-Location $PSScriptRoot
try {
    $dest=(New-Item -ItemType Directory -Force -Path $OutputDir).FullName
    function Write-SheetTake([string]$File,[string]$Prefix,[string[]]$Options) {
        $out=Join-Path $dest "$File.mp4"
        if(Test-Path -LiteralPath $out){throw "Choose a fresh -OutputDir. Found $out"}
        & ffmpeg -v error -nostdin -n -threads 2 -framerate 30 -start_number 0 -i "take/$Prefix%04d.jpg" @Options -frames:v 301 -an -c:v libopenh264 -b:v 7800k -pix_fmt yuv420p -movflags +faststart $out
        if ($LASTEXITCODE){throw "Failed to encode $File"}
        $count=& ffprobe -v error -select_streams v:0 -count_frames -show_entries stream=nb_read_frames -of csv=p=0 $out
        if ($LASTEXITCODE -or $count -ne '301'){throw "Unexpected length $count in $out"}
        Write-Output "Verified $count frames in $File"
    }
    $log=Get-Content detail.log -Raw
    if($log -notmatch 'PASS' -or $log -notmatch 'STATIC at ([0-9.]+) ticks (\d+) uploads (\d+) held frames (\d+) same mesh and zero new steps true') {throw 'Render the detail take with test enabled first'}
    $rest=300-[int]$Matches[4]
    $ticks=$Matches[2]
    $font=(Join-Path $env:WINDIR 'Fonts\segoeuib.ttf').Replace('\','/').Replace(':','\:')
    $style="drawtext=fontfile='$font':fontsize=19:y=744"
    $filter="pad=1280:784:0:0:color=0x192220,drawbox=x=28:y=744:w=3:h=18:color=0xecc997:t=fill,"+
        "$style"+":x=48:fontcolor=0xecc997:text='14    /    SHEET STUDY',"+
        "$style"+":x=309:fontcolor=0xf6f2e7:text='Reach':enable='lt(n,57)',"+
        "$style"+":x=309:fontcolor=0xf6f2e7:text='Lift and draw':enable='between(n,57,155)',"+
        "$style"+":x=309:fontcolor=0xf6f2e7:text='Release and settle':enable='between(n,156,$($rest-1))',"+
        "$style"+":x=309:fontcolor=0xb1e7ce:text='Static mesh':enable='gte(n,$rest)',"+
        "$style"+":x=w-tw-32:fontcolor=0xd1dcd7:text='Cloth steps    %{eif\:clip(n-56\,0\,$ticks)\:d\:3}'"
    Write-SheetTake 'The-Surgery' 's' @()
    Write-SheetTake 'The-Surgery-Detail' 'd' @('-vf',$filter)
} finally {Pop-Location}
