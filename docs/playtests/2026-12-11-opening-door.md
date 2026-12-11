# The opening at the doctor's door (#1845, PR #1871), 2026-12-11

**What ran:** the real valley game with `--mission=sheriff`, driven through the dev bridge (headless, software,
`build/play_local/opening.txt`), the horse path from Sean's play: walk to the sheriff, nod, kneel and press his
wound (held E 2 s, then 8 s), get him across his horse, the doctor's door, carry him in, the end card, Enter.

**The GPU critic (pod_play, #1853) didn't come up in time:** the pod's import ran 13:09 and it reported "starting the
game" only at 13:49, 58 min after the run began; the play was ended unplayed. Its cost is in the status entry. The
blind read Sean asked for falls to his PC play (what to try is in the PR).

| Beat | Seen |
|---|---|
| Dawn card, the sheriff's call | each line held its reading time (3 s + 0.25 s a word); the long ones stack under the last, never cut off |
| The press | `tend` at his belly: 2.36 ml/s while held 2 s, 0.73 ml/s after 8 s; "Christ! That's it. Keep on it." then "packed and bound", "That'll hold. My horse is yonder." in order, each shown |
| The horse | E by his horse: across the saddle, the trip card ("It's 7 minutes on foot") |
| The doctor | came out of his door to the sheriff (not to an old spot), spoke by him: "Shot in the belly. Help me get him up the steps.", "Somebody packed that wound...", then led to the door and held it |
| The take-in | "taken in (doctor)", his "Leave him with me now. Come back tonight." shown before the end card |
| The end card | waited with "(any key: go on)" and the next line (tonight's card game at the New Occidental, as it reads since #1847); **Enter went on (state done, handed in), no restart** |

**Not covered here, tested headless instead:** carrying him yourself to the door (`test_carried_to_the_doctors_door…`),
a lost try's retry, Earl's sheet (`test_the_sheet_is_draped_on_him_not_a_box`). **Open:** the cot pose and Earl's
knot on a drop (#1872); a software render can't judge how the kneel and the hand on the wound look.
