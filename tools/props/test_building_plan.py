"""Checks for the building planner (#2019): python3 tools/props/test_building_plan.py"""
import copy
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import building_plan as bp  # noqa: E402


class BuildingPlanTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.kits = bp._kit_index()
        bp._KITS[:] = [cls.kits]
        cls.plan, _ = bp.load("hotel")  # (#2081: the barber's new props are in the kit now; the hotel's aren't)

    def test_every_plan_is_clean_and_up_to_date(self):
        for name in sorted(f[:-5] for f in os.listdir(bp.PLANS) if f.endswith(".json")):
            self.assertEqual(bp.run(name, only_check=True, kits=self.kits), [], name)

    def test_a_new_prop_needs_a_source(self):
        plan = copy.deepcopy(self.plan)
        p = next(p for r in plan["rooms"] for p in r["props"] if p["kit"] == "hotel_range")
        p.pop("source")
        self.assertTrue(any("period source" in f for f in bp.check(plan, self.kits)))

    def test_a_prop_outside_its_room_is_a_fault(self):
        plan = copy.deepcopy(self.plan)
        shop = next(r for r in plan["rooms"] if r["id"] == "lobby")
        shop["props"][0]["at"] = [40.0, 1.0]
        self.assertTrue(any("outside its room" in f for f in bp.check(plan, self.kits)))

    def test_existing_kits_are_not_new(self):
        news = bp._new_props(self.plan, self.kits)
        self.assertNotIn("chair", news)
        self.assertNotIn("spittoon", news)
        self.assertIn("hotel_desk", news)
        for kid in news:
            self.assertNotIn(kid, self.kits, "a second %s" % kid)

    def test_second_copies_inherit_from_the_first(self):
        twos = [p for r in self.plan["rooms"] if r["id"] == "suite_bed" for p in r["props"] if p["id"] == "wardrobe"]
        self.assertEqual(twos[0]["members"][0]["id"], "carcass")

    def test_days_fit(self):
        days = bp.split_days(bp._new_props(self.plan, self.kits))
        self.assertTrue(days)
        for d in days:
            self.assertLessEqual(d["units"], bp.DAY_UNITS)

    def test_a_fix_is_on_the_plan_but_in_no_day(self):
        fixes = {p["kit"] for r in self.plan["rooms"] for p in r["props"] if p.get("fix") and p["kit"] not in self.kits}
        self.assertFalse(fixes & set(bp._new_props(self.plan, self.kits)))

    def test_a_lighting_plan_is_checked(self):
        # (#2163: saloon B's, a lighting plan alone; its rooms and lights are the census's)
        plan, _ = bp.load("saloon_b")
        self.assertEqual(bp.check(plan, self.kits), [])
        self.assertEqual({r["id"] for r in plan["rooms"]}, {r["id"] for r in plan["_census"]["rooms"]})
        page = bp.render_plan(plan, self.kits, None)
        self.assertIn("The lights the building has", page)
        self.assertNotIn("chatgpt.md", page)
        rooms = copy.deepcopy(plan)["lighting"]["plan"]["rooms"]
        bad = copy.deepcopy(plan)
        lp = bad["lighting"]["plan"]
        lp["rooms"]["bar_room"]["shots"][0]["from"] = [40.0, 2.5, 3.0]
        lp["rooms"]["kitchen"]["shots"] = rooms["kitchen"]["shots"][:1]
        lp["rooms"]["card_room"].pop("motive")
        lp["rooms"]["parlour"] = rooms["office"]
        faults = bp.check(bad, self.kits)
        for said in ("isn't in its room", "two or three key shots", "card_room: no motive", "parlour: not a room"):
            self.assertTrue(any(said in f for f in faults), said)

    def test_quirks_are_checked(self):
        plan = copy.deepcopy(self.plan)
        self.assertEqual(bp.check(plan, self.kits), [])
        plan["quirks"][0]["room"] = "nowhere"
        plan["quirks"][1].pop("who")
        faults = bp.check(plan, self.kits)
        self.assertTrue(any("isn't in the plan" in f for f in faults))
        self.assertTrue(any("no who" in f for f in faults))
        plan["quirks"] = plan["quirks"][:2]
        self.assertTrue(any("three to six" in f for f in bp.check(plan, self.kits)))


if __name__ == "__main__":
    unittest.main()
