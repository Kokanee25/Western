$ErrorActionPreference='Stop'
Set-Location -LiteralPath $PSScriptRoot
if((Get-ChildItem take/f*.jpg).Count -ne 471 -or (Get-ChildItem take/r*.jpg).Count -ne 93) {throw "Incomplete render"}
ffmpeg -v error -n -framerate 30 -i take/f%04d.jpg -an -c:v libopenh264 -b:v 6000k -pix_fmt yuv420p -movflags +faststart Occidental-Stage05.mp4
if ($LASTEXITCODE){throw 'Performance encode failed'}
if ((Get-ChildItem take/d*.jpg).Count -ne 185){throw 'Missing close-up frames'}
ffmpeg -v error -n -framerate 20 -start_number 66 -i take/d%04d.jpg -an -c:v libopenh264 -b:v 6800k -pix_fmt yuv420p -movflags +faststart Glove-Detail.mp4
if ($LASTEXITCODE){throw 'Close-up encode failed'}
if (!(Test-Path ../Stage04/take/r0125.jpg)){Write-Output 'Finished full performance. Comparison requires the original Stage04 image sequences.';return}
$filter="[0:v]trim=end_frame=66,crop=960:620:112:42,setpts=PTS-STARTPTS[a];[1:v]trim=end_frame=66,crop=960:620:112:42,setpts=PTS-STARTPTS[b];[2:v]trim=end_frame=66,crop=960:620:112:0,setpts=PTS-STARTPTS[c];[3:v]trim=end_frame=66,crop=960:620:112:0,setpts=PTS-STARTPTS[d];[a][b]hstack[first];[c][d]hstack[second];[first][second]concat=n=2:v=1:a=0,setpts=N/(12*TB),pad=1920:700:0:80:color=0x190f15,drawtext=fontfile='C\:/Windows/Fonts/segoeuib.ttf':text='STAGE 04    /    Before':fontcolor=0xd4bebb:fontsize=28:x=30:y=19,drawtext=fontfile='C\:/Windows/Fonts/segoeuib.ttf':text='STAGE 05    /    Finger release':fontcolor=0xffcf98:fontsize=28:x=990:y=19,drawtext=fontfile='C\:/Windows/Fonts/segoeuib.ttf':text='0.4x  SPEED':fontcolor=0xe1cdc4:fontsize=21:x=w-tw-32:y=26,drawbox=x=958:y=0:w=4:h=ih:color=0x301d24:t=fill"
ffmpeg -v error -n -framerate 30 -start_number 60 -i ../Stage04/take/f%04d.jpg -framerate 30 -start_number 60 -i take/f%04d.jpg -framerate 30 -start_number 60 -i ../Stage04/take/r%04d.jpg -framerate 30 -start_number 60 -i take/r%04d.jpg -filter_complex $filter -an -r 30 -c:v libopenh264 -b:v 7500k -pix_fmt yuv420p -movflags +faststart Glove-Compare.mp4
if ($LASTEXITCODE){throw 'Two-camera comparison failed'}
