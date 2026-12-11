# Playtest: No Justice, 2026-12-11

**How it was played:** headless through the dev bridge, so no pictures. All I had was the words on
the screen (`read screen`: cards, prompts, subtitles and how long each stayed up) and where people
stood (`read people` / `read player`). A few times I used `look` and `read look` to find a door,
which a player would do with their eyes. Times below are game seconds from the start (the clock
restarts after the retry).

**Ending reached: arrest.** Kett locked in a cell; the card said "No Justice is over."
I needed one retry: I went down at the hideout on the first try.

## What I did

1. Started on Main Street. Card: "The doctor's: along Main Street. Go in." Walked to the doctor's.
2. Stood at the door for about 15 seconds with nothing happening, then stepped a metre further in
   and the scene began (27 s).
3. Heard the doctor, Joe and a cowboy. Joe asked "You coming?" I nodded.
4. Black card, then I was at the burned Ute camp. Joe said "Wait here." I waited about a minute
   with nothing on screen, then Joe told me what happened (red shirt, six horses, the hat).
5. Card: "Their trail goes on south-east, toward the rimrock: follow it with Joe." I walked
   south-east; the ride to the hideout started on its own.
6. Card: "The hideout's over the brow below you. Go up quiet." I crouched and crept in with my gun
   out. At about 25 m the gang saw us and the fight started. I was shot in the chest and gut, ran
   back, packed the wound, went back to Joe (he was down, out cold), killed Lew, made Pete give up,
   then went down myself.
7. Woke "at the doctor's, 6 hours on". A card offered "Enter: ride back out with Joe and try it
   again." I pressed Enter. The connection dropped for ~15 s, then I was back above the hideout.
8. Second try: crept to 35 m with the gun holstered, then drew and fired first. Fought it out
   from one spot: Lew and Dutch dead, Pete and Amos gave up, Boyd ran. I was never hit.
9. Card: "The red shirt's barred in the shack. Force the door: kick it (hold E, let go), right up
   to it." Took me a long time to find the door (see below). Kicked twice: "The bar holds. Again."
   Third kick: "The door gives."
10. Kett: "I'm done! I ain't heeled! ... take me in!" Prompt: "He's given up. G: bind him and take
    him in." Pressed G. Kett begged, Joe said "Take him. Go on. See what your badge does."
11. Black card, back in Salt Creek. "Walk him to the jail's door." Walked to the jail. "You lock
    Kett in a cell." Then: "No Justice is over. Kett's in a cell; the town will hear who brought
    him in." After that, nothing more. I waited 50 s more; Joe just stood in the street.

## What do I do now? (per beat)

| Beat | What do I do now? | How long I didn't know |
|---|---|---|
| Start: "The doctor's: along Main Street. Go in." | Clear: go to the doctor's. | 0 s. But the card was gone after 5 s. |
| Arrived at the doctor's door, nothing happens | Don't know. Am I in? Is the scene broken? | ~15 s, until I stepped further in by luck. |
| Doctor/Joe/cowboy talk | Listen. | 0 s |
| "Nod or shake your head (move your view)." | Clear: answer Joe. | 0 s |
| "Joe goes out to the horses." then I'm somewhere else | Don't know where I am. The ride card flashed for 0.02 s, so I never read "18 minutes" or "Ute camp". | Worked it out from Joe's lines later. |
| Joe: "Wait here." | Wait. | 0 s, but... |
| Nothing on screen for ~45 s, then "(Joe goes on alone ... stands a long while.)", then ~57 s more of nothing | Is it still waiting, or am I meant to do something? | ~1.5 min total of not being sure. |
| "Their trail goes on south-east ... follow it with Joe." | Roughly clear: go south-east. No marker, no named place. Joe stood still waiting for me. | ~20 s deciding which way. |
| "The hideout's over the brow below you. Go up quiet." | Clear: sneak up. But what then? Shoot first? Wait for Joe? | Never told. I guessed. |
| Fight starts | Fight. But the lines came so fast (0.1–0.5 s each) I couldn't read who was where. | The whole fight. |
| Joe: "Harlan. Behind." (four times) | Don't know. Is someone behind me? Does he want me behind him? | Never worked it out. |
| Woke at the doctor's: "Enter: ride back out with Joe and try it again." | Clear. | 0 s |
| After the fight on try 2: nothing on screen for ~20 s | Don't know. Joe's "Red shirt's running! The shack!" was up for 0.02 s. | ~20 s, then the kick card came. |
| "Force the door: kick it ... right up to it." | Clear what, not where. Found no door at first. | ~2.5 min of game time walking round the shack. |
| "The bar holds. Again." / "The door gives." | Clear. | 0 s |
| Kett: "take me in!" then "G: bind him and take him in." | Clear. | ~7 s between his line and the prompt. |
| Back in town: "Walk him to the jail's door." | Clear. | 0 s |
| "No Justice is over." | It's over. But now what? Nothing says free roam, sleep, or the next mission. | Indefinitely. |

## What broke

- **The ride cards flash and vanish.** "You ride out with Joe on the trail to the Southern Ute camp.
  18 minutes." was up for 0.02 s, drawn over by "Joe goes out to the horses." The ride home
  ("You ride back to Salt Creek, Kett tied on his horse ...") was up for 0.01 s. A player never
  sees either. The ride to the hideout (5 s) was fine.
- **Pressing Enter to retry dropped the game's connection for ~15 s.** It came back by itself at
  the hideout, but for a player that would look like a freeze. The log also showed a warning that
  the load missed a covered wagon and two barrels.
- **Joe killed the men who had given up.** Pete and Amos both surrendered (one out cold); a minute
  later both were dead and Joe said "That one is down." That may be meant (it's Joe), but the
  screen never said so. I only found out from the list of people.
- **The arrest prompt came while a door was still in the way.** Standing by Kett, the game still
  said a door was between us (0.3 m), yet G worked. Fine for me, odd if a player sees a shut door.
- **"E: ride somewhere" popped up** while I was hunting for the shack door. Pressing E there to
  kick (as the card says, "hold E") could ride me away mid-mission.
- **When I went down the wound card said "Hit in the forearm"** as the cause ("Dutch's ball. Hit
  in the forearm.") though I had a holed lung and a gut shot. A forearm wound reads like a silly
  reason to be carried home.

## What was flat or confusing

- **The doctor's scene didn't start at the door.** "Go in" took me to the step; nothing happened
  until I happened to step further in. Then I was facing away from Joe and the doctor; when I
  turned to Joe there was a wall board 0.3 m in front of my face.
- **Most lines are up too short to read.** Joe's "I want the men who did it." 2.1 s, "Does it do
  anything?" 3.6 s, the doctor's long line 5.4 s, the camp story lines 3–6.6 s. In the fight,
  nearly every line was under a second, many under 0.2 s ("Red shirt's running! The shack!" 0.02 s,
  "The red shirt's barred himself in the shack." 0.17 s). The fight's story beats are lost.
- **The gang shout the same lines over and over.** "There's only two of 'em!" at least ten times,
  from every man. "Hey! Mind where you're aiming!" and "Where'd he go?" too.
- **Joe's "Harlan. Behind."** said four times while I was packing my wound. I never understood it.
- **Long silent waits at the camp.** About 45 s, a one-line card, then about 57 s more. With no
  pictures I can't say how it looks, but on screen nothing told me I was waiting correctly.
- **No guidance for the approach.** Nothing said whether to wait for Joe's signal, shout, or shoot
  first. The first try I walked in and got shot; the second I fired first from 35 m and won without
  a scratch. Shooting first was much easier.
- **Finding the shack door.** The card says "right up to it" but not where it is. I walked all
  four sides. The door is on the front, in the middle; from the side the game said the door was
  "beyond Kett", which sent me the wrong way.
- **The end has no "what next".** "No Justice is over" was on for 10 s, then nothing. Joe stood
  in the street. Nobody spoke. No hint of free roam, the saloon, or sleeping.

## What was fun

- Joe at the camp: the hat won at monte "from a Texas man ... He lied about the cards, too," and
  "A Ute kills a white man, the whites burn the camp. So today I'm a cowboy." Best writing in the run.
- The gang breaking: "Oh God, Lew...", "Pete's quit on us!", "Amos's quit on us!", "I'm gone!"
  Men giving up and running felt real, not a shooting gallery.
- Boyd: "That was a good hat, you son of a—" cut off. Lovely callback.
- Kicking the door: "The bar holds. Again." then "The door gives." Simple and physical.
- Kett's begging: "Bless you, Deputy ... I'll come quiet as a lamb," then "They'll not keep me,
  Deputy," and Joe's "See what your badge does." The arrest ending feels sour in the right way.
- Waking at the doctor's with a retry offer was gentle and clear.

## The top three things to fix

1. **Lines and cards vanish before they can be read**, worst in the fight and on the two ride
   cards (0.01–0.02 s). Story beats ("the red shirt's in the shack") are lost.
2. **Tell the player where to go when it matters:** the doctor's scene should start at the door,
   and the shack's door should be findable from the card. I lost ~15 s and ~2.5 minutes there.
3. **Retry froze for ~15 s, and the ending leaves you with nothing to do next.** Smooth the retry,
   and after "No Justice is over" say what the evening holds.
