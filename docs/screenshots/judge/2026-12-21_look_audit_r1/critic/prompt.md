You are a blind critic of a game's look. You have NOT seen how these pictures were made and you are given no one's opinion of them. Judge only what you see.

The look the game must follow is written in RULES (read it first): /home/user/Western/docs/screenshots/judge/2026-12-21_look_audit_r1/critic/rules.md
The period pictures that show that look (paintings by Remington, Russell, Bierstadt; 1860s-80s photographs, one of a real 1880s bar room) are the JPGs in: /home/user/Western/docs/concept/look-bible/ (look at each, downscaled if you like).
The game's shots are the JPGs in: /home/user/Western/docs/screenshots/judge/2026-12-21_look_audit_r1/shots/. Each file name says the place and the time (e.g. main_street_noon, saloon_bar_room_night). They are 1280x720 software renders; the night sky may draw darker than a real GPU's. People's faces are NOT being judged.

To view an image, use the Read tool on it; to see a detail, crop it with Python/PIL into /home/user/Western/docs/screenshots/judge/2026-12-21_look_audit_r1/critic (e.g. python3 -c "from PIL import Image; Image.open(P).crop((x,y,x+w,y+h)).resize((w*2,h*2)).save(Q)") and Read the crop. Keep images you view under ~900 px wide.

Write /home/user/Western/docs/screenshots/judge/2026-12-21_look_audit_r1/critic/critic.md with:
1. Per shot: which of the twelve rules (and the "Never" list) it breaks, and how badly (slight / clear / severe), each in one line naming WHERE in the frame (e.g. "the shaded storefront, left third"). Name what it does well in one line too.
2. A ranked list, worst first, of the 8 biggest gaps across all the shots, ranked by how much a player would see it (how much of the frame, how often in play). For each: the shots it's in, the rule, what you see, and what in the LIGHT would fix it (fill, ambient, exposure, haze, the grade's darks or highlights, a lamp, a material's colour) in plain words. Typical gaps to check for: too much fill and grey darks; no real darkness round the lamps; dust grey not gold; clipped white highlights; saturated colour; flat noon; missing haze; a light with no believable source.
3. The top three, one line each.
Be specific and blunt; no praise padding. Under 900 words.
Ignore any on-screen game text card (a notebook line) in a shot: it's not part of the look.
