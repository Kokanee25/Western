$ErrorActionPreference='Stop'
Set-Location -LiteralPath $PSScriptRoot
if ((Get-ChildItem take/f*.jpg).Count -ne 471 -or !(Test-Path take/f0470.jpg)) {throw 'Expected 471 frames'}
ffmpeg -v error -n -framerate 30 -i take/f%04d.jpg -an -c:v libopenh264 -b:v 6000k -pix_fmt yuv420p -movflags +faststart Occidental-Stage02.mp4
if ($LASTEXITCODE) {throw 'Could not encode performance'}
if (Test-Path ../Stage01/Occidental-Stage01.mp4) {
    $filter = "[0:v]scale=800:450[v0];[1:v]scale=800:450[v1];[v0][v1]hstack,select='between(n,34,126)+between(n,234,358)',setpts=N/(15*TB),pad=1600:520:0:70:color=0x190f15,drawtext=fontfile='C\:/Windows/Fonts/segoeuib.ttf':text='STAGE 01    /    Original':fontcolor=0xdfcbc1:fontsize=24:x=28:y=19,drawtext=fontfile='C\:/Windows/Fonts/segoeuib.ttf':text='STAGE 02    /    Fitted':fontcolor=0xffcd88:fontsize=24:x=828:y=19,drawtext=fontfile='C\:/Windows/Fonts/segoeuib.ttf':text='HALF SPEED':fontcolor=0xc8b6ae:fontsize=18:x=w-tw-30:y=25,drawbox=x=799:y=0:w=2:h=ih:color=0x4f3940:t=fill"
    ffmpeg -v error -n -i ../Stage01/Occidental-Stage01.mp4 -i Occidental-Stage02.mp4 -filter_complex $filter -an -r 30 -c:v libopenh264 -b:v 5700k -pix_fmt yuv420p -movflags +faststart Compare-Stage02.mp4
    if ($LASTEXITCODE) {throw 'Could not encode comparison'}
}
