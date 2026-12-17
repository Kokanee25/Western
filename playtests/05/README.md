# Playtest 05 evidence

Open the Markdown report first. For the missing widow compare the printed Day Three cast in save-actors.txt with grave/cast.csv and grave/screen.csv. The moment_result rows in cast.csv record the funeral's roster. Empty pose fields mean the actor was absent from that roster. The read folk rows record world positions. State CSV rows combine nearby bridge samples, so use the raw trace for precise order. Headless screen timestamps, bridge times and moment timelines have different origins.

## Replaying the runs

Use a fresh scratch directory. The Python launchers expect a Linux Godot 4.7.2 binary named godot and an imported copy of Western 6335aa23832734355da15da850b88d69f9334139 named game beside this file. Build the native plugin. Use one worker as in the repository's headless CI. Use a separate imported copy named diagnosis with prev/diagnostic.diff applied for the control only. Each launcher creates its own profile under profiles and copies the supplied saves there. Use a new profiles directory so the diagnostic flag starts absent. Run one at a time.

```sh
python3 qa/run.py first 2
python3 qa/run.py dawn 2
python3 qa/probe.py control 2
python3 qa/run.py service 3
python3 qa/replay.py grave 3
python3 qa/run.py joe 4
python3 qa/cot.py door 4
```

The first two launches issue Continue immediately. Later loads wait two seconds to separate startup from reload. The bridge replay files reproduce that difference. To inspect checkpoint actor states without launching the game, run ../godot --headless -s saves.gd inside decode.

The staged tests use a separate temporary project copy. Apply qa/observer.diff and qa/kett.diff there with patch -p1 for those two suites only. Run from that project root with a disposable user profile.

```sh
../godot --headless --fixed-fps 60 -s res://tests/run_tests.gd -- --files=test_no_justice_whole.gd --greybox-ground --no-scatter --no-railway --no-farmhouse --no-street-dress --region=44:0,35
../godot --headless --fixed-fps 60 -s res://tests/run_tests.gd -- --files=test_no_justice_say_true.gd --only=test_kett_said_on_screen_in_town_walked,test_kett_said_on_screen_in_town_carried --greybox-ground --no-scatter --no-railway --no-farmhouse --no-street-dress --region=44:0,35
../godot --headless --fixed-fps 60 -s res://tests/run_tests.gd -- --files=test_funeral.gd --only=test_attended --greybox-ground --no-scatter --no-railway --no-farmhouse --no-street-dress
```

The interrupted batch appears in test_funeral and test_no_justice_carry_room for diagnosis only. Use recheck for the attendance verdict and kett for subtitle verdicts. The runs used a partial checkout. Timings and crowd scheduling may vary.
