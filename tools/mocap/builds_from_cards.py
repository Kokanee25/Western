#!/usr/bin/env python3
"""Each person's body build from his card (#1697): docs/story/people.json's `body` word through
config/body_builds.json's `words` (its `overrides` win), written into that file's `people`, so the
game doesn't read the 500 KB cards to pick a man's clips. Run after the cards change:
    python3 tools/mocap/builds_from_cards.py
tests/test_body_builds.gd fails when the map and the cards disagree."""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def build_of(body, words, average):
    """A card's body word (e.g. 'woman, stout', 'heavy', null) -> a build."""
    text = (body if isinstance(body, str) else "").lower()
    for w, b in words.items():
        if w in text:
            return b
    return average


def main():
    path = os.path.join(ROOT, "config", "body_builds.json")
    cfg = json.load(open(path))
    cards = json.load(open(os.path.join(ROOT, "docs", "story", "people.json")))["people"]
    people = {}
    for pid in sorted(cards):
        b = cfg["overrides"].get(pid) or build_of(cards[pid].get("body"), cfg["words"], cfg["average"])
        if b != cfg["average"]:
            people[pid] = b
    cfg["people"] = people
    with open(path, "w") as f:
        json.dump(cfg, f, indent=2)
        f.write("\n")
    counts = {}
    for pid in cards:
        b = people.get(pid, cfg["average"])
        counts[b] = counts.get(b, 0) + 1
    print("builds:", counts)
    return 0


if __name__ == "__main__":
    sys.exit(main())
