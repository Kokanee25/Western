# Payday Night: the trailer cue

Sean, 2026-12-08: "Instrumental, 72 seconds, 120 BPM, 4/4, key of D major. An 1880s frontier saloon band
playing a fast, rowdy payday-night reel with modern trailer energy: lead fiddle, banjo, honky-tonk upright
piano, upright bass, foot stomps and hand claps, a bass drum", to a timeline (count-in 0:00, band in 0:02,
the build and a key lift at 0:30, full tilt 0:50, a dead cut at 1:02, silence, one low note 1:06-1:12).

`fiddle/trailer.py` over `fiddle/tunes/payday_trailer.abc` (an original reel; `abc_tune.py --tempo=60
--short-bows=separate`, the double-time sixteenths a bow each). `trailer.mp3`, 72.00 s, stereo.

Measured against the brief (the wav; the mp3 adds the encoder's ~25 ms at the front):
- the count-in's four stomps at 0.007, 0.491, 0.995, 1.486 s; nothing else (the fourth's tail dies to
  -16 dBFS by 1.9 s); the band in at 2.00 s (the crowd's boots gated with it, none early);
- loudness: count-in -13.6 LUFS, the reel -12.8, the build (E, 0:30) -11.3, full tilt (0:50) -10.1;
- every bar's downbeat stands out: its first 0.1 s 3.0 dB over beat 3's (median; a post-bus pump);
- 1:02: cut in 2 ms from -4 dBFS to nothing; 1:02-1:06 digital silence; the title note (D on the G
  string, slow bow, late vibrato, a long empty room) at -20.6 LUFS, gone by 1:12 (-70 dBFS in the last 50 ms);
- the fiddle: 80% of the reel's notes, 89% of the build's and 92% of full tilt's within 35 cents (YIN).

**Left out:** the hand claps (Sean, 2026-11-16: the lab's clap "sounds horrible"); the boots carry it.
The piano is the bench upright further out of tune (12 cents s.d.: the honky-tonk); the drum a bass drum
alone (drums.SNARE 0), on 1 and 3 through the reel, every beat from the build.
