# The Last Lamp

Sean, 2026-12-08, with a three-cello score he sent as the model ("I also want something like this song")
and the brief: 5/4 at ~68, pianissimo fading to near silence, a lone fiddle of long held notes each
phrase ending on a small rising step, a low cello in after two bars, a second cello's deep bass two bars
later, stillness, a warm worn close sound in an empty wooden room, ~1:45, ending on repeated held notes.

**Our own piece in that manner, not the score's notes** (the score is another writer's: its key, melody
and harmony are not used): `fiddle/lamp.py`, G minor, 24 bars of 5/4, a chord a bar, the fiddle holding
and stepping up at each bar's end, the middle cello on held chord tones, the low cello on the roots,
from bar 19 all three settling on repeated D, B flat and G, a bow a bar. `lamp.mp3`: 111 s, stereo.

New in the lab: **the cello**, bowed.py's strings tuned C2 G2 D3 A3 (`sc["open"]`) on the fiddle's body
scaled down (`body_scale` 0.4; `highpass` 30 Hz), the low end lifted ~8 dB under 180 Hz (the scaled body
left the low notes' fundamentals 10-17 dB under their second partial); soft bow starts (`rise` on a
stroke, `f_rise` on a note: the bow settling on, no bite at a bow change or a crossing).

**Measured:** the cellos' held notes on pitch (spectral peaks; YIN's low readings are the open G string
ringing an octave under G3, and the open strings sounding with the low notes); the mix ridden bar by bar
to its arc (the part levels by ear, `by_ear`, since the scaled body makes some notes boom ~9 dB over
others; then the whole to `ARC`): the lone fiddle -26 LUFS, the trio -21, the swell -19 (bars 10-13), the
last six bars -22.5 to -37, then out to digital silence. Peak -3.3 dBFS. Not yet heard.
