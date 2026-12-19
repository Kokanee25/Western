$ErrorActionPreference='Stop'
Set-Location -LiteralPath $PSScriptRoot
if((Get-ChildItem take/f*.jpg).Count -ne 471 -or (Get-ChildItem take/r*.jpg).Count -ne 223) {throw "Incomplete render"}
ffmpeg -v error -n -framerate 30 -i take/f%04d.jpg -an -c:v libopenh264 -b:v 6000k -pix_fmt yuv420p -movflags +faststart Occidental-Stage03.mp4
if ($LASTEXITCODE){throw 'Performance encode failed'}
$filter="[0:v]trim=end_frame=93,setpts=PTS-STARTPTS[a];[1:v]trim=end_frame=93,setpts=PTS-STARTPTS[b];[2:v]trim=end_frame=130,setpts=PTS-STARTPTS[c];[3:v]trim=end_frame=130,setpts=PTS-STARTPTS[d];[a][b]hstack[first];[c][d]hstack[second];[first][second]concat=n=2:v=1:a=0,scale=1920:540,setpts=N/(15*TB),pad=1920:620:0:80:color=0x190f15,drawtext=fontfile='C\:/Windows/Fonts/segoeuib.ttf':text='01    /    Audience':fontcolor=0xffcf98:fontsize=27:x=30:y=20,drawtext=fontfile='C\:/Windows/Fonts/segoeuib.ttf':text='02    /    Opposite angle':fontcolor=0xffcf98:fontsize=27:x=990:y=20,drawtext=fontfile='C\:/Windows/Fonts/segoeuib.ttf':text='HALF SPEED':fontcolor=0xe1cdc4:fontsize=21:x=w-tw-32:y=26,drawbox=x=958:y=0:w=4:h=ih:color=0x301d24:t=fill"
ffmpeg -v error -n -framerate 30 -start_number 33 -i take/f%04d.jpg -framerate 30 -start_number 33 -i take/r%04d.jpg -framerate 30 -start_number 234 -i take/f%04d.jpg -framerate 30 -start_number 234 -i take/r%04d.jpg -filter_complex $filter -an -r 30 -c:v libopenh264 -b:v 7400k -pix_fmt yuv420p -movflags +faststart Two-Angles-Stage03.mp4
if ($LASTEXITCODE){throw 'Two-camera encode failed'}
