from PIL import Image, ImageDraw, ImageFont
src='build/mo_sweep/moon_corner_%s.png'
F='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
fb=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',15); f=ImageFont.truetype(F,13); ft=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',22)
# (name, title, line, cost)
P='extra light (projector: shadowed spots, not the moon)'
frames=[
 ('own_0300','2c  The moon\'s own light, 03:00','real light: its shadowed light through the side windows','+0 ms (already in the game)'),
 ('proj_subtle','1a  Window shape, subtle (x2)',P,'~+0.8 ms (3 shadowed spots)'),
 ('proj_medium','1b  Window shape, medium (x5)',P,'~+0.8 ms (3 shadowed spots)'),
 ('proj_strong','1c  Window shape, strong (x10)',P,'~+0.8 ms (3 shadowed spots)'),
 ('moon_2130','2a  The moon\'s own light, 21:30','real; it comes in by the yard wall: none here','+0 ms'),
 ('moon_0000','2b  The moon\'s own light, midnight','real; by the back wall: none here','+0 ms'),
 ('fill','3  Cool fill only (moon\'s direct light off)','the cool pools by the windows, no shapes','~-0.1 ms'),
 ('shafts_hires','4a  Shafts, finer grid (4 cm cells), x4','side windows only; real light + dust gain','~+0.3-0.6 ms (GPU march)'),
 ('shafts_thin','4b  Shafts, smooth (no clumps), x2','side windows only; real light + dust gain','~+0.2-0.4 ms'),
 ('shafts_faint','4c  Shafts, very faint, x0.8','side windows only; nearly real strength','~+0.2-0.4 ms'),
 ('proj_shaft','5  Shape + faint shaft','projector x5 + smooth fine shaft x1','~+1.0-1.3 ms'),
 ('grey','6a  Soft grey-blue','moon colour (0.72,0.78,0.92); projector x5 to show it','colour: +0 ms'),
 ('cool','6b  Cooler blue','moon colour (0.45,0.57,1.0); projector x5','colour: +0 ms'),
 ('green','6c  A touch of green-blue','moon colour (0.55,0.76,0.90); projector x5','colour: +0 ms'),
 ('proj_medium','7a  Full moon','= 1b (projector x5, full moon)','as 1b'),
 ('crescent','7b  Crescent (day 12)','projector x5 dimmed by the moon\'s phase','as 1b'),
 ('wild','8  Wild card: moonlit corner','grey-blue, x5 shape, fine smooth shafts x2','~+1.1-1.4 ms'),
 ('lamps_out_0430','extra  04:30: the lamps put out','not planned: the saloon closes before dawn','—'),
]
W,H=640,360; th=52
cols=3; rows=(len(frames)+cols-1)//cols
sheet=Image.new('RGB',(W*cols+8*(cols+1),80+(H+th+8)*rows),(18,16,14)); d=ImageDraw.Draw(sheet)
d.text((10,10),'Saloon B by moonlight: options (#1838 experiment). One view, same lamps; 640x360 software renders (lavapipe), grade A soft.',font=ft,fill=(240,230,210))
d.text((10,44),'Costs: rough render CPU at Sean\'s, from earlier GPU measures (a lamp shadow pass ~0.25 ms; the moon shafts measured ~noise to +0.3). The bar room is already over budget (#1799). Windows read dark: software draws a black sky.',font=f,fill=(190,180,160))
for i,(n,t,l,c) in enumerate(frames):
    x=8+(i%cols)*(W+8); y=80+(i//cols)*(H+th+8)
    sheet.paste(Image.open(src%n).convert('RGB').resize((W,H)),(x,y))
    d.text((x+4,y+H+3),t,font=fb,fill=(250,240,220)); d.text((x+4,y+H+21),l,font=f,fill=(200,190,170)); d.text((x+4,y+H+36),'cost: '+c,font=f,fill=(170,200,230))
out='experiments/building_lab/saloon_b/results/2026-12-11_moon_options/'
import os; os.makedirs(out,exist_ok=True)
sheet.save(out+'sheet.jpg',quality=86)
sheet.resize((1100,int(1100*sheet.size[1]/sheet.size[0]))).save('/tmp/claude-0/s/491360084315/scratchpad/sheet_mo.jpg',quality=85)
print(sheet.size)
