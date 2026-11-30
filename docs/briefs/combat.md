# Brief: tactical gunplay and combat (**proposed, not approved**)

> **Status: proposed, not approved.** An outside brief Sean uploaded on 2026-11-28 (#1346), kept here
> as he gave it, below the line. It is **not canon and not a plan**: nothing in it is built from this
> file. It was checked against the repo in **`docs/reviews/2026-11-combat-audit.md`** (what already
> exists, the gaps, the staged plan); read that first. Where it differs from a decision already
> made, the decision stands until Sean says otherwise:
> - **The arsenal is decided** (#733): Colt, coach gun, Winchester 1873, Sharps, derringer, knife,
>   dynamite. The brief's **Schofield** is not in it (a question for Sean, not a step).
> - **"The New Occidental"** is saloon B's sign (#886); the slice's saloon is saloon B.
> - **The slice comes first** (#953): the brief's "combat vertical slice" feeds the slice's own
>   fights (No Law's night, the hideout, the cabin), not a separate track.
> - **"Harlan's inability to shoot unarmed people" is not a rule** (Sean, 2026-11-28: "there are no
>   rules in the game - if you shoot someone unarmed that's on the player"). The player can shoot
>   anyone; the town judges the deed (DESIGN.md §9, §10). Nothing is to be built that stops the shot.

---

# SALT CREEK
## Tactical Gunplay & Combat Development Brief

**Document status:** Proposed design direction and implementation roadmap; not yet approved as canon.
**Prepared:** November 28, 2026
**Audience:** Claude Code / Salt Creek development team
**Project:** Salt Creek — first-person immersive-sim Western, set in southwestern Colorado in 1882
**Engine:** Godot, with existing project-specific physics and simulation systems

---

## 0. Instructions for Claude

This document consolidates the combat design research and recommendations discussed with the project owner. Treat it as a design brief, not authorization to rewrite the entire combat stack.

Before implementing:

1. Audit the current repository, including combat, weapons, first-person animation, NPC AI, audio, damage, destruction, navigation and test infrastructure.
2. Identify what is already implemented, partially implemented, absent or in conflict with this proposal. Cite actual file paths, symbols and relevant existing tests.
3. Preserve working systems and approved story/gameplay decisions. Prefer extending existing interfaces to replacing them.
4. Propose a staged Combat Vertical Slice with explicit dependencies, scope, performance budgets, regression tests and human playtest gates.
5. Prioritize a single exceptional revolver and one replayable saloon encounter before broadening the arsenal or mission content.
6. Distinguish automated correctness from subjective game feel. Headless tests cannot prove that combat is fun.
7. Treat numerical targets and effort allocations in this document as proposed starting points, not established project benchmarks or industry standards. Confirm target hardware and owner approval before locking them.
8. Do not introduce every proposed mechanic at once. Identify minimum viable implementations, instrumentation and rollback paths. Avoid unnecessary new abstractions where existing ones suffice.

**First requested deliverable:** a repository-grounded combat gap analysis and a prioritized implementation plan for owner review. Do not assume the features described below are missing merely because they are proposed here.

---

## 1. Combat vision

Salt Creek should occupy a relatively underserved space in the shooter genre: **a slow, lethal, first-person Western where gunfights are won through judgment, composure, awareness and improvisation rather than sheer reaction speed.**

The game's existing direction — physical projectiles, manually cocked revolvers, destructible furniture, environmental fires, ragdolls, physical interactions and small groups of enemies — supports tactical combat rather than conventional arcade shooting. Tactical must not mean cumbersome. Weapons should feel exceptionally responsive while the decisions surrounding their use remain deliberate.

### Five core qualities

| Pillar | Design intent |
|---|---|
| Satisfying | Every shot produces substantial, coherent audiovisual and physical feedback. |
| Tense | Missing a shot has consequences; downtime between shots matters. |
| Intelligent | Enemies behave like people who want to survive. |
| Dynamic | The physical environment changes throughout the fight. |
| Memorable | Players remember individual gunfights rather than their kill counts. |

Prefer three convincing enemies in a saloon for 60 seconds to twenty-five generic enemies in five minutes. The game is not a military simulation or an arcade shooting gallery. It is a Western immersive sim in which combat is one part of a living world.

### Reference games

| Game | What to study | What not to inherit uncritically |
|---|---|---|
| Hunt: Showdown 1896 | Deliberate weapon handling, tension between shots, sound design, information as a resource | Its multiplayer-specific balance and pacing |
| F.E.A.R. | Enemy communication, believable reactions, environmental awareness, adaptive encounters | The exact architecture if simpler existing systems suffice |
| Red Dead Redemption 2 | Physical impact, character reactions, weapon personality, cinematic presentation | Its full combat model or reliance on assisted targeting |
| Insurgency: Sandstorm | Lethality, weapon weight, sound, vulnerability | Modern military systems and unnecessary simulation complexity |
| Dishonored 2 | Systemic interactions, environmental problem-solving, multiple encounter resolutions | Powers or mechanics inconsistent with the Western setting |
| Call of Juarez: Gunslinger | Western weapon presentation, animation personality, satisfying impacts | Arcade scoring and rapid combat pacing |

**Target synthesis:** Hunt's gunplay, F.E.A.R.'s believable enemy intelligence, RDR2's physical presentation and Dishonored's systemic freedom.

## 2. What makes shooting fun?

The research framing for this brief is that game feel emerges from responsiveness, coherent feedback, player agency and enjoyable challenge. Game-feel literature discusses amplification of feedback, physical coherence and natural responses to player intent; impact-feedback research discusses sound and camera behavior. These principles are more useful than simply adding larger effects or more detailed ballistic simulation.

### Four layers of shot feedback

```text
                    PLAYER INPUT
                         |
                 A READY WEAPON FIRES
                         |
    +--------------------+--------------------+
    |                    |                    |
    v                    v                    v
 WEAPON RESPONSE     PHYSICAL RESPONSE     HUMAN RESPONSE
 recoil, sound,      projectile, impact,   injury, fear,
 animation, flash,   debris, material      movement, dialogue,
 smoke               damage                morale
    |                    |                    |
    +--------------------+--------------------+
                         |
                    WORLD RESPONSE
             broken objects, civilian reactions,
                   lasting consequences
                         |
                 THE SITUATION CHANGES
                         |
                 NEW PLAYER DECISION
```

Most shooters concentrate on weapon response and physical response. Salt Creek can differentiate itself through human response and world response. Feedback should communicate the result of an action, not just make the screen louder or busier. Ensure the player can understand what happened, why, and what choices remain.

## 3. Weapon handling and gun feel

Crytek's Hunt weapon-design discussion emphasizes control and understandable misses. Bungie's first-person animation presentation is a reference for physicality and responsiveness. For slower period weapons, each firing cycle matters more.

### Weapon mechanics

| Mechanic | Proposed behavior |
|---|---|
| Trigger response | Immediate when the weapon is ready; blocked states must be readable. |
| Manual cocking | Retain as a core mechanic. |
| Weapon inertia | Noticeable but not sluggish. |
| Recoil | Distinct per weapon, predictable enough to master. |
| Aim sway | Subtle and influenced by character state. |
| Reloading | Individual cartridges where appropriate; interruptible animations. |
| Ammunition tracking | Persistent per weapon. |
| Weapon obstruction | Readable physical response near walls and objects. |
| Hip firing | Governed by in-game weapon orientation. |
| Bullet spread | Minimize arbitrary randomness. |
| Hit markers | Off by default; consider accessibility options. |
| Crosshair | Optional accessibility setting. |
| Slow motion | Avoid as a routine combat mechanic. |

Build or extend a common procedural weapon-handling framework rather than individually scripting every possible animation for every gun. Use configurable in-game mass, inertia, recoil curves, animation timings, handling characteristics, mechanical sounds and effects. Avoid duplicating the current weapon state machine or introducing incompatible sources of truth.

### Weapon personality

- **Single Action Army:** deliberate, dependable, mechanically satisfying; the signature weapon of Salt Creek and first vertical-slice priority.
- **Schofield:** a different rhythm and mechanical identity, particularly during reloads.
- **Winchester 1873:** substantial perceived weight, a satisfying lever-action animation and strong mechanical audio.
- **Double-barrel coach gun:** dramatic audiovisual feedback, imposing presence and significant commitment between firing and reloading.

These weapons should feel mechanically different, not merely have different damage statistics. Expand the arsenal only after validating the shared handling foundation.

### Procedural animation layers

Combine independent animation layers rather than relying on a single baked firing animation:

- Hand and arm movement, including IK where suitable.
- Weapon recoil and recovery.
- Subtle independent camera movement.
- Breathing and stance.
- Movement inertia.
- Mechanical component animation.
- Environmental obstruction.
- Injury and fatigue effects.

The same revolver should look and feel different when Harlan is standing calmly, exhausted, wounded or moving through a confined space. None of these layers should disconnect the controls from player intent. Keep camera effects independently tunable for accessibility and motion comfort.

## 4. Sound design

Crytek describes readable feedback, immersion and emotion as pillars of Hunt's audio design. Insurgency: Sandstorm also uses sound, lethality and a minimal interface to create tension. Treat audio as a combat mechanic, not an effect added at the end.

### Gunshot audio architecture

| Layer | Purpose |
|---|---|
| Initial report | Sharp, immediate firing feedback. |
| Low-frequency body | Perceived weight and power. |
| Mechanical action | Distinct movement of in-game weapon components. |
| Environmental reflection | Different acoustic character for a room, street, canyon, mine or open terrain. |
| Impact | Readable material-specific feedback: wood, glass, metal, earth and other surfaces. |
| Environmental aftermath | Falling debris, rattling objects and NPC reactions. |

The same revolver should sound substantially different inside the saloon, outside the homestead and inside the mine. Use layered variations and acoustic zones; avoid requiring an expensive full acoustic simulation before establishing a good mix.

The quiet between shots matters: floorboards creaking, breathing, enemy speech, a cartridge falling, glass crunching under boots and a chair scraping across the floor. Spatial cues must be meaningful, with appropriate occlusion and distance behavior. Keep loudness comfortable and provide accessibility options for important auditory cues.

**Example:** After an exchange of gunfire in the saloon, the piano has stopped, smoke is hanging in the room and the remaining enemy is obscured. The player hears something fall from a shelf. The simulation creates tension without a scripted cinematic or music cue.

## 5. Enemy AI: human combat behavior

F.E.A.R. is a reference for goal-oriented action planning and for communicating AI intentions through dialogue. Salt Creek's typical encounter of two to five active enemies gives us an opportunity to prioritize individual behavioral depth over large crowds of combatants.

Build or extend a human combat behavior system, rather than a generic enemy controller. Use existing AI architecture where possible; the design does not mandate a new GOAP implementation.

### Individual characteristics

| Attribute | Effect on behavior |
|---|---|
| Courage | Willingness to remain in a fight. |
| Experience | Quality of decisions under pressure. |
| Composure | Ability to maintain control when frightened. |
| Aggression | Willingness to initiate conflict. |
| Loyalty | Whether an NPC abandons or helps companions. |
| Self-preservation | Likelihood of retreat or surrender. |
| Pain tolerance | Response to injury. |
| Awareness | Ability to notice environmental changes. |

Two enemies with identical weapons can behave differently. An inexperienced outlaw might panic at the first shot, while a veteran remains calm. A loyal gang member might refuse to abandon a wounded brother. Start with a small number of clearly distinguishable profiles before adding a complex personality simulation.

### Illustrative decision loop

```text
Perceive environment (what this NPC actually knows)
    -> Assess situation (health, fear, allies, surroundings)
    -> Evaluate available actions
         - Engage
         - Seek safety
         - Communicate
         - Help a companion
         - Retreat
         - Surrender
    -> Choose and commit to an action
    -> Reassess when relevant events or conditions change
```

Enemies should be able to back out of fights, lose their nerve, surrender, help injured companions and react to environmental changes. They should experience the same basic weapon limitations as the player: no invisible ammunition supply, magical knowledge of the player's position or unexplained immunity to environmental hazards.

**Intelligent AI is not necessarily AI that is difficult to defeat. It is AI whose behavior makes sense.**

### Dialogue as a gameplay system

Bind combat barks to actual intentions or events instead of playing random lines. Prevent bark spam, contradictory calls and dialogue that gives NPCs knowledge they do not have.

| Event | Example dialogue |
|---|---|
| Companion wounded | “Jesus, they've got Charlie!” |
| Lost sight of Harlan | “Where the hell did he go?” |
| Weapon empty | “I'm dry!” |
| Morale breaking | “This ain't worth dying over!” |
| Fire spreading | “The damn place is burning!” |
| Companion fleeing | “Don't you leave me here!” |
| Surrender | “All right! All right! I'm done!” |

This makes AI decisions legible and provides information without interface indicators. Where feasible, speech should originate from the actual NPC in the world and follow the same audio-occlusion rules as other sounds.

## 6. Damage, physical reactions and lethality

Avoid the conventional model where enemies absorb many shots and behave normally until their final health point disappears. Use a gameplay injury system that affects NPC capabilities without requiring a detailed medical simulation.

| Condition | Possible gameplay effect |
|---|---|
| Minor injury | Pain response or temporary interruption. |
| Significant arm injury | Reduced in-game weapon-handling ability. |
| Significant leg injury | Impaired movement. |
| Serious injury | Reduced morale or withdrawal. |
| Incapacitated | Unable to continue fighting. |
| Fatal injury | Physical collapse. |

Use consistent, readable game rules and distinguish wounded, incapacitated, surrendering and dead characters. Respect the existing narrative/gameplay direction regarding Harlan's inability to shoot unarmed people; verify its exact scope and existing implementation before modifying it.

### Active physical reactions

Invest in the transition between authored animation and physical simulation. A character should not instantly switch to a lifeless ragdoll after every hit. Depending on the in-game impact and surroundings, characters may stumble, drop an object, reach for nearby support, collapse against furniture or lose balance.

Extend existing ragdoll and destruction systems where appropriate through animation blending, inverse kinematics and controlled physical reactions. Avoid expensive full-body simulation for every background NPC. Use consistent transitions, collision handling and recovery states; avoid exaggerated impulse or repetitive reactions.

## 7. Environmental destruction as combat gameplay

This may be Salt Creek's strongest opportunity for differentiation. Destruction must change encounter state rather than serve only as spectacle.

| Environmental system | Gameplay consequence |
|---|---|
| Destructible furniture | Room layout and available interactions change. |
| Breakable windows | Visibility and movement options change. |
| Lantern fires | Light and hazardous areas change. |
| Smoke | Visibility changes for player and NPCs. |
| Physical debris | Traversal conditions change. |
| Movable furniture | Improvised physical interactions become possible. |
| Structural damage | Changes to the building may persist. |
| Dropped weapons | NPC available actions change. |
| Breakable doors | Accessibility changes. |

A table is not merely a prop: it can be moved, broken, overturned, interacted with by an NPC and left in pieces after an encounter. These interactions should share a coherent world state. Navigation, perception, sound, lighting and persistence should respond to relevant changes without expensive global recomputation every frame.

Encounter design should offer multiple possible solutions and reasons to adapt. Prefer interconnected existing mechanics to bespoke scripted solutions. Use event-driven updates, bounded simulation work, debris sleeping/cleanup and persistence appropriate to the project's performance budget. Verify the existing destruction pipeline rather than assuming a new one is needed.

## 8. The rhythm of a Salt Creek gunfight

Arcade shooters often maintain excitement through frequent action. Salt Creek should maintain it through anticipation and uncertainty. The moments between shots should be almost as engaging as shooting itself.

```text
Tension
  high |          /\           /\               /\
       |         /  \         /  \             /  \
       |        /    \_______/    \___________/    \
   low |_______/                                    \_____
       +--------------------------------------------------> time
       Anticipation   First shot / recovery   Exchange   Aftermath
```

*Conceptual pacing curve only; not measured gameplay data.*

The sequence is not mandatory or scripted: anticipation, sudden action, recovery, further exchanges, a climax and an aftermath can emerge from the simulation. Changing circumstances should force reconsideration of current actions. Western films are particularly good at anticipation: a confrontation can develop over two minutes and resolve in seconds. The previously discussed saloon standoff is a promising interactive example.

Avoid constant combat music, relentless enemy waves or excessive effects that obscure the quiet moments. Give players room to observe, make choices and recognize consequences.

## 9. Realism versus fun

The objective is **authenticity without tedium**. Selectively simulate features that contribute to game feel, readable consequences, atmosphere or meaningful decisions. Insurgency's developer discussion is a useful reference for selective compromises in realism.

| Feature | Priority |
|---|---|
| Mechanical weapon operation | Essential |
| Responsive controls | Essential |
| Physical impacts | Essential |
| Enemy self-preservation | Essential |
| Spatial combat audio | Essential |
| Persistent environmental damage | Essential |
| Injury-based behavior | High |
| NPC surrender | High |
| Physical weapon obstruction | High |
| Psychological stress | High |
| Complex wound treatment | Low |
| Detailed internal ballistics | Low |
| Random weapon malfunctions | Low |
| Extensive weapon maintenance | Low |
| Complicated button combinations | Avoid |
| Excessive camera shaking | Avoid |
| Bullet-sponge enemies | Avoid |

Do not confuse complexity with quality. If a new simulation adds CPU cost, player friction or maintenance burden without improving the experience, simplify or remove it.

## 10. Development strategy: combat laboratories

Given Salt Creek's AI-led Godot development process, establish or extend a dedicated combat laboratory. Do not attempt to perfect combat while simultaneously expanding missions, cinematics, the town and the entire valley.

| Laboratory | Purpose |
|---|---|
| 01 — Weapon range | Isolate recoil, responsiveness, animation, audio, accuracy, reloading and material impacts. |
| 02 — Saloon | Test three enemies, furniture, civilians, glass, lighting, smoke and dynamic destruction. |
| 03 — Main street | Test spatial audio, NPC perception, longer-distance encounters and civilian behavior. |
| 04 — Farmhouse | Test environmental interactions, different encounter resolutions, NPC coordination and surrender. |
| 05 — Mine | Test darkness, confined environments, sound reflections, smoke and environmental hazards. |

These can reuse existing scenes or fixtures rather than requiring five new environments. Start with the range and saloon; create the remaining labs only as their test coverage becomes necessary.

Each lab should support deterministic test seeds where feasible, configurable enemy behavior, recorded player inputs, automated resets and combat-event logging. Capture reproducible conditions and tolerances for physics that may not be bitwise deterministic across platforms. Use headless tests for logical correctness and regression coverage, and rendered builds for feel, visuals, audio and performance.

### Proposed development sequence

| Phase | Focus | Priority / gate |
|---|---|---|
| 1 | Weapon feel | Critical: perfect one revolver before expanding the arsenal. |
| 2 | Impact and physical reactions | Critical: every shot produces coherent feedback. |
| 3 | Combat AI | Critical: perception, decision-making, communication and morale. |
| 4 | Environmental integration | High: connect destruction, smoke, fire, physics and AI. |
| 5 | Encounter design | High: develop varied, replayable small-scale combat. |
| 6 | Persistent consequences | Later: connect combat outcomes to the town and story. |

These phases are proposed sequencing, not a strict waterfall. Establish a thin end-to-end integration early, then improve each subsystem through iterative testing. Record baselines before changes.

### Suggested engineering workflow for each phase

1. Inventory current behavior and identify relevant tests.
2. Define a narrowly scoped change with explicit player-facing intent.
3. Implement configurable parameters and debug instrumentation where useful.
4. Run automated regression scenarios and profile performance.
5. Produce a playable build or reproducible scene for human evaluation.
6. Compare against the baseline, record feedback and tune.
7. Merge or expand only when correctness, performance and feel gates are met.

## 11. Combat quality standards and acceptance criteria

The following targets are proposed starting hypotheses. Validate them on agreed target hardware with real players; they are not measured current performance or industry standards.

| Metric | Initial target |
|---|---|
| Trigger feedback | Begins on the next rendered frame when the weapon is ready; instrument input-to-feedback timing. |
| Combat frame rate | Stable 60 FPS on defined target hardware; also inspect frame-time spikes. |
| Typical active enemy count | 2–5. |
| Typical gunfight duration | 20–90 seconds, with flexibility for narrative or systemic variation. |
| Viable encounter solutions | At least 3 materially different approaches or outcomes in the vertical slice. |
| Enemy perception | No unjustified knowledge; decisions are traceable to valid observations or communication. |
| Environmental state | Persists after combat to the extent specified by the scene's persistence rules. |
| NPC ammunition | Consistently tracked according to game rules. |
| Death causality | Understandable to the player. |
| Reload interruption | Preserves correct weapon state and inventory. |
| Physics performance | No substantial combat-related stalls; set measurable thresholds after profiling. |

### Suggested automated coverage

- Weapon state transitions, including cocking, firing, empty state and interrupted reloads.
- Ammo conservation and consistency across animation interruptions and scene resets.
- Recoil recovery and feedback-event ordering; no duplicate or missing events.
- Material-impact dispatch and appropriate physical effects.
- NPC knowledge boundaries, morale transitions, surrender, incapacitation and retreat behavior.
- Environmental changes reach dependent gameplay systems without stale navigation or perception state.
- Persistence, cleanup, save/load where supported and repeatable scenario resets.
- Stress runs for smoke, fire, debris, destructible furniture and active NPCs, with CPU/GPU/physics measurements in appropriate builds.

Automated checks validate correctness and reproducibility. Human playtests determine whether the combat is enjoyable.

### Combat playtest scorecard

Copy this scorecard for each significant build. Use 1 = poor, 3 = acceptable and 5 = excellent. Collect independent scores before discussing results to reduce anchoring.

| Category | Score (1–5) | Observations |
|---|---:|---|
| Weapon responsiveness | | |
| Weapon weight and feel | | |
| Gunshot sound quality | | |
| Physical impact feedback | | |
| Enemy intelligence | | |
| Enemy believability | | |
| Combat tension | | |
| Fairness | | |
| Environmental interaction | | |
| Desire to replay the encounter | | |
| **Overall (mean of ten scores)** | | |

**Build/commit:**
**Scenario and seed:**
**Hardware and graphics settings:**
**Input device:**
**Playtester:**
**Attempts / duration:**
**Most memorable moment:**
**What felt wrong or unfair:**
**What was unclear:**
**Would you replay this without a mission reward? Why?**
**Performance observations:**
**Next changes to test:**

A proposed aspirational target is an average of at least 4.5/5 in independent playtests before scaling combat content. Do not use the mean alone to hide severe weaknesses in responsiveness, fairness or performance. Sample sizes, tester experience and repeatability matter; the project owner should decide final release thresholds.

## 12. Where to invest development effort

| Area | Proposed share of combat development effort |
|---|---:|
| Enemy intelligence and behavior | 25% |
| Weapon handling and animation | 25% |
| Sound design | 20% |
| Physical impact and injury reactions | 15% |
| Environmental integration | 10% |
| Ballistics refinement | 5% |
| **Total** | **100%** |

This is a prioritization heuristic, not a staffing estimate or schedule. Salt Creek has already invested significantly in physics, destruction and simulation according to previous development discussions. The next major gain in perceived quality may come from animation, audio and human behavior rather than greater ballistic complexity. A repository audit may change these allocations.

## 13. Research references and further study

The following developer resources were carried over from the original discussion. Links and claims have not been independently rechecked during this file conversion. Claude should verify source availability and original context before treating any specific claim as a confirmed research finding. The broader game-feel and encounter-pacing studies mentioned in the discussion did not have complete bibliographic details in the available text; they are not represented here as verified formal citations.

| Resource | Design lesson |
|---|---|
| [Hunt: Inside the Weapon System with David West](https://www.huntshowdown.com/news/inside-hunt-s-weapon-system-with-david-west) | Weapon handling, player control and understandable misses. |
| [Hunt: Sound Design — PlayStation Blog](https://blog.playstation.com/?p=221483) | Audio-driven gameplay, immersion and readable feedback. |
| [Battlefield 6: Game Feel Is the Message — GDC](https://schedule.gdconf.com/session/battlefield-6-game-feel-is-the-message/915257) | Responsive physical gunplay and game-feel principles. |
| [F.E.A.R.: Three States and a Plan — GDC Vault](https://www.gdcvault.com/play/1013394/contactUs) | Adaptive combat AI and goal-oriented action planning. |
| [Bungie: The Art of First Person Animation — GDC Vault](https://www.gdcvault.com/play/1022297/The-Art-of-First-Person) | First-person weapon and camera animation. |
| [Insurgency: Creating Immersion and Intensity — Xbox Wire](https://news.xbox.com/en-us/2021/09/13/creating-immersion-and-intensity-in-insurgency-sandstorm/amp/) | Tactical authenticity and selective realism. |
| [The Level Design Book: Encounters](https://book.leveldesignbook.com/process/combat/encounter) | Encounter structure, meaningful spaces and varied solutions. |

The reference games in Section 1 are also recommended for direct, comparative playtesting. Record observations about the player experience and avoid assuming that a particular proprietary implementation is known merely from observing gameplay.

## 14. Target experience: the New Occidental

*Illustrative encounter, not a newly approved story mission. The saloon name is a working name carried over from the discussion.*

Imagine walking into the New Occidental. Three of the Baron's men are inside. The musicians are playing. Customers are drinking. One of the men recognizes Harlan, and the atmosphere begins to change.

A conversation escalates. Someone draws.

The first gunshot overwhelms the room. The musicians stop playing. Patrons scramble outside. A glass shatters. A lantern falls. One outlaw is wounded and begins calling for his friend.

Smoke gradually obscures the room. Furniture is overturned. One man loses his nerve and runs outside. Another eventually throws down his weapon.

Then silence.

The player hears the floorboards beneath their boots, the fire crackling and the wounded man groaning. Outside, people are gathering to see what happened.

The following morning, the saloon owner is repairing his furniture. A funeral is being arranged. People remember the encounter.

As many of these moments as practical should arise from interconnected systems, rather than a fixed script. Not every replay must produce the same outcome. The aftermath should reflect what actually occurred, not a predetermined body count or sequence.

**Salt Creek's defining combat experience should not be the fastest Western shooter, nor the Western with the most guns or enemies. It should be a Western where every gunfight feels like an actual event that happened in a living world.**

---

## 15. Immediate development priority: Combat Vertical Slice

**Scope:** one saloon, three enemies, one revolver and the minimum necessary supporting systems working together. Reuse existing assets and scenes. Do not wait for all five laboratories, every weapon or a fully persistent town simulation before playtesting the core loop.

### Minimum vertical-slice checklist

- [ ] Establish current repository baseline and record the existing encounter experience.
- [ ] One polished Single Action Army implementation with responsive controls and readable state transitions.
- [ ] Distinct mechanical animation, recoil, recovery and coherent audio/visual feedback.
- [ ] Convincing physical impact and character reactions.
- [ ] Three NPCs with legible, differentiated behavior, valid perception and morale responses.
- [ ] A saloon environment whose relevant furniture, glass, smoke or other existing physical systems affect gameplay.
- [ ] Civilian or musician reactions if already supportable without expanding scope disproportionately.
- [ ] At least three materially different viable encounter approaches or outcomes.
- [ ] Reproducible scenario resets, event logging and automated regression coverage.
- [ ] Measured rendered performance and human playtest results.
- [ ] A documented path toward persistent town and narrative consequences, with later work separated from the minimum slice.

The stretch goal is to make this encounter so enjoyable that the project owner wants to replay it twenty times without an attached mission or story reward. Once the core experience is convincing, expand the shared systems across weapons, environments and missions.

### Requested format for Claude's initial response

| Section | Required content |
|---|---|
| Current implementation audit | Existing systems, file paths, symbols, tests and known limitations. |
| Gap analysis | Implemented / partial / missing / needs validation for each major proposed feature. |
| Architecture | How to extend existing systems without unnecessary replacement or duplication. |
| Phase plan | Small, ordered implementation tasks with dependencies and acceptance criteria. |
| Test plan | Headless regressions, rendered validation, profiling and human playtests. |
| Risks and tradeoffs | Performance, animation complexity, navigation, audio, persistence and scope. |
| Owner decisions | Only meaningful unresolved decisions that affect design or implementation. |
| First recommended task | The smallest high-value next change, justified by the repository audit. |

**Final instruction:** The goal is not to maximize the number of features implemented. The goal is to maximize the quality, tension, readability and replayability of a small Western gunfight while preserving a stable, maintainable game.
