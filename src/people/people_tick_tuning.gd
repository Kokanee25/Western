class_name PeopleTickTuning
extends Resource
## The people's tick bands (PeopleTick, more-cores step 4b; docs/briefs/more-cores.md): a man far
## from the player and from anyone in trouble ticks less often, each tick with the time he missed,
## so he walks, bleeds and looks round at the right rate. Edit config/people_tick.tres, not code.
##
## The band is chosen by distance and the camera (game state), never by frame time: a seeded fight
## is the same fight. What never slows is HumanBody.can_slow's (and his nodes'): a man in trouble,
## on the ground, getting up, on a clip, dragged; and anyone the player aims straight at.

## Past this far (m) from the player and from everyone who can't slow: the middle band ...
@export var near_m := 25.0
## ... and past this, the far band.
@export var far_m := 60.0
## A band is left only this far (m) past its edge, and come back to only this far inside it, so a
## man walking along an edge doesn't flicker between two.
@export var margin_m := 3.0
## How often each band ticks: every Nth physics tick (near: every one).
@export var middle_every := 2
@export var far_every := 4
## A man in the camera's view ticks one band nearer than his distance says ...
@export var seen_nearer := true
## ... the far band's too (false: a far man in view still ticks far). Past 60 m a man is ~15 of the
## 720 lines tall, and a walk's step between two far ticks (every 4th: 15 a second) is under one
## of them: nothing to see, and it was most of what a far man cost (#881: the street's far men are
## in view down it, so they ticked every 2nd, half a near man, not a quarter).
@export var seen_nearer_far := false
## Within this angle (degrees) of the middle of the view (where the gun points): every tick, at any
## distance ...
@export var aim_cone_deg := 8.0
## ... while you aim down the sights (true), or whenever (false). Not aiming, a man in the cone is
## only in view (`seen_nearer`): with the revolver drawn as you walk, the far men down the street
## sat in the cone and ticked every tick (#881).
@export var aim_needs_sights := true
## A calm man (`HumanBody.tick_calm`) looks at another calm man only every this many of his looks
## (Senses), with the time between: their awareness of each other builds as fast, only noticed up
## to a look (0.12 s) later. The player and anyone in or near trouble are looked at every look.
## The street's 25 townsfolk looking at each other were most of the senses' time (#881). 1: off.
@export var calm_look_every := 2
## The tier by sight (docs/briefs/sixty-people.md step 3; #1482): a calm man the player can't see
## (behind him, through a wall, in another building) ticks in the far band however near he is,
## unless he's within `heard_m`, near someone in trouble, aimed at or woken (`HumanBody.wake`: a
## noise, a deed), who all tick as their distance says. Seen means in the camera's view (or his
## shadow is) and a line from the camera to his head, chest or shadow is clear of the world (glass
## lets it through). Off: the bands by distance alone.
@export var by_sight := true
## Within this far (m) of the player a man ticks by distance seen or not: you'd hear him, and he's
## near enough to touch you.
@export var heard_m := 6.0
## A man you can't see who only stands or sits with nothing on (`HumanBody.can_idle`: calm at his post, not
## walking, no chore with his hands, no line in his mouth) ticks every this many ticks (#2145); his senses
## look as often as at `far_every`. At `far_every` or under: off.
@export var idle_every := 8
## A man in view has his line drawn again every this many ticks (spread over the men by their
## index); one coming into view has it drawn that tick.
@export var sight_every := 3
## Seen, he stays seen this long (s) after his last clear line or his leaving the view: a man
## stepping in and out of a doorway, or the player glancing away, doesn't flicker between bands.
@export var seen_hold_s := 0.5
## How far (m) round his chest (and his shadow's points) the view is taken to reach him: an arm,
## a hat brim or his shadow's edge in view is him in view.
@export var sight_radius_m := 1.0
## A shadow is followed out to at most this far (m) from his feet (a low sun's are longer).
@export var shadow_max_m := 20.0
## A man at rest (`HumanBody.can_rest`: limp and lying still, every piece of him asleep in the
## physics) ticks every this many physics ticks, with the time between (he bleeds and dies at the
## right rate, #1486); touched (shot, pushed, a hand on him, the floor gone, a blast, fire), he ticks
## the next tick and every tick till he's still again.
@export var rest_every := 30
## He rests only once he's been still this many ticks (his deform and the last of his fall's easing
## settled; Jolt has already slept him for half a second).
@export var rest_after := 30
## The cap (sixty-people step 12, #1670; Sean's call in #1668): in a big crowd at most this many men
## tick full near you; the rest who would tick full drop one band (every `middle_every`th tick), the men
## you'd notice kept first (PeopleTick._cap). Those who can't slow and the woken always tick full and
## count. Under it nothing changes. 0: no cap. 6 since step 17 (#1735; Sean's C in #1731), from 12.
@export var full_cap := 6
## A man who ticked full last tick ranks this much (m) nearer for the cap, so two at one distance don't
## take turns.
@export var cap_margin_m := 2.0
## Past the cap (sixty-people step 13, #1694; Sean's call A in #1687): of the men the cap drops, the
## nearest this many in your view (or seen within `seen_hold_s`; the aimed, the hurt and those near trouble
## first) tick every `middle_every`th tick; the rest (out of view, or in view farther back) every
## `far_every`th, each on a frame of his own so every frame costs the same. The same `cap_margin_m` keeps
## a man from swapping between the two. 0: everyone the cap drops ticks every 4th. 6 since step 17
## (#1735), from 12.
@export var cap_middle := 6
