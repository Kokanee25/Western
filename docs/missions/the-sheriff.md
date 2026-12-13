# The Sheriff on the Road (`the-sheriff`)

> **Since 2026-11-11 the story bible (docs/story/) wins over this card:** the sheriff's shooter is not the red shirt, Silas Kett (D, Sean 2026-11-13, #830, C16), and by his pick on #906 (C16 a, D) he is the stranger from the saloon table on a bald-faced sorrel who called the sheriff "friend", so this card's "the red shirt shot the sheriff" and the dying lines naming the red shirt are out of date; the sheriff was the county sheriff and the doctor, as coroner, keeps Harlan on as deputy until the county names a man (C12 a).

> **Re-timed (Sean, 2026-12-11, #1869; built 2026-12-13):** day 1 is Harlan's monthly supply day. **10:00** at his
> homestead, the basin on the porch, the pocket watch on him; a few small jobs (the basin, his army trunk, the
> coffee: E at each) and the shopping list in his notebook (coffee, flour, lamp oil, cartridges, a hinge for the
> barn door). **The shot** goes off as he sets out down his track (within 290 m of the sheriff, 80 m from home, or
> after 5 minutes at home): a real report placed on the East Road where his track meets it (GameAudio, Events.noise:
> the look key turns you to it), and the sheriff, who stood there by his horse, is down, fresh-shot, the stranger
> gone. **One road:** his old lane to the town bridge is gone from `config/valley.json`; his track over the ford
> joins the East Road into town, so the way to town is the way to him (a test: the shortest walk passes within
> 10 m). He bleeds by the same rules from a fresh wound (120 ml in the first gush, the wall's weep to 1,650 ml).
> **Town by about noon** on a straight run (the opening's clock at a quarter of the day's rate), then the day's
> rate: the afternoon is the supply run (#1850). The lines below that say "dawn" are history.

Other names: "Opening: the wounded sheriff" (`config/valley.json` `opening`), "Act 1, the sheriff"
(DESIGN.md §5). Sources: DESIGN.md §1, §5, §11 signature features; PR #621 (Sean's lock 2026-11-03,
not merged); `config/valley.json`; `docs/briefs/valley-plan.md` §6; `docs/briefs/showcase-moments.md`;
ROADMAP.

- DECIDED (DESIGN.md §5, 2026-10-01): "**You find the sheriff** (decided): you ride into town at dawn
  and he's on the road."
- DECIDED (DESIGN.md §11, Sean 2026-10-01, "Ya!" to all): "**1–3 together are the game's spine:** you
  find the sheriff, how well you treat him decides whether he lives, his last words depend on his
  blood loss, the ball in him is the evidence, and it all comes out at a trial".
- PROPOSED (ROADMAP): "The demo is the prologue and day 1."

## In Sean's inventory (2026-11-09)

From `sources/inventory_2026-11-09.md` (Sean's "tentative mission layout").

- DECIDED (inventory, "Established story direction"): "Thomas Harlan wakes at his homestead." "He
  discovers the sheriff has been shot." "The player decides whether to help transport him to the
  doctor or leave him, using head-shake controls."
- DECIDED (inventory, "A New Sheriff"): "The doctor informs Harlan that the wounded sheriff will die."
  "Harlan inherits the sheriff's gun and becomes the town's new lawman." "Establishes Harlan's
  responsibility for the town and the central tension between law and personal morality."
- OPEN: "becomes the town's new lawman" (inventory) vs "Yes you are deputized" and "temporarily
  appointed" (Sean, chat, 2026-11-09).

## The story's spine: Sean's picks (Sean, 2026-11-09)

From the story judge (`judged/2026-11-09_story.md` §2), Sean: "Yes I like the ticks". Its frame: the
Baron wins if Salt Creek looks lawless enough that soldiers are sent to restore order; Rourke is the
officer he pays to bring them. (OPEN: Sean took the three changes below; the frame sentence itself he
hasn't confirmed in words.)

- DECIDED (Sean, 2026-11-09, picked from the story judge): **the red shirt is the Baron's hired gun, and the man who
  shot the sheriff.** His "no law to save him now" in the saloon is a boast.
- DECIDED (Sean, 2026-11-09: "I like the baron offering to buy"): **the Baron at the sheriff's funeral**, quietly
  offering to buy the widow's claim. He gets a face in Act I, and the farmhouse becomes his answer to
  her refusal.

- DECIDED (Sean, 2026-11-09): "we're still keeping as deputy. I don't know if we become sheriff ever in
  the game." OPEN: whether Harlan is ever sheriff.

## How you hear of it

- DECIDED: you find him yourself, on the road at dawn.
- PROPOSED (valley-plan §6): Harlan's "dawn ride by the ford ... brings him onto the East Road there".
- PROPOSED (Sean, 2026-11-09, a "maybe", on the Widow's Place): **Harlan has no horse at the start.** He
  walks: the ford path to the East Road is about 350 m from his place.
- PROPOSED (this session, not picked), following from it: **the sheriff's horse is there,** standing off
  the road with its reins down, the saddle and the rifle still on it. Harlan gets the sheriff up across
  it and leads it the ~480 m into town (a man led on a horse, not dragged), so the opening needs leading
  a horse, not riding one. The horse stands at the livery after; in `widows-place` he rides it out to the
  widow and she gives it to him with the rifle. OPEN: why he has no horse (sold for the claim, lame, or
  new to the valley).

## The situation

- DECIDED (DESIGN.md §5): "the sheriff is found **gut-shot** on the road. By the wound rules he has
  hours, not minutes. He's conscious, knows who shot him, is frightened and unsure who to trust."
- DECIDED (lock, 2026-11-03): "He was murdered over his family's land and its water rights, and he dies
  of it; Harlan gets his revolver". The widow is his wife.
- OPEN (lock): "who shot him and who ordered it are open".
- PROPOSED (DESIGN.md "Story shape", 2026-10-15): "the ball the doctor digs out may match the
  stranger's gun, or clear him."
- PROPOSED (DESIGN.md §5 cast): "**The doctor** — knows more about the sheriff's wound than he says."

## The ways to do it

- DECIDED (DESIGN.md §5): "Saving him teaches first aid under pressure (the hospital-steward past pays
  off in minute one)."
- DECIDED (`valley.json`): "he can bring him to the doctor", about 480 m.
- PROPOSED (showcase moments): "**The doctor's table**: You carry the sheriff in; the doctor probes for
  the ball while you hold the lamp; the ball matches a gun you've seen". "**The gut shot who talks**:
  Dying slowly: get him to the doctor, or let him say where the money is first".
- PROPOSED (DESIGN.md §5): "He might tell you, pin his badge on you".
- DECIDED (Sean, 2026-11-09): "you haven't been appointed to anything yet the first night - it's not
  until the second day". So the sheriff is still alive the first night and appoints Harlan on day 2.
- DECIDED (Sean, 2026-11-09, answering the No Justice review): by the time of No Justice Harlan has
  "been temporarily appointed by the dead sheriff". OPEN: how the appointment happens (on the road,
  at the doctor's, his last words), and what "temporarily" ends with.
- DECIDED (lock): help or leave him is a deed the widow's lines follow ("the help-or-leave deed from
  the opening").

## The big choice and its cost

- PROPOSED: treat him on the road (what he can say) or carry him to the doctor (time); help or leave
  him (the widow remembers).
- PROPOSED (DESIGN.md §6): "**Sheriff** — the badge from the dying man".

## What happens after, in the world

- DECIDED (DESIGN.md §5): "Whatever happens, by day 3 the town has no law, the Colters are in town, and
  everyone wants to know what you saw." (Its day numbers are under review, #546.)
- PROPOSED: "the town goes looking for someone to blame" (DESIGN.md §5).
- DECIDED (signature 3): the evidence comes out at a trial (`the-trial`).

## Where on the map

- DECIDED (Sean, 2026-12-11, #1869): `opening_site` (530, 128), on the East Road where Harlan's track meets it,
  the one way from `harlan_homestead` (432, 470) to town; the doctor in `town`.

## Which threads it moves

_PROPOSED: this session's mapping from the sources (threads in `MAP.md`); lines without a status word are that mapping._

- The sheriff and the badge; the widow; who shot him (the Baron, the stranger, OPEN); the trial.

## Which systems it needs

_PROPOSED: this session's reading of what the ways above need. Each line ends with its state on main, 2026-11-09: exists, partly, being built, decided (not built) or new._

- Gut wound physiology, words by blood loss (signature 1): exists in part (physiology; the
  conversation AI reads only, §9).
- Field first aid on him: partly (treatment lab part 1).
- Carrying a man (drag by the collar exists; carry on a horse or in arms): partly.
- The doctor digging out the ball, the ball matched to a gun (signature 2, evidence 5.6): new.
- The badge path: new.

## Where the sources disagree

- DECIDED (Sean, 2026-11-09, picked for `no-law`): his last words on day 2 depend on how Harlan treated
  him on day 1: well cared for, he's clear (his family, the town, maybe who shot him and why); badly
  cared for, confused and fading, a name or half a sentence. He deputizes Harlan either way.

- DECIDED (Sean, 2026-11-09): "Yes you are deputized": on day 2 the dying sheriff swears Harlan in as
  his deputy and gives him his revolver; a shake of the head gets "that's not the way this works" and
  the revolver all the same (`no-law`).
- OPEN (Sean, 2026-11-09): "Yeah I'm not sold on the whole evidence and trial stuff yet - that's a maybe". The ball, the forensics and the trial in DESIGN.md's spine
  (signature features 1–3) are a maybe.
- OPEN: **the ball as evidence.** DESIGN.md's spine (signature 2, decided 2026-10-01): "the ball in him
  is the evidence"; DESIGN.md "Story shape": "the ball the doctor digs out may match the stranger's
  gun". Sean, 2026-11-09, on No Law's saloon: "we aren't pulling bullets out to examine that idea isn't
  happening". Only the saloon's ball, or no ball examined anywhere?

- OPEN: whether he can live. DESIGN.md (2026-10-01 spine): "how well you treat him decides whether he
  lives"; §5: "be saved by the doctor". Lock (Sean, 2026-11-03, PR #621, not merged): "**He dies
  whatever you do**: you can get him to the doctor, but he doesn't survive".
- SETTLED (#1869): late morning, on foot from his own homestead down his track (no horse of his at the start),
  not a dawn ride.

## Sources

DESIGN.md §1, §5, §6, §11; PR #621 DESIGN diff; `config/valley.json`; `docs/briefs/valley-plan.md` §6;
`docs/briefs/showcase-moments.md`; `docs/ROADMAP.md`.
