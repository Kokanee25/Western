# #1639: the daylight look (Sean's undertaker reference, Neon's list)

`sheet.jpg`: Sean's reference, then each view before (main) and after. GPU renders (render_valley.gd /
render_frame.gd with `--variants=` look addresses, #1639). Before/after notes: the workroom, bench and cellar
"before" are main's look; side_door and lid's "before" are the old dials on the new (matte) woods; the street's are
the old dials beside the new in one run.

What merged: the real look's SSAO 0.5/1.8 (was 0.8/1.6), SSIL 5/1.2 (3/0.6), glow over 1.15 at 0.2 (1.7, 0.8);
the indoor eye `real.exposure_indoor` 2.8 (1.7); RoomLight's `sun_patch_gain` 3.5 (2.5); the library's matte pass
(`rough_min`: FL1 0.9 with specular 0.12, P5/P6 0.86); the beaded boards' quirk, bead and arris filtered to what they
cover of a pixel (scan_wood).

Tried and not taken: the sun x2.5-2.8 (RealSky `sun_energy` 4-4.5) with the day's exposure cut to keep the street:
the street's shade went dark (round 2's `front_A`); alone it would blow the street. The windows' day fill x1.5: the
critic's slim favourite, a hair over the eye alone; not taken (it moves every lit room's day fill; for the next step).
AgX was already on. Round 2's "B" was drawn by mistake in ACES with no SSIL (the variant reset undid RealLook's
own dials; fixed): ACES read much nearer the reference's brightness, worth Sean's eye (#1639's next step).

GPU cost: rounds 1, 2 (twice, one no-capacity), final (twice, one no-capacity), 3: ~$0.27. GPU time unchanged
(workroom 4.92 vs 4.94 ms, bench 9.16 vs 9.23; render CPU the same).

Critic (one blind round, `critic.md`): 2.8 picked over 2.2 by a slim margin; still far from the reference.
