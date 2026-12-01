## The playtest

**The playtest** (`tools/playtest.md`, its instructions; `tools/playtest.py start|shot NAME|stop`):
a fresh sub-agent that hasn't read the code plays the game through the bridge (it's told not to
open the code or the design) and writes `docs/playtests/<date>.md` with its screenshots in
`docs/playtests/<date>/`: what broke, what was flat or confusing, what was fun, the top three.
Start it with the Agent tool: "read tools/playtest.md and follow it; don't read the code".
