# Faster, Professor

Sean, 2026-12-17: could the piano play Rush E? No: it's a 2021 piece (Sheet Music Boss) and someone owns it.
Instead: "it'd be funny to see the piano player going nuts trying to play it". This is our own piece (every
note made here, none of Rush E's) for the saloon upright and its pianist (the Professor), who starts polite
and can't keep up. A gag for the game: the music is the man failing.

`fiddle/professor.py`, played by `piano.render` with the honky-tonk tuning (12 cents a key), in a close
saloon room (0.9 s). `faster_professor.mp3`, 65 s, -15.4 LUFS, peak -1 dBFS:
- **0:00 the polite waltz**: a genteel tune in E, oom-pah-pah, 104 a minute; ~6 keys a second, -21 LUFS.
- **0:14 the push**: the tune again, each bar faster (116 to 190); his right hand hammers each note twice,
  then three times.
- **0:24 the E**: he drops the tune for the note: E5 and E6 in sixteenths, the left hand pounding low E,
  170 to 250 a minute, bits of the tune flung in an octave up. He starts going wrong: misses, the key next
  door, two keys at once, his hands drifting apart, too hard, too soft (each note scattered by how far gone
  he is: 5 to 35 ms, up to 20% missed, up to 35% the wrong key).
- **0:44 the impossible**: the pedal down, sweeps up and down the white keys with the flat of his hand,
  palm slams, E at 30 a second; 48 keys a second at the end, -12 LUFS.
- **0:55 the crash**: both forearms on the keyboard, a string snaps (a twang falling in pitch as it goes
  slack), the pedal ringing it out. Silence. **1:02**: one small, sorry E at the top, 38 cents flat.

Measured: from 6 to 48 keys a second; 10 dB louder at the frenzy than the waltz; 2 s of silence (-54 dB)
before the last E. **Not right yet:** the crash is no louder than the frenzy before it (the loudest 400 ms
of each, -11.4 and -11.2 dB). Two fixes tried (the frenzy's touch at 0.8; the forearms rolled over 40 ms,
not one spike), and the limiter levels them both times. It should still stand out by its sound (low,
wide, ringing, the snap), not its level. Next, if wanted: let the crash clip the limiter's ceiling on
purpose, or the frenzy down a further 3 dB.

**Heard** (Sean, 2026-12-17): "Hahaha fantastic". Kept as it is; the crash wasn't raised.
