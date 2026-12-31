# Where a live play starts (#1853)

A live play on the GPU pod (`tools/pod_play.py start NAME --start=S`, `tools/gpu/live_relay.py`) starts
the game and runs `S.txt`'s bridge commands before the critic's first turn; `@restart S` in a turn does
it again (after a crash, or to replay a beat). The game's saves don't hold an act half played (SaveGame:
"nobody sleeps in one"; a load mid-act starts the act again), so a beat inside the opening is reached by
driving the bridge there, not by a save: the same commands every time, played at the game's own speed.
These are the operator's, not the critic's: it never sees their answers.

- `opening.txt`: a new game, Harlan's homestead at dawn (the act's own start).
- `found.txt`: at the sheriff on the road, looking at him, before any choice (nod, shake, hold E on
  the wound): the start for replaying the find's other choices (#1860).
- `packed.txt`: at the sheriff on the road, his wound just packed ("Packed and bound").
- `carried.txt`: at the doctor's door with him over your shoulder, the wound packed, the door not yet knocked
  (#1863). It's really walked, at twice the speed: about 4 min on top of the game's load, so once a run. The
  clock is set to noon, when a straight run gets there.
- `door.txt`: he's been taken in: you and his horse at the doctor's, after the trip's card.
- `evening.txt`: day 1 at 18:30 on Main Street (#1879): the sheriff in at the doctor's, the foreman's man's invitation
  given, Hollis's goods got (the hinge not), the notebook's entries as those wrote them. About 5 min on top of the load.
