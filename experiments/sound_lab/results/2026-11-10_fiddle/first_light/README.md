# First Light

Sean, 2026-12-09, after The Last Lamp ("that'll end up somewhere in the game"): "try again - similar idea -
close to think of me once and a while - moody, ambient, sad, with triumph". Our own piece in that score's
manner (5/4, held notes stepping up at the bar's end, the voices entering one by one), not its notes.

`fiddle/first_light.py` (the bars, dynamics and arc), played by `lamp.play` (now a function any such piece
can use; The Last Lamp renders through it as before). C minor, 28 bars of 5/4 at 66, 134 s:
- the night (1-14): the fiddle alone, the tenor cello after two bars, the bass after four; -27 to -21 LUFS;
- the climb (15-22): a third cello, the bass leaping octaves, A flat, B flat, E flat, the fiddle up to its
  B flat with double stops; the peak at bar 21 (1:31), -14 LUFS, bowed nearer the bridge, held longer;
- the turn (23-24) and first light (25-28, from 1:50): C major, the fiddle's E over the cellos' C and G,
  fading to -34 and out.
A longer room than the Last Lamp's (2.4 s, wet -7 dB, 30 ms before the reverb). Peak held at -1 dBFS (the
loud bars limited ~1-3 dB). Bar 27's strongest pitch classes C, G, B, E (the B the E's own partial; no
E flat): it ends major. Not yet heard.

## The fiddler's waltz (2026-12-09)

Sean: "do the solo fiddle waltz version", so the tune can be heard in the town (a lone fiddler in the saloon)
and come back as the full score. `fiddle/first_light_waltz.py`: the score's fiddle tune, each 5/4 bar as
two bars of a slow 3/4 (~84 a minute; the bar's held note a beat longer, so its step up becomes the
next bar's pickup), a phrase per two score bars with a breath after, played by air.py's slow-air player
(now `air.arrange(phrases, beat, ...)`; The Empty Room's defaults unchanged). The cellos' chords become
double stops under the held notes (a new `under` voice, a fifth of a melody note's share: the body
favours the lower strings, which at the drone's share rang 4-12 dB over the tune; now a median 5 dB
under it; the A flat bar left single). The climb louder phrase by phrase, digging in at its top, the
C major ending soft. `waltz.mp3`: 149 s, -18.4 LUFS; the tune's single notes 41 of 42 within 30 cents.
Climb from 1:15, the top at 1:44, first light at 2:05. Not yet heard.
