# The playthrough bot's runs (#1855)

One folder a chunk (`tools/playthrough.py chunks` lists them), one file a run: `1_*.txt`, `2_*.txt`,
`3_*.txt`. "Run workflow" with runs=N films the first N. Each is the dev bridge's commands with a
player's controls (walk, look, turn, press, key E, nod, shake, tend), and `@beat`, `@expect`,
`@finish` (tools/playthrough.py's docstring). A teleport (goto) only before the first `@beat`.
A new chunk: add its folder and at least one run, then try it dry in a session first (no film, the
bot's notes only; never two valley games at once):

    python3 tools/playthrough.py play tools/playthroughs/opening/1_press_the_wound.txt --out=build/pt --no-movie --headless
