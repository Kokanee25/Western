# The Empty Room: the main theme

Sean, 2026-12-08: "Instrumental main theme for a western video game set in 1882. A sad, slow solo
fiddle, completely alone ... rubato, lots of space between phrases, long held notes with a little
vibrato, a few gentle double stops ... one man playing for himself in an empty wooden saloon late at
night, a little rough and human ... D minor, around 60 BPM ... under 2 minutes, with an ending that can
loop back to the start."

An original slow air, written and played by `fiddle/air.py` (the tune in its `PHRASES`; its own note
data, `fiddle/empty_room.json`, played by `bowed.py`, the lab's bowed-string model): five phrases, a
breath between each; the third and fourth climb to A and B flat high on the E string and fall to a bare
open fifth; the last goes down to the low D under the open A. Free time round 60 a minute (each phrase
pushing through its middle, holding back into its end, a fermata on its last note); slow bows, swelling
on the held notes; vibrato late and growing, only on stopped notes (held notes an open string would take
moved under the fourth finger); double stops a sixth under the held D and F and open fifths at the
phrase ends; fingers a few cents off (s.d. 7), slides up into the high notes. Close, in an empty wooden
room (~1.3 s). `theme.mp3`: 108.8 s, -18.4 LUFS (peak -1 dBFS), stereo from the room.

**The loop:** the file is exactly one time round; the last note's ring and the room's tail past the
loop point are laid over its start, so it loops without a seam (in the wav; an mp3's encoder padding
adds a few ms at the join, so the game should loop an ogg or wav).

Checks (`check.py`'s YIN against the note data): 87% of notes within 30 cents (the misses: the bare
fifths, where two strings sound at once, and YIN octave/fifth slips on short open-E notes, whose
spectrum peaks sit at 656 Hz, on pitch). `common.py` gains a stroke `shape` (a bow speed through the
stroke) and per-note vibrato (`vib`, `vib_hz`, `vib_delay`, `vib_grow`); tunes without them render as before.
