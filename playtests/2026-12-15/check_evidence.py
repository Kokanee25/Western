"""Check this capture's evidence with Python 3. This does not launch Godot."""
import json
from pathlib import Path

def rows(name):
    data = [json.loads(x) for x in Path(__file__).with_name(name).read_text(encoding="utf-8").splitlines()]
    assert all(r["row"] == i for i, r in enumerate(data, 1))
    return [None] + data

def shown_at(row, words):
    screen = row["screen"]
    return min(x["shown_at"] for x in screen["text"] + screen["log"] if words in x["text"])

a = rows("A-walk-away.jsonl")
b = rows("B-rescue.jsonl")
assert (len(a)-1, len(b)-1) == (130, 492)
assert "sheriff.care" not in a[25]["facts"]
assert all(a[i]["facts"]["sheriff.care"] == "left him" for i in (35, 61, 74, 116))
assert "freighter" in a[46]["entries"][-1]["text"]
assert shown_at(a[63], "one brought the sheriff in") == 244.1
assert shown_at(a[118], "man who brought the sheriff in") == 512.77
diff = shown_at(a[77], "Heard you brought") - shown_at(a[77], "Left him lying")
assert round(diff, 2) == 5.56
print(f"A | Opposing accounts at the store, {diff:.2f} seconds apart")
assert b[23]["cmd"] == "press shove 0.1" and b[23]["ok"]
assert "sheriff.care" not in b[27]["facts"] and b[34]["cmd"] == "key E"
assert b[37]["facts"]["sheriff.care"] == "good" and b[58]["taken_in_by"] == "you"
assert b[58]["handed_in"] and b[58]["loss_at_doctor"] == .098
assert b[208]["facts"]["day1.feed"] == "hiram"
assert all(b[208]["facts"]["run."+k] for k in ["flour","coffee","hinge","lamp_oil","cartridges"])
assert b[201]["cents"] == 330 and b[228]["cents"] == 230
assert "cody" in b[343]["player"]["seat"]["held"]
assert not b[349]["player"]["seat"]["held"]
lag = shown_at(b[374], "Notebook: He's breathing") - shown_at(b[352], "E: stand up")
assert round(lag, 2) == 16.36
print(f"B | Stand to rescue cue, {lag:.2f} seconds")
assert b[403]["clock"]=="22:46" and b[404]["facts"]["nolaw.earl"]=="alive"
assert "nolaw.earl_died" not in b[404]["facts"]
assert b[409]["facts"]["nolaw.earl_died"]=="door" and b[409]["facts"]["nolaw.carry"]=="on"
assert b[409]["facts"]["note.earl_dead"] and "note.night_over" not in b[409]["facts"]
assert all(b[i]["player"]["carry"]["carrying"]=="earl" for i in [382,395,401,411,418])
gap = shown_at(b[416], "Carry him in to the front room") - shown_at(b[410], "Notebook: Nothing more to do tonight")
assert round(gap, 2) == 19.42
assert "Sleep in a bed" in b[417]["entries"][-1]["next"]
assert b[424]["facts"]["nolaw.carry"]=="laid" and b[424]["facts"]["nolaw.earl"]=="doctor's"
print(f"B | Sleep instruction preceded front-room prompt by {gap:.2f} seconds")
assert b[465]["facts"] == b[483]["facts"] and len(b[465]["facts"])==47
assert b[470]["player"]["at"] == b[481]["player"]["at"]
assert b[470]["player"]["purse"] == b[481]["player"]["purse"] == 250
assert b[476]["save"]["day"] == 2 and b[477]["loading"] == "slot1"
assert all("Day 1" not in str(b[i]["screen"]["text"]) for i in (479,485))
print("B | Reload matched all 47 story facts, position and 250 cents")
